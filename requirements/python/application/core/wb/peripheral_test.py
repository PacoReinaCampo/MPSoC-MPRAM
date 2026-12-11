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

"""Three-port Wishbone MPRAM self-test."""

from pathlib import Path
import sys

# Load the matching model without depending on the current working directory.
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / 'library' / 'core' / 'wb'))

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
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=576, dat_i=0, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=580, dat_i=0, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=584, dat_i=0, sel_i=15),
            ),
            (
                dict(ack_o=1, err_o=0, dat_o=0),
                dict(ack_o=1, err_o=0, dat_o=0),
                dict(ack_o=1, err_o=0, dat_o=0),
            ),
            False,
        ),

        # Different ports write distinct addresses on the same clock.
        (
            (
                dict(cyc_i=1, stb_i=1, we_i=1, adr_i=576, dat_i=305419896, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=1, adr_i=580, dat_i=2882400001, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=1, adr_i=584, dat_i=4042116009, sel_i=15),
            ),
            (
                dict(ack_o=1, err_o=0),
                dict(ack_o=1, err_o=0),
                dict(ack_o=1, err_o=0),
            ),
            False,
        ),
        (
            (
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=584, dat_i=0, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=576, dat_i=0, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=580, dat_i=0, sel_i=15),
            ),
            (
                dict(ack_o=1, err_o=0, dat_o=4042116009),
                dict(ack_o=1, err_o=0, dat_o=305419896),
                dict(ack_o=1, err_o=0, dat_o=2882400001),
            ),
            False,
        ),

        # The lowest numbered port wins a full-word collision.
        (
            (
                dict(cyc_i=1, stb_i=1, we_i=1, adr_i=588, dat_i=287454020, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=1, adr_i=588, dat_i=1432778632, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=1, adr_i=588, dat_i=2578103244, sel_i=15),
            ),
            (
                dict(ack_o=1, err_o=0),
                dict(ack_o=1, err_o=0),
                dict(ack_o=1, err_o=0),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=588, dat_i=0, sel_i=15),
            ),
            (
                dict(),
                dict(),
                dict(ack_o=1, err_o=0, dat_o=287454020),
            ),
            False,
        ),

        # Overlapping byte writes merge the lanes that have different destinations.
        (
            (
                dict(cyc_i=1, stb_i=1, we_i=1, adr_i=588, dat_i=43520, sel_i=2),
                dict(cyc_i=1, stb_i=1, we_i=1, adr_i=588, dat_i=41394, sel_i=3),
                dict(cyc_i=1, stb_i=1, we_i=1, adr_i=588, dat_i=3285450752, sel_i=12),
            ),
            (
                dict(ack_o=1, err_o=0),
                dict(ack_o=1, err_o=0),
                dict(ack_o=1, err_o=0),
            ),
            False,
        ),
        (
            (
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=584, dat_i=0, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=588, dat_i=0, sel_i=15),
                dict(),
            ),
            (
                dict(ack_o=1, err_o=0, dat_o=4042116009),
                dict(ack_o=1, err_o=0, dat_o=3285494450),
                dict(),
            ),
            False,
        ),

        # Read-before-write uses the pre-edge word on every reading port.
        (
            (
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=588, dat_i=0, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=1, adr_i=588, dat_i=3203395585, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=588, dat_i=0, sel_i=15),
            ),
            (
                dict(ack_o=1, err_o=0, dat_o=3285494450),
                dict(ack_o=1, err_o=0),
                dict(ack_o=1, err_o=0, dat_o=3285494450),
            ),
            False,
        ),
        (
            (
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=588, dat_i=0, sel_i=15),
                dict(),
                dict(cyc_i=1, stb_i=1, we_i=1, adr_i=600, dat_i=3735928559, sel_i=15),
            ),
            (
                dict(ack_o=1, err_o=0, dat_o=3203395585),
                dict(),
                dict(ack_o=1, err_o=0),
            ),
            False,
        ),

        # An error on one port does not block a different valid transfer.
        (
            (
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=604, dat_i=0, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=600, dat_i=0, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=1, adr_i=596, dat_i=2863311530, sel_i=15),
            ),
            (
                dict(ack_o=0, err_o=1, dat_o=0),
                dict(ack_o=1, err_o=0, dat_o=3735928559),
                dict(ack_o=1, err_o=0),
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
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=588, dat_i=0, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=600, dat_i=0, sel_i=15),
                dict(cyc_i=1, stb_i=1, we_i=0, adr_i=596, dat_i=0, sel_i=15),
            ),
            (
                dict(ack_o=1, err_o=0, dat_o=3203395585),
                dict(ack_o=1, err_o=0, dat_o=3735928559),
                dict(ack_o=1, err_o=0, dat_o=2863311530),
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
    print('Wishbone MPRAM tests passed')


if __name__ == '__main__':
    self_test()
