###################################################################################
## Copyright (c) 2022-2023 by the author(s)                                      ##
##                                                                               ##
## Permission is hereby granted, free of charge, to any person obtaining a copy  ##
## of this software and associated documentation files (the "Software"), to deal ##
## in the Software without restriction, including without limitation the rights  ##
## to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     ##
## copies of the Software, and to permit persons to whom the Software is         ##
## furnished to do so, subject to the following conditions:                      ##
##                                                                               ##
## The above copyright notice and this permission notice shall be included in    ##
## all copies or substantial portions of the Software.                           ##
##                                                                               ##
## THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    ##
## IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      ##
## FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   ##
## AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        ##
## LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, ##
## OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     ##
## THE SOFTWARE.                                                                 ##
##                                                                               ##
## ============================================================================= ##
## Author(s):                                                                    ##
##   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           ##
##                                                                               ##
###################################################################################

"""Multi-port static RAM with a UART-derived bus adapter on each port.

tick accepts one signal dictionary per port and returns responses in the same
order. Index zero corresponds to HDL port zero. The separate reset flag is
shared by all ports. Reads sample the old contents, and overlapping writes
give the lowest port index priority per byte. Bus reset preserves RAM.
"""

from copy import deepcopy


class PeripheralDesign:
    """Advance all bus ports together and commit the shared RAM write set."""

    def __init__(self, base_addr=0, depth_words=256, ports=2, id_width=4):
        if not isinstance(ports, int) or ports < 1:
            raise ValueError('The number of ports must be a positive integer')
        first = _BusPort(base_addr, depth_words, id_width=id_width)
        self.base_addr = base_addr
        self.depth_words = depth_words
        self.ports = ports
        self.cycle = 0
        self._memory = first._memory
        self._ports = [first] + [
            _BusPort(base_addr, depth_words, id_width=id_width, memory=self._memory)
            for _ in range(ports - 1)
        ]

    def tick(self, requests=None, *, reset=False):
        """Sample and advance one clock with independent per-port bus input."""
        if requests is None:
            requests = [{} for _ in range(self.ports)]
        if not isinstance(reset, (bool, int)) or reset not in (0, 1):
            raise ValueError('The shared reset flag must be zero or one')
        if not isinstance(requests, (list, tuple)) or len(requests) != self.ports or any(
            not isinstance(req, dict) or 'aresetn' in req for req in requests
        ):
            raise ValueError('Provide one signal dictionary per port and use the shared reset flag')

        # Work on independent next states. All adapters see the same pre-edge RAM.
        next_ports = deepcopy(self._ports, {id(self._memory): self._memory})
        responses = []
        for port, request in zip(next_ports, requests):
            port.write_request = None
            responses.append(port.tick(**request, aresetn=not reset))

        # Commit in descending order so the lowest port wins on colliding bytes.
        for port in reversed(next_ports):
            if port.write_request is not None:
                index, mask, data = port.write_request
                self._memory[index] = (self._memory[index] & ~mask) | (data & mask)
            port.write_request = None
        self._ports = next_ports
        self.cycle += 1
        return responses

    def reset(self):
        """Reset every bus interface together, preserving the memory contents."""
        return self.tick(reset=True)

    def peek(self, address):
        """Inspect a complete RAM word by byte address without advancing a clock."""
        return self._ports[0].read_word(address)


class BusAccessError(Exception):
    """Report map errors separately from rejected accesses and timeouts."""

    def __init__(self, message, decode=False):
        super().__init__(message)
        self.decode = decode


class _PortMemory:
    """Common memory storage, address decoding, and byte enables."""

    def __init__(self, base_addr, depth_words, memory, address_limit=1 << 32):
        if not isinstance(depth_words, int) or not 1 <= depth_words <= 536870911:
            raise ValueError('Depth must fit a positive byte-window length')
        if (not isinstance(base_addr, int) or base_addr < 0 or base_addr % 4
                or base_addr + 4 * depth_words > address_limit):
            raise ValueError('The RAM window must be aligned and fit in the address space')
        self.base_addr = base_addr
        self.depth_words = depth_words
        self._memory = [0] * depth_words if memory is None else memory
        self.write_request = None

    def decode(self, address):
        if not isinstance(address, int) or not self.base_addr <= address < self.base_addr + 4 * self.depth_words:
            raise BusAccessError('Address outside the RAM window', decode=True)
        return (address - self.base_addr) // 4

    @staticmethod
    def lanes(address, size):
        """Select natural byte lanes from a byte address and the protocol size code."""
        if (not isinstance(size, int) or size not in (0, 1, 2) or not isinstance(address, int)
                or not 0 <= address <= 0xFFFFFFFF or address % (1 << size)):
            raise BusAccessError('Unsupported transfer size or alignment')
        return ((1 << (1 << size)) - 1) << (address & 3)

    @staticmethod
    def byte_mask(strobe):
        if not isinstance(strobe, int) or not 0 <= strobe <= 15:
            raise BusAccessError('Invalid byte enable')
        return sum(0xFF << (8 * lane) for lane in range(4) if strobe & (1 << lane))

    def read_word(self, address, lanes=15):
        return self._memory[self.decode(address)] & self.byte_mask(lanes)

    def write_word(self, address, data, strobe=15):
        index = self.decode(address)
        mask = self.byte_mask(strobe)
        if not isinstance(data, int) or not 0 <= data <= 0xFFFFFFFF:
            raise BusAccessError('Invalid write data')
        # Record one write without mutating the pre-edge memory.
        self.write_request = (index, mask, data)


