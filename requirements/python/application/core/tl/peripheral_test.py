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

"""Three-port TileLink UL MPRAM self-test."""

from pathlib import Path
import sys

# Load the matching model without depending on the current working directory.
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / 'library' / 'core' / 'tl'))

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
                dict(a_valid=1, a_address=576, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=0),
                dict(a_valid=1, a_address=580, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=1),
                dict(a_valid=1, a_address=584, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=2),
            ),
            (
                dict(a_ready=1),
                dict(a_ready=1),
                dict(a_ready=1),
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
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=0, d_corrupt=0, d_data=0),
                dict(d_valid=1, d_opcode=1, d_source=1, d_denied=0, d_corrupt=0, d_data=0),
                dict(d_valid=1, d_opcode=1, d_source=2, d_denied=0, d_corrupt=0, d_data=0),
            ),
            False,
        ),
        (
            (
                dict(d_ready=1),
                dict(d_ready=1),
                dict(d_ready=1),
            ),
            (
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=0, d_corrupt=0, d_data=0),
                dict(d_valid=1, d_opcode=1, d_source=1, d_denied=0, d_corrupt=0, d_data=0),
                dict(d_valid=1, d_opcode=1, d_source=2, d_denied=0, d_corrupt=0, d_data=0),
            ),
            False,
        ),

        # Different ports write distinct addresses on the same clock.
        (
            (
                dict(a_valid=1, a_address=576, a_size=2, a_opcode=0, a_mask=15, a_data=305419896, a_source=0),
                dict(a_valid=1, a_address=580, a_size=2, a_opcode=0, a_mask=15, a_data=2882400001, a_source=1),
                dict(a_valid=1, a_address=584, a_size=2, a_opcode=0, a_mask=15, a_data=4042116009, a_source=2),
            ),
            (
                dict(a_ready=1),
                dict(a_ready=1),
                dict(a_ready=1),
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
                dict(d_valid=1, d_opcode=0, d_source=0, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=0, d_source=1, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=0, d_source=2, d_denied=0, d_corrupt=0),
            ),
            False,
        ),
        (
            (
                dict(d_ready=1),
                dict(d_ready=1),
                dict(d_ready=1),
            ),
            (
                dict(d_valid=1, d_opcode=0, d_source=0, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=0, d_source=1, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=0, d_source=2, d_denied=0, d_corrupt=0),
            ),
            False,
        ),
        (
            (
                dict(a_valid=1, a_address=584, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=0),
                dict(a_valid=1, a_address=576, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=1),
                dict(a_valid=1, a_address=580, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=2),
            ),
            (
                dict(a_ready=1),
                dict(a_ready=1),
                dict(a_ready=1),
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
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=0, d_corrupt=0, d_data=4042116009),
                dict(d_valid=1, d_opcode=1, d_source=1, d_denied=0, d_corrupt=0, d_data=305419896),
                dict(d_valid=1, d_opcode=1, d_source=2, d_denied=0, d_corrupt=0, d_data=2882400001),
            ),
            False,
        ),
        (
            (
                dict(d_ready=1),
                dict(d_ready=1),
                dict(d_ready=1),
            ),
            (
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=0, d_corrupt=0, d_data=4042116009),
                dict(d_valid=1, d_opcode=1, d_source=1, d_denied=0, d_corrupt=0, d_data=305419896),
                dict(d_valid=1, d_opcode=1, d_source=2, d_denied=0, d_corrupt=0, d_data=2882400001),
            ),
            False,
        ),

        # The lowest numbered port wins a full-word collision.
        (
            (
                dict(a_valid=1, a_address=588, a_size=2, a_opcode=0, a_mask=15, a_data=287454020, a_source=0),
                dict(a_valid=1, a_address=588, a_size=2, a_opcode=0, a_mask=15, a_data=1432778632, a_source=1),
                dict(a_valid=1, a_address=588, a_size=2, a_opcode=0, a_mask=15, a_data=2578103244, a_source=2),
            ),
            (
                dict(a_ready=1),
                dict(a_ready=1),
                dict(a_ready=1),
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
                dict(d_valid=1, d_opcode=0, d_source=0, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=0, d_source=1, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=0, d_source=2, d_denied=0, d_corrupt=0),
            ),
            False,
        ),
        (
            (
                dict(d_ready=1),
                dict(d_ready=1),
                dict(d_ready=1),
            ),
            (
                dict(d_valid=1, d_opcode=0, d_source=0, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=0, d_source=1, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=0, d_source=2, d_denied=0, d_corrupt=0),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(a_valid=1, a_address=588, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=2),
            ),
            (
                dict(),
                dict(),
                dict(a_ready=1),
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
                dict(d_valid=1, d_opcode=1, d_source=2, d_denied=0, d_corrupt=0, d_data=287454020),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(d_ready=1),
            ),
            (
                dict(),
                dict(),
                dict(d_valid=1, d_opcode=1, d_source=2, d_denied=0, d_corrupt=0, d_data=287454020),
            ),
            False,
        ),

        # Overlapping byte writes merge the lanes that have different destinations.
        (
            (
                dict(a_valid=1, a_address=589, a_size=0, a_opcode=0, a_mask=2, a_data=43520, a_source=0),
                dict(a_valid=1, a_address=588, a_size=1, a_opcode=0, a_mask=3, a_data=41394, a_source=1),
                dict(a_valid=1, a_address=590, a_size=1, a_opcode=0, a_mask=12, a_data=3285450752, a_source=2),
            ),
            (
                dict(a_ready=1),
                dict(a_ready=1),
                dict(a_ready=1),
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
                dict(d_valid=1, d_opcode=0, d_source=0, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=0, d_source=1, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=0, d_source=2, d_denied=0, d_corrupt=0),
            ),
            False,
        ),
        (
            (
                dict(d_ready=1),
                dict(d_ready=1),
                dict(d_ready=1),
            ),
            (
                dict(d_valid=1, d_opcode=0, d_source=0, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=0, d_source=1, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=0, d_source=2, d_denied=0, d_corrupt=0),
            ),
            False,
        ),
        (
            (
                dict(a_valid=1, a_address=584, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=0),
                dict(a_valid=1, a_address=588, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=1),
                dict(),
            ),
            (
                dict(a_ready=1),
                dict(a_ready=1),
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
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=0, d_corrupt=0, d_data=4042116009),
                dict(d_valid=1, d_opcode=1, d_source=1, d_denied=0, d_corrupt=0, d_data=3285494450),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(d_ready=1),
                dict(d_ready=1),
                dict(),
            ),
            (
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=0, d_corrupt=0, d_data=4042116009),
                dict(d_valid=1, d_opcode=1, d_source=1, d_denied=0, d_corrupt=0, d_data=3285494450),
                dict(),
            ),
            False,
        ),

        # Read-before-write uses the pre-edge word on every reading port.
        (
            (
                dict(a_valid=1, a_address=588, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=0),
                dict(a_valid=1, a_address=588, a_size=2, a_opcode=0, a_mask=15, a_data=3203395585, a_source=1),
                dict(a_valid=1, a_address=588, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=2),
            ),
            (
                dict(a_ready=1),
                dict(a_ready=1),
                dict(a_ready=1),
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
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=0, d_corrupt=0, d_data=3285494450),
                dict(d_valid=1, d_opcode=0, d_source=1, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=1, d_source=2, d_denied=0, d_corrupt=0, d_data=3285494450),
            ),
            False,
        ),
        (
            (
                dict(d_ready=1),
                dict(d_ready=1),
                dict(d_ready=1),
            ),
            (
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=0, d_corrupt=0, d_data=3285494450),
                dict(d_valid=1, d_opcode=0, d_source=1, d_denied=0, d_corrupt=0),
                dict(d_valid=1, d_opcode=1, d_source=2, d_denied=0, d_corrupt=0, d_data=3285494450),
            ),
            False,
        ),
        (
            (
                dict(a_valid=1, a_address=588, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=0),
                dict(),
                dict(a_valid=1, a_address=600, a_size=2, a_opcode=0, a_mask=15, a_data=3735928559, a_source=2),
            ),
            (
                dict(a_ready=1),
                dict(),
                dict(a_ready=1),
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
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=0, d_corrupt=0, d_data=3203395585),
                dict(),
                dict(d_valid=1, d_opcode=0, d_source=2, d_denied=0, d_corrupt=0),
            ),
            False,
        ),
        (
            (
                dict(d_ready=1),
                dict(),
                dict(d_ready=1),
            ),
            (
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=0, d_corrupt=0, d_data=3203395585),
                dict(),
                dict(d_valid=1, d_opcode=0, d_source=2, d_denied=0, d_corrupt=0),
            ),
            False,
        ),

        # An error on one port does not block a different valid transfer.
        (
            (
                dict(a_valid=1, a_address=604, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=0),
                dict(a_valid=1, a_address=600, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=1),
                dict(a_valid=1, a_address=596, a_size=2, a_opcode=0, a_mask=15, a_data=2863311530, a_source=2),
            ),
            (
                dict(a_ready=1),
                dict(a_ready=1),
                dict(a_ready=1),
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
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=1, d_corrupt=1, d_data=0),
                dict(d_valid=1, d_opcode=1, d_source=1, d_denied=0, d_corrupt=0, d_data=3735928559),
                dict(d_valid=1, d_opcode=0, d_source=2, d_denied=0, d_corrupt=0),
            ),
            False,
        ),
        (
            (
                dict(d_ready=1),
                dict(d_ready=1),
                dict(d_ready=1),
            ),
            (
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=1, d_corrupt=1, d_data=0),
                dict(d_valid=1, d_opcode=1, d_source=1, d_denied=0, d_corrupt=0, d_data=3735928559),
                dict(d_valid=1, d_opcode=0, d_source=2, d_denied=0, d_corrupt=0),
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
                dict(a_valid=1, a_address=588, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=0),
                dict(a_valid=1, a_address=600, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=1),
                dict(a_valid=1, a_address=596, a_size=2, a_opcode=4, a_mask=15, a_data=0, a_source=2),
            ),
            (
                dict(a_ready=1),
                dict(a_ready=1),
                dict(a_ready=1),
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
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=0, d_corrupt=0, d_data=3203395585),
                dict(d_valid=1, d_opcode=1, d_source=1, d_denied=0, d_corrupt=0, d_data=3735928559),
                dict(d_valid=1, d_opcode=1, d_source=2, d_denied=0, d_corrupt=0, d_data=2863311530),
            ),
            False,
        ),
        (
            (
                dict(d_ready=1),
                dict(d_ready=1),
                dict(d_ready=1),
            ),
            (
                dict(d_valid=1, d_opcode=1, d_source=0, d_denied=0, d_corrupt=0, d_data=3203395585),
                dict(d_valid=1, d_opcode=1, d_source=1, d_denied=0, d_corrupt=0, d_data=3735928559),
                dict(d_valid=1, d_opcode=1, d_source=2, d_denied=0, d_corrupt=0, d_data=2863311530),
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
    print('TileLink UL MPRAM tests passed')


if __name__ == '__main__':
    self_test()
