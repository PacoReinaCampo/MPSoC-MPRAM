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

"""Three-port AHB4 MPRAM self-test."""

from pathlib import Path
import sys

# Load the matching model without depending on the current working directory.
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / 'library' / 'core' / 'ahb4'))

from peripheral_design import PeripheralDesign


def self_test():
    ram = PeripheralDesign(base_addr=576, depth_words=7, ports=3)
    # Format: requests by port, expected responses by port, shared reset.
    cycles = [
        # Initialize the memory and reset all interfaces.
        (
            (
                dict(hready=1),
                dict(hready=1),
                dict(hready=1),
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
                dict(hready=1),
                dict(hready=1),
                dict(hready=1),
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
                dict(hsel=1, htrans=2, haddr=576, hsize=2, hwrite=0, hready=1),
                dict(hsel=1, htrans=2, haddr=580, hsize=2, hwrite=0, hready=1),
                dict(hsel=1, htrans=2, haddr=584, hsize=2, hwrite=0, hready=1),
            ),
            (
                dict(hreadyout=1),
                dict(hreadyout=1),
                dict(hreadyout=1),
            ),
            False,
        ),
        (
            (
                dict(hwdata=0, hready=1),
                dict(hwdata=0, hready=1),
                dict(hwdata=0, hready=1),
            ),
            (
                dict(hreadyout=1, hresp=0, hrdata=0),
                dict(hreadyout=1, hresp=0, hrdata=0),
                dict(hreadyout=1, hresp=0, hrdata=0),
            ),
            False,
        ),

        # Different ports write distinct addresses on the same clock.
        (
            (
                dict(hsel=1, htrans=2, haddr=576, hsize=2, hwrite=1, hready=1),
                dict(hsel=1, htrans=2, haddr=580, hsize=2, hwrite=1, hready=1),
                dict(hsel=1, htrans=2, haddr=584, hsize=2, hwrite=1, hready=1),
            ),
            (
                dict(hreadyout=1),
                dict(hreadyout=1),
                dict(hreadyout=1),
            ),
            False,
        ),
        (
            (
                dict(hwdata=305419896, hready=1),
                dict(hwdata=2882400001, hready=1),
                dict(hwdata=4042116009, hready=1),
            ),
            (
                dict(hreadyout=1, hresp=0),
                dict(hreadyout=1, hresp=0),
                dict(hreadyout=1, hresp=0),
            ),
            False,
        ),
        (
            (
                dict(hsel=1, htrans=2, haddr=584, hsize=2, hwrite=0, hready=1),
                dict(hsel=1, htrans=2, haddr=576, hsize=2, hwrite=0, hready=1),
                dict(hsel=1, htrans=2, haddr=580, hsize=2, hwrite=0, hready=1),
            ),
            (
                dict(hreadyout=1),
                dict(hreadyout=1),
                dict(hreadyout=1),
            ),
            False,
        ),
        (
            (
                dict(hwdata=0, hready=1),
                dict(hwdata=0, hready=1),
                dict(hwdata=0, hready=1),
            ),
            (
                dict(hreadyout=1, hresp=0, hrdata=4042116009),
                dict(hreadyout=1, hresp=0, hrdata=305419896),
                dict(hreadyout=1, hresp=0, hrdata=2882400001),
            ),
            False,
        ),

        # The lowest numbered port wins a full-word collision.
        (
            (
                dict(hsel=1, htrans=2, haddr=588, hsize=2, hwrite=1, hready=1),
                dict(hsel=1, htrans=2, haddr=588, hsize=2, hwrite=1, hready=1),
                dict(hsel=1, htrans=2, haddr=588, hsize=2, hwrite=1, hready=1),
            ),
            (
                dict(hreadyout=1),
                dict(hreadyout=1),
                dict(hreadyout=1),
            ),
            False,
        ),
        (
            (
                dict(hwdata=287454020, hready=1),
                dict(hwdata=1432778632, hready=1),
                dict(hwdata=2578103244, hready=1),
            ),
            (
                dict(hreadyout=1, hresp=0),
                dict(hreadyout=1, hresp=0),
                dict(hreadyout=1, hresp=0),
            ),
            False,
        ),
        (
            (
                dict(hready=1),
                dict(hready=1),
                dict(hsel=1, htrans=2, haddr=588, hsize=2, hwrite=0, hready=1),
            ),
            (
                dict(),
                dict(),
                dict(hreadyout=1),
            ),
            False,
        ),
        (
            (
                dict(hready=1),
                dict(hready=1),
                dict(hwdata=0, hready=1),
            ),
            (
                dict(),
                dict(),
                dict(hreadyout=1, hresp=0, hrdata=287454020),
            ),
            False,
        ),

        # Overlapping byte writes merge the lanes that have different destinations.
        (
            (
                dict(hsel=1, htrans=2, haddr=589, hsize=0, hwrite=1, hready=1),
                dict(hsel=1, htrans=2, haddr=588, hsize=1, hwrite=1, hready=1),
                dict(hsel=1, htrans=2, haddr=590, hsize=1, hwrite=1, hready=1),
            ),
            (
                dict(hreadyout=1),
                dict(hreadyout=1),
                dict(hreadyout=1),
            ),
            False,
        ),
        (
            (
                dict(hwdata=43520, hready=1),
                dict(hwdata=41394, hready=1),
                dict(hwdata=3285450752, hready=1),
            ),
            (
                dict(hreadyout=1, hresp=0),
                dict(hreadyout=1, hresp=0),
                dict(hreadyout=1, hresp=0),
            ),
            False,
        ),
        (
            (
                dict(hsel=1, htrans=2, haddr=584, hsize=2, hwrite=0, hready=1),
                dict(hsel=1, htrans=2, haddr=588, hsize=2, hwrite=0, hready=1),
                dict(hready=1),
            ),
            (
                dict(hreadyout=1),
                dict(hreadyout=1),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(hwdata=0, hready=1),
                dict(hwdata=0, hready=1),
                dict(hready=1),
            ),
            (
                dict(hreadyout=1, hresp=0, hrdata=4042116009),
                dict(hreadyout=1, hresp=0, hrdata=3285494450),
                dict(),
            ),
            False,
        ),

        # Read-before-write uses the pre-edge word on every reading port.
        (
            (
                dict(hsel=1, htrans=2, haddr=588, hsize=2, hwrite=0, hready=1),
                dict(hsel=1, htrans=2, haddr=588, hsize=2, hwrite=1, hready=1),
                dict(hsel=1, htrans=2, haddr=588, hsize=2, hwrite=0, hready=1),
            ),
            (
                dict(hreadyout=1),
                dict(hreadyout=1),
                dict(hreadyout=1),
            ),
            False,
        ),
        (
            (
                dict(hwdata=0, hready=1),
                dict(hwdata=3203395585, hready=1),
                dict(hwdata=0, hready=1),
            ),
            (
                dict(hreadyout=1, hresp=0, hrdata=3285494450),
                dict(hreadyout=1, hresp=0),
                dict(hreadyout=1, hresp=0, hrdata=3285494450),
            ),
            False,
        ),
        (
            (
                dict(hsel=1, htrans=2, haddr=588, hsize=2, hwrite=0, hready=1),
                dict(hready=1),
                dict(hsel=1, htrans=2, haddr=600, hsize=2, hwrite=1, hready=1),
            ),
            (
                dict(hreadyout=1),
                dict(),
                dict(hreadyout=1),
            ),
            False,
        ),
        (
            (
                dict(hwdata=0, hready=1),
                dict(hready=1),
                dict(hwdata=3735928559, hready=1),
            ),
            (
                dict(hreadyout=1, hresp=0, hrdata=3203395585),
                dict(),
                dict(hreadyout=1, hresp=0),
            ),
            False,
        ),

        # An error on one port does not block a different valid transfer.
        (
            (
                dict(hsel=1, htrans=2, haddr=604, hsize=2, hwrite=0, hready=1),
                dict(hsel=1, htrans=2, haddr=600, hsize=2, hwrite=0, hready=1),
                dict(hsel=1, htrans=2, haddr=596, hsize=2, hwrite=1, hready=1),
            ),
            (
                dict(hreadyout=1),
                dict(hreadyout=1),
                dict(hreadyout=1),
            ),
            False,
        ),
        (
            (
                dict(hwdata=0, hready=1),
                dict(hwdata=0, hready=1),
                dict(hwdata=2863311530, hready=1),
            ),
            (
                dict(hreadyout=0, hresp=1, hrdata=0),
                dict(hreadyout=1, hresp=0, hrdata=3735928559),
                dict(hreadyout=1, hresp=0),
            ),
            False,
        ),
        (
            (
                dict(hready=1),
                dict(hready=1),
                dict(hready=1),
            ),
            (
                dict(hreadyout=1, hresp=1),
                dict(),
                dict(),
            ),
            False,
        ),

        # Reset clears the bus interfaces while preserving stored data.
        (
            (
                dict(hready=1),
                dict(hready=1),
                dict(hready=1),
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
                dict(hsel=1, htrans=2, haddr=588, hsize=2, hwrite=0, hready=1),
                dict(hsel=1, htrans=2, haddr=600, hsize=2, hwrite=0, hready=1),
                dict(hsel=1, htrans=2, haddr=596, hsize=2, hwrite=0, hready=1),
            ),
            (
                dict(hreadyout=1),
                dict(hreadyout=1),
                dict(hreadyout=1),
            ),
            False,
        ),
        (
            (
                dict(hwdata=0, hready=1),
                dict(hwdata=0, hready=1),
                dict(hwdata=0, hready=1),
            ),
            (
                dict(hreadyout=1, hresp=0, hrdata=3203395585),
                dict(hreadyout=1, hresp=0, hrdata=3735928559),
                dict(hreadyout=1, hresp=0, hrdata=2863311530),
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
    print('AHB4 MPRAM tests passed')


if __name__ == '__main__':
    self_test()