OKAY, SLVERR, DECERR = 0, 2, 3
FIXED, INCR, WRAP = 0, 1, 2


class _BusPort(_PortMemory):
    # Initialize the RAM and bus state and the AXI4 interface state.
    def __init__(self, base_addr=0, depth_words=256, id_width=4, memory=None):
        super().__init__(base_addr, depth_words, memory)
        if not isinstance(id_width, int) or not 1 <= id_width <= 16:
            raise ValueError('AXI ID width must be between 1 and 16')
        self.id_width = id_width
        self._clear()

    # Discard outstanding AXI4 channel state on reset.
    def _clear(self):
        self.aw = self.ar = self.w = self.b = self.r = None

    # Validate the burst and compute beat addresses without crossing a 4 KiB boundary.
    def _burst(self, address, length, size, burst, ident, lock):
        count = length + 1
        valid = (0 <= length <= 255 and size in (0, 1, 2) and 0 <= address <= 0xFFFFFFFF
                 and not address % (1 << size) and burst in (FIXED, INCR, WRAP)
                 and not lock and 0 <= ident < 1 << self.id_width
                 and (burst != FIXED or count <= 16)
                 and (burst != WRAP or count in (2, 4, 8, 16)))
        addresses = []
        if valid:
            step = 1 << size
            boundary = address // (count * step) * (count * step)
            for i in range(count):
                a = address if burst == FIXED else address + i * step
                if burst == WRAP:
                    a = boundary + (a - boundary) % (count * step)
                addresses.append(a)
            valid = all(a // 4096 == address // 4096 and
                        (a + step - 1) // 4096 == address // 4096 for a in addresses)
        return dict(addresses=addresses if valid else [], count=max(1, min(count, 256)), index=0,
                    size=size, ident=ident, resp=OKAY if valid else SLVERR)

    # Translate an address decode or register access failure to an AXI4 response.
    @staticmethod
    def _error(exc):
        return DECERR if exc.decode else SLVERR

    # Buffer independent address and data handshakes and hold B and R responses under backpressure.
    def tick(
        self,
        *,
        awvalid=False,
        awaddr=0,
        awlen=0,
        awsize=2,
        awburst=INCR,
        awid=0,
        awlock=0,
        wvalid=False,
        wdata=0,
        wstrb=15,
        wlast=True,
        bready=False,
        arvalid=False,
        araddr=0,
        arlen=0,
        arsize=2,
        arburst=INCR,
        arid=0,
        arlock=0,
        rready=False,
        aresetn=True,
    ):
        if not aresetn:
            self._clear()
        out = dict(awready=bool(aresetn and self.aw is None and self.b is None),
                   wready=bool(aresetn and self.w is None and self.b is None),
                   arready=bool(aresetn and self.ar is None and self.r is None),
                   bvalid=self.b is not None, bid=self.b[0] if self.b else 0,
                   bresp=self.b[1] if self.b else OKAY,
                   rvalid=self.r is not None, rid=self.r[0] if self.r else 0,
                   rdata=self.r[1] if self.r else 0, rresp=self.r[2] if self.r else OKAY,
                   rlast=self.r[3] if self.r else False)
        if not aresetn:
            return out
        if out['bvalid'] and bready:
            self.b = None
        if out['rvalid'] and rready:
            if self.r[3]:
                self.ar = None
            self.r = None
        if awvalid and out['awready']:
            self.aw = self._burst(awaddr, awlen, awsize, awburst, awid, awlock)
        if wvalid and out['wready']:
            self.w = (wdata, wstrb, bool(wlast))
        if arvalid and out['arready']:
            self.ar = self._burst(araddr, arlen, arsize, arburst, arid, arlock)
        # An elastic W buffer permits data to arrive before its address.
        if self.aw is not None and self.w is not None:
            t = self.aw
            data, strobe, last = self.w
            expected = t['index'] == t['count'] - 1
            if last != expected:
                t['resp'] = max(t['resp'], SLVERR)
            elif t['addresses']:
                a = t['addresses'][t['index']]
                try:
                    if strobe & ~self.lanes(a, t['size']):
                        raise BusAccessError('Strobe outside transfer lanes')
                    self.write_word(a, data, strobe)
                except BusAccessError as exc:
                    t['resp'] = max(t['resp'], self._error(exc))
            self.w = None
            t['index'] += 1
            # Early WLAST is a malformed master transaction; terminate defensively.
            if expected or last:
                self.b = (t['ident'], t['resp'])
                self.aw = None
        elif self.ar is not None and self.r is None:
            t = self.ar
            data, resp = 0, t['resp']
            if t['addresses']:
                a = t['addresses'][t['index']]
                try:
                    data = self.read_word(a, self.lanes(a, t['size']))
                except BusAccessError as exc:
                    resp = self._error(exc)
            t['index'] += 1
            self.r = (t['ident'], data, resp, t['index'] == t['count'])
        return out
