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

    def __init__(self, base_addr=0, depth_words=256, ports=2, source_width=4):
        if not isinstance(ports, int) or ports < 1:
            raise ValueError('The number of ports must be a positive integer')
        first = _BusPort(base_addr, depth_words, source_width=source_width)
        self.base_addr = base_addr
        self.depth_words = depth_words
        self.ports = ports
        self.cycle = 0
        self._memory = first._memory
        self._ports = [first] + [
            _BusPort(base_addr, depth_words, source_width=source_width, memory=self._memory)
            for _ in range(ports - 1)
        ]

    def tick(self, requests=None, *, reset=False):
        """Sample and advance one clock with independent per-port bus input."""
        if requests is None:
            requests = [{} for _ in range(self.ports)]
        if not isinstance(reset, (bool, int)) or reset not in (0, 1):
            raise ValueError('The shared reset flag must be zero or one')
        if not isinstance(requests, (list, tuple)) or len(requests) != self.ports or any(
            not isinstance(req, dict) or 'reset' in req for req in requests
        ):
            raise ValueError('Provide one signal dictionary per port and use the shared reset flag')

        # Work on independent next states. All adapters see the same pre-edge RAM.
        next_ports = deepcopy(self._ports, {id(self._memory): self._memory})
        responses = []
        for port, request in zip(next_ports, requests):
            port.write_request = None
            responses.append(port.tick(**request, reset=bool(reset)))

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


PUT_FULL_DATA, PUT_PARTIAL_DATA, GET = 0, 1, 4
ACCESS_ACK, ACCESS_ACK_DATA = 0, 1


class _BusPort(_PortMemory):
    # Initialize the RAM and bus state and the TileLink UL interface state.
    def __init__(self, base_addr=0, depth_words=256, source_width=4, memory=None):
        super().__init__(base_addr, depth_words, memory)
        if not isinstance(source_width, int) or not 1 <= source_width <= 16:
            raise ValueError('TileLink source width must be between 1 and 16')
        self.source_width = source_width
        self.response = None

    # Validate an A-channel request and keep the D-channel response stable until accepted.
    def tick(
        self,
        *,
        a_valid=False,
        a_opcode=GET,
        a_param=0,
        a_size=2,
        a_source=0,
        a_address=0,
        a_mask=15,
        a_data=0,
        a_corrupt=False,
        d_ready=False,
        reset=False,
    ):
        if reset:
            self.response = None
        out = dict(a_ready=not reset and self.response is None,
                   d_valid=self.response is not None, d_opcode=ACCESS_ACK,
                   d_param=0, d_size=0, d_source=0, d_sink=0, d_denied=False,
                   d_data=0, d_corrupt=False)
        if self.response is not None:
            out.update(self.response)
        if reset:
            return out
        if out['d_valid'] and d_ready:
            self.response = None
        if a_valid and out['a_ready']:
            data, denied = 0, False
            is_get = a_opcode == GET
            try:
                lanes = self.lanes(a_address, a_size)
                if (a_param or a_corrupt or not 0 <= a_mask <= 15
                        or not 0 <= a_source < 1 << self.source_width):
                    raise BusAccessError('Invalid or corrupt A channel request')
                if a_opcode in (GET, PUT_FULL_DATA) and a_mask != lanes:
                    raise BusAccessError('Invalid full-transfer mask')
                if a_opcode == PUT_PARTIAL_DATA and a_mask & ~lanes:
                    raise BusAccessError('Partial mask outside transfer lanes')
                if is_get:
                    data = self.read_word(a_address, lanes)
                elif a_opcode in (PUT_FULL_DATA, PUT_PARTIAL_DATA):
                    self.write_word(a_address, a_data, a_mask)
                else:
                    raise BusAccessError('Unsupported TL-UL opcode')
            except BusAccessError:
                denied = True
            self.response = dict(d_opcode=ACCESS_ACK_DATA if is_get else ACCESS_ACK,
                                 d_size=a_size, d_source=a_source, d_denied=denied,
                                 d_data=data, d_corrupt=denied and is_get)
        return out
