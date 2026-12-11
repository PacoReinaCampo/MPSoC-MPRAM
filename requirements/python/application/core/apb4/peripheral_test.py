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

"""Three-port APB4 MPRAM self-test."""

from pathlib import Path
import sys

# Load the matching model without depending on the current working directory.
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / 'library' / 'core' / 'apb4'))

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
                dict(psel=1, paddr=576, pwrite=0, pstrb=0, pwdata=0),
                dict(psel=1, paddr=580, pwrite=0, pstrb=0, pwdata=0),
                dict(psel=1, paddr=584, pwrite=0, pstrb=0, pwdata=0),
            ),
            (
                dict(pready=0),
                dict(pready=0),
                dict(pready=0),
            ),
            False,
        ),
        (
            (
                dict(psel=1, paddr=576, pwrite=0, pstrb=0, pwdata=0, penable=1),
                dict(psel=1, paddr=580, pwrite=0, pstrb=0, pwdata=0, penable=1),
                dict(psel=1, paddr=584, pwrite=0, pstrb=0, pwdata=0, penable=1),
            ),
            (
                dict(pready=1, pslverr=0, prdata=0),
                dict(pready=1, pslverr=0, prdata=0),
                dict(pready=1, pslverr=0, prdata=0),
            ),
            False,
        ),

        # Different ports write distinct addresses on the same clock.
        (
            (
                dict(psel=1, paddr=576, pwrite=1, pstrb=15, pwdata=305419896),
                dict(psel=1, paddr=580, pwrite=1, pstrb=15, pwdata=2882400001),
                dict(psel=1, paddr=584, pwrite=1, pstrb=15, pwdata=4042116009),
            ),
            (
                dict(pready=0),
                dict(pready=0),
                dict(pready=0),
            ),
            False,
        ),
        (
            (
                dict(psel=1, paddr=576, pwrite=1, pstrb=15, pwdata=305419896, penable=1),
                dict(psel=1, paddr=580, pwrite=1, pstrb=15, pwdata=2882400001, penable=1),
                dict(psel=1, paddr=584, pwrite=1, pstrb=15, pwdata=4042116009, penable=1),
            ),
            (
                dict(pready=1, pslverr=0),
                dict(pready=1, pslverr=0),
                dict(pready=1, pslverr=0),
            ),
            False,
        ),
        (
            (
                dict(psel=1, paddr=584, pwrite=0, pstrb=0, pwdata=0),
                dict(psel=1, paddr=576, pwrite=0, pstrb=0, pwdata=0),
                dict(psel=1, paddr=580, pwrite=0, pstrb=0, pwdata=0),
            ),
            (
                dict(pready=0),
                dict(pready=0),
                dict(pready=0),
            ),
            False,
        ),
        (
            (
                dict(psel=1, paddr=584, pwrite=0, pstrb=0, pwdata=0, penable=1),
                dict(psel=1, paddr=576, pwrite=0, pstrb=0, pwdata=0, penable=1),
                dict(psel=1, paddr=580, pwrite=0, pstrb=0, pwdata=0, penable=1),
            ),
            (
                dict(pready=1, pslverr=0, prdata=4042116009),
                dict(pready=1, pslverr=0, prdata=305419896),
                dict(pready=1, pslverr=0, prdata=2882400001),
            ),
            False,
        ),

        # The lowest numbered port wins a full-word collision.
        (
            (
                dict(psel=1, paddr=588, pwrite=1, pstrb=15, pwdata=287454020),
                dict(psel=1, paddr=588, pwrite=1, pstrb=15, pwdata=1432778632),
                dict(psel=1, paddr=588, pwrite=1, pstrb=15, pwdata=2578103244),
            ),
            (
                dict(pready=0),
                dict(pready=0),
                dict(pready=0),
            ),
            False,
        ),
        (
            (
                dict(psel=1, paddr=588, pwrite=1, pstrb=15, pwdata=287454020, penable=1),
                dict(psel=1, paddr=588, pwrite=1, pstrb=15, pwdata=1432778632, penable=1),
                dict(psel=1, paddr=588, pwrite=1, pstrb=15, pwdata=2578103244, penable=1),
            ),
            (
                dict(pready=1, pslverr=0),
                dict(pready=1, pslverr=0),
                dict(pready=1, pslverr=0),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(psel=1, paddr=588, pwrite=0, pstrb=0, pwdata=0),
            ),
            (
                dict(),
                dict(),
                dict(pready=0),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(psel=1, paddr=588, pwrite=0, pstrb=0, pwdata=0, penable=1),
            ),
            (
                dict(),
                dict(),
                dict(pready=1, pslverr=0, prdata=287454020),
            ),
            False,
        ),

        # Overlapping byte writes merge the lanes that have different destinations.
        (
            (
                dict(psel=1, paddr=588, pwrite=1, pstrb=2, pwdata=43520),
                dict(psel=1, paddr=588, pwrite=1, pstrb=3, pwdata=41394),
                dict(psel=1, paddr=588, pwrite=1, pstrb=12, pwdata=3285450752),
            ),
            (
                dict(pready=0),
                dict(pready=0),
                dict(pready=0),
            ),
            False,
        ),
        (
            (
                dict(psel=1, paddr=588, pwrite=1, pstrb=2, pwdata=43520, penable=1),
                dict(psel=1, paddr=588, pwrite=1, pstrb=3, pwdata=41394, penable=1),
                dict(psel=1, paddr=588, pwrite=1, pstrb=12, pwdata=3285450752, penable=1),
            ),
            (
                dict(pready=1, pslverr=0),
                dict(pready=1, pslverr=0),
                dict(pready=1, pslverr=0),
            ),
            False,
        ),
        (
            (
                dict(psel=1, paddr=584, pwrite=0, pstrb=0, pwdata=0),
                dict(psel=1, paddr=588, pwrite=0, pstrb=0, pwdata=0),
                dict(),
            ),
            (
                dict(pready=0),
                dict(pready=0),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(psel=1, paddr=584, pwrite=0, pstrb=0, pwdata=0, penable=1),
                dict(psel=1, paddr=588, pwrite=0, pstrb=0, pwdata=0, penable=1),
                dict(),
            ),
            (
                dict(pready=1, pslverr=0, prdata=4042116009),
                dict(pready=1, pslverr=0, prdata=3285494450),
                dict(),
            ),
            False,
        ),

        # Read-before-write uses the pre-edge word on every reading port.
        (
            (
                dict(psel=1, paddr=588, pwrite=0, pstrb=0, pwdata=0),
                dict(psel=1, paddr=588, pwrite=1, pstrb=15, pwdata=3203395585),
                dict(psel=1, paddr=588, pwrite=0, pstrb=0, pwdata=0),
            ),
            (
                dict(pready=0),
                dict(pready=0),
                dict(pready=0),
            ),
            False,
        ),
        (
            (
                dict(psel=1, paddr=588, pwrite=0, pstrb=0, pwdata=0, penable=1),
                dict(psel=1, paddr=588, pwrite=1, pstrb=15, pwdata=3203395585, penable=1),
                dict(psel=1, paddr=588, pwrite=0, pstrb=0, pwdata=0, penable=1),
            ),
            (
                dict(pready=1, pslverr=0, prdata=3285494450),
                dict(pready=1, pslverr=0),
                dict(pready=1, pslverr=0, prdata=3285494450),
            ),
            False,
        ),
        (
            (
                dict(psel=1, paddr=588, pwrite=0, pstrb=0, pwdata=0),
                dict(),
                dict(psel=1, paddr=600, pwrite=1, pstrb=15, pwdata=3735928559),
            ),
            (
                dict(pready=0),
                dict(),
                dict(pready=0),
            ),
            False,
        ),
        (
            (
                dict(psel=1, paddr=588, pwrite=0, pstrb=0, pwdata=0, penable=1),
                dict(),
                dict(psel=1, paddr=600, pwrite=1, pstrb=15, pwdata=3735928559, penable=1),
            ),
            (
                dict(pready=1, pslverr=0, prdata=3203395585),
                dict(),
                dict(pready=1, pslverr=0),
            ),
            False,
        ),

        # An error on one port does not block a different valid transfer.
        (
            (
                dict(psel=1, paddr=604, pwrite=0, pstrb=0, pwdata=0),
                dict(psel=1, paddr=600, pwrite=0, pstrb=0, pwdata=0),
                dict(psel=1, paddr=596, pwrite=1, pstrb=15, pwdata=2863311530),
            ),
            (
                dict(pready=0),
                dict(pready=0),
                dict(pready=0),
            ),
            False,
        ),
        (
            (
                dict(psel=1, paddr=604, pwrite=0, pstrb=0, pwdata=0, penable=1),
                dict(psel=1, paddr=600, pwrite=0, pstrb=0, pwdata=0, penable=1),
                dict(psel=1, paddr=596, pwrite=1, pstrb=15, pwdata=2863311530, penable=1),
            ),
            (
                dict(pready=1, pslverr=1, prdata=0),
                dict(pready=1, pslverr=0, prdata=3735928559),
                dict(pready=1, pslverr=0),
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
                dict(psel=1, paddr=588, pwrite=0, pstrb=0, pwdata=0),
                dict(psel=1, paddr=600, pwrite=0, pstrb=0, pwdata=0),
                dict(psel=1, paddr=596, pwrite=0, pstrb=0, pwdata=0),
            ),
            (
                dict(pready=0),
                dict(pready=0),
                dict(pready=0),
            ),
            False,
        ),
        (
            (
                dict(psel=1, paddr=588, pwrite=0, pstrb=0, pwdata=0, penable=1),
                dict(psel=1, paddr=600, pwrite=0, pstrb=0, pwdata=0, penable=1),
                dict(psel=1, paddr=596, pwrite=0, pstrb=0, pwdata=0, penable=1),
            ),
            (
                dict(pready=1, pslverr=0, prdata=3203395585),
                dict(pready=1, pslverr=0, prdata=3735928559),
                dict(pready=1, pslverr=0, prdata=2863311530),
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
    print('APB4 MPRAM tests passed')


if __name__ == '__main__':
    self_test()
