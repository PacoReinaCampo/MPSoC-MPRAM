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

"""Three-port AXI4 MPRAM self-test."""

from pathlib import Path
import sys

# Load the matching model without depending on the current working directory.
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / 'library' / 'core' / 'axi4'))

from peripheral_design import PeripheralDesign


def self_test():
    ram = PeripheralDesign(base_addr=576, depth_words=7, ports=3)
    # Format: requests by port, expected responses by port, shared reset.
    cycles = [
        # Initialize the memory and reset all interfaces.
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(),
                dict(),
                dict(),
            ),
            True,
        ),
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(),
                dict(),
                dict(),
            ),
            True,
        ),
        (
            (
                dict(arvalid=1, araddr=576, arsize=2, arid=4),
                dict(arvalid=1, araddr=580, arsize=2, arid=5),
                dict(arvalid=1, araddr=584, arsize=2, arid=6),
            ),
            (
                dict(arready=1),
                dict(arready=1),
                dict(arready=1),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(rvalid=1, rresp=0, rid=4, rlast=1, rdata=0),
                dict(rvalid=1, rresp=0, rid=5, rlast=1, rdata=0),
                dict(rvalid=1, rresp=0, rid=6, rlast=1, rdata=0),
            ),
            False,
        ),
        (
            (
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
            ),
            (
                dict(rvalid=1, rresp=0, rid=4, rlast=1, rdata=0),
                dict(rvalid=1, rresp=0, rid=5, rlast=1, rdata=0),
                dict(rvalid=1, rresp=0, rid=6, rlast=1, rdata=0),
            ),
            False,
        ),

        # Different ports write distinct addresses on the same clock.
        (
            (
                dict(awvalid=1, awaddr=576, awsize=2, awid=0, wvalid=1, wdata=305419896, wstrb=15, wlast=1),
                dict(awvalid=1, awaddr=580, awsize=2, awid=1, wvalid=1, wdata=2882400001, wstrb=15, wlast=1),
                dict(awvalid=1, awaddr=584, awsize=2, awid=2, wvalid=1, wdata=4042116009, wstrb=15, wlast=1),
            ),
            (
                dict(awready=1, wready=1),
                dict(awready=1, wready=1),
                dict(awready=1, wready=1),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(bvalid=1, bresp=0, bid=0),
                dict(bvalid=1, bresp=0, bid=1),
                dict(bvalid=1, bresp=0, bid=2),
            ),
            False,
        ),
        (
            (
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
            ),
            (
                dict(bvalid=1, bresp=0, bid=0),
                dict(bvalid=1, bresp=0, bid=1),
                dict(bvalid=1, bresp=0, bid=2),
            ),
            False,
        ),
        (
            (
                dict(arvalid=1, araddr=584, arsize=2, arid=4),
                dict(arvalid=1, araddr=576, arsize=2, arid=5),
                dict(arvalid=1, araddr=580, arsize=2, arid=6),
            ),
            (
                dict(arready=1),
                dict(arready=1),
                dict(arready=1),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(rvalid=1, rresp=0, rid=4, rlast=1, rdata=4042116009),
                dict(rvalid=1, rresp=0, rid=5, rlast=1, rdata=305419896),
                dict(rvalid=1, rresp=0, rid=6, rlast=1, rdata=2882400001),
            ),
            False,
        ),
        (
            (
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
            ),
            (
                dict(rvalid=1, rresp=0, rid=4, rlast=1, rdata=4042116009),
                dict(rvalid=1, rresp=0, rid=5, rlast=1, rdata=305419896),
                dict(rvalid=1, rresp=0, rid=6, rlast=1, rdata=2882400001),
            ),
            False,
        ),

        # The lowest numbered port wins a full-word collision.
        (
            (
                dict(awvalid=1, awaddr=588, awsize=2, awid=0, wvalid=1, wdata=287454020, wstrb=15, wlast=1),
                dict(awvalid=1, awaddr=588, awsize=2, awid=1, wvalid=1, wdata=1432778632, wstrb=15, wlast=1),
                dict(awvalid=1, awaddr=588, awsize=2, awid=2, wvalid=1, wdata=2578103244, wstrb=15, wlast=1),
            ),
            (
                dict(awready=1, wready=1),
                dict(awready=1, wready=1),
                dict(awready=1, wready=1),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(bvalid=1, bresp=0, bid=0),
                dict(bvalid=1, bresp=0, bid=1),
                dict(bvalid=1, bresp=0, bid=2),
            ),
            False,
        ),
        (
            (
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
            ),
            (
                dict(bvalid=1, bresp=0, bid=0),
                dict(bvalid=1, bresp=0, bid=1),
                dict(bvalid=1, bresp=0, bid=2),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(arvalid=1, araddr=588, arsize=2, arid=6),
            ),
            (
                dict(),
                dict(),
                dict(arready=1),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(),
                dict(),
                dict(rvalid=1, rresp=0, rid=6, rlast=1, rdata=287454020),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(bready=1, rready=1),
            ),
            (
                dict(),
                dict(),
                dict(rvalid=1, rresp=0, rid=6, rlast=1, rdata=287454020),
            ),
            False,
        ),

        # Overlapping byte writes merge the lanes that have different destinations.
        (
            (
                dict(awvalid=1, awaddr=589, awsize=0, awid=0, wvalid=1, wdata=43520, wstrb=2, wlast=1),
                dict(awvalid=1, awaddr=588, awsize=1, awid=1, wvalid=1, wdata=41394, wstrb=3, wlast=1),
                dict(awvalid=1, awaddr=590, awsize=1, awid=2, wvalid=1, wdata=3285450752, wstrb=12, wlast=1),
            ),
            (
                dict(awready=1, wready=1),
                dict(awready=1, wready=1),
                dict(awready=1, wready=1),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(bvalid=1, bresp=0, bid=0),
                dict(bvalid=1, bresp=0, bid=1),
                dict(bvalid=1, bresp=0, bid=2),
            ),
            False,
        ),
        (
            (
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
            ),
            (
                dict(bvalid=1, bresp=0, bid=0),
                dict(bvalid=1, bresp=0, bid=1),
                dict(bvalid=1, bresp=0, bid=2),
            ),
            False,
        ),
        (
            (
                dict(arvalid=1, araddr=584, arsize=2, arid=4),
                dict(arvalid=1, araddr=588, arsize=2, arid=5),
                dict(),
            ),
            (
                dict(arready=1),
                dict(arready=1),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(rvalid=1, rresp=0, rid=4, rlast=1, rdata=4042116009),
                dict(rvalid=1, rresp=0, rid=5, rlast=1, rdata=3285494450),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
                dict(),
            ),
            (
                dict(rvalid=1, rresp=0, rid=4, rlast=1, rdata=4042116009),
                dict(rvalid=1, rresp=0, rid=5, rlast=1, rdata=3285494450),
                dict(),
            ),
            False,
        ),

        # Read-before-write uses the pre-edge word on every reading port.
        (
            (
                dict(arvalid=1, araddr=588, arsize=2, arid=4),
                dict(awvalid=1, awaddr=588, awsize=2, awid=1, wvalid=1, wdata=3203395585, wstrb=15, wlast=1),
                dict(arvalid=1, araddr=588, arsize=2, arid=6),
            ),
            (
                dict(arready=1),
                dict(awready=1, wready=1),
                dict(arready=1),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(rvalid=1, rresp=0, rid=4, rlast=1, rdata=3285494450),
                dict(bvalid=1, bresp=0, bid=1),
                dict(rvalid=1, rresp=0, rid=6, rlast=1, rdata=3285494450),
            ),
            False,
        ),
        (
            (
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
            ),
            (
                dict(rvalid=1, rresp=0, rid=4, rlast=1, rdata=3285494450),
                dict(bvalid=1, bresp=0, bid=1),
                dict(rvalid=1, rresp=0, rid=6, rlast=1, rdata=3285494450),
            ),
            False,
        ),
        (
            (
                dict(arvalid=1, araddr=588, arsize=2, arid=4),
                dict(),
                dict(awvalid=1, awaddr=600, awsize=2, awid=2, wvalid=1, wdata=3735928559, wstrb=15, wlast=1),
            ),
            (
                dict(arready=1),
                dict(),
                dict(awready=1, wready=1),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(rvalid=1, rresp=0, rid=4, rlast=1, rdata=3203395585),
                dict(),
                dict(bvalid=1, bresp=0, bid=2),
            ),
            False,
        ),
        (
            (
                dict(bready=1, rready=1),
                dict(),
                dict(bready=1, rready=1),
            ),
            (
                dict(rvalid=1, rresp=0, rid=4, rlast=1, rdata=3203395585),
                dict(),
                dict(bvalid=1, bresp=0, bid=2),
            ),
            False,
        ),

        # An error on one port does not block a different valid transfer.
        (
            (
                dict(arvalid=1, araddr=604, arsize=2, arid=4),
                dict(arvalid=1, araddr=600, arsize=2, arid=5),
                dict(awvalid=1, awaddr=596, awsize=2, awid=2, wvalid=1, wdata=2863311530, wstrb=15, wlast=1),
            ),
            (
                dict(arready=1),
                dict(arready=1),
                dict(awready=1, wready=1),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(rvalid=1, rresp=3, rid=4, rlast=1, rdata=0),
                dict(rvalid=1, rresp=0, rid=5, rlast=1, rdata=3735928559),
                dict(bvalid=1, bresp=0, bid=2),
            ),
            False,
        ),
        (
            (
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
            ),
            (
                dict(rvalid=1, rresp=3, rid=4, rlast=1, rdata=0),
                dict(rvalid=1, rresp=0, rid=5, rlast=1, rdata=3735928559),
                dict(bvalid=1, bresp=0, bid=2),
            ),
            False,
        ),

        # Reset clears the bus interfaces while preserving stored data.
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(),
                dict(),
                dict(),
            ),
            True,
        ),
        (
            (
                dict(arvalid=1, araddr=588, arsize=2, arid=4),
                dict(arvalid=1, araddr=600, arsize=2, arid=5),
                dict(arvalid=1, araddr=596, arsize=2, arid=6),
            ),
            (
                dict(arready=1),
                dict(arready=1),
                dict(arready=1),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(),
            ),
            (
                dict(rvalid=1, rresp=0, rid=4, rlast=1, rdata=3203395585),
                dict(rvalid=1, rresp=0, rid=5, rlast=1, rdata=3735928559),
                dict(rvalid=1, rresp=0, rid=6, rlast=1, rdata=2863311530),
            ),
            False,
        ),
        (
            (
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
                dict(bready=1, rready=1),
            ),
            (
                dict(rvalid=1, rresp=0, rid=4, rlast=1, rdata=3203395585),
                dict(rvalid=1, rresp=0, rid=5, rlast=1, rdata=3735928559),
                dict(rvalid=1, rresp=0, rid=6, rlast=1, rdata=2863311530),
            ),
            False,
        ),
    ]

    for cycle, (requests, expected, reset) in enumerate(cycles):
        observed = ram.tick(requests, reset=reset)
        for port, checks in enumerate(expected):
            for field, value in checks.items():
                assert observed[port][field] == value, (
                    f'Cycle {cycle}, port {port}: {field} expected {value:#x}, '
                    f'got {observed[port][field]:#x}'
                )
    assert ram.cycle == len(cycles)
    print('AXI4 MPRAM tests passed')


if __name__ == '__main__':
    self_test()
