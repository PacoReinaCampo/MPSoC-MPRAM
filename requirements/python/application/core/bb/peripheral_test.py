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

"""Three-port BackBone MPRAM self-test."""

from pathlib import Path
import sys

# Load the matching model without depending on the current working directory.
sys.path.insert(0, str(Path(__file__).resolve().parents[3] / 'library' / 'core' / 'bb'))

from peripheral_design import PeripheralDesign


def self_test():
    ram = PeripheralDesign(base_addr=384, depth_words=7, ports=3)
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
                dict(per_en=1, per_addr=192, per_we=0, per_din=0),
                dict(per_en=1, per_addr=194, per_we=0, per_din=0),
                dict(per_en=1, per_addr=196, per_we=0, per_din=0),
            ),
            (
                dict(per_dout=0),
                dict(per_dout=0),
                dict(per_dout=0),
            ),
            False,
        ),
        (
            (
                dict(per_en=1, per_addr=193, per_we=0, per_din=0),
                dict(per_en=1, per_addr=195, per_we=0, per_din=0),
                dict(per_en=1, per_addr=197, per_we=0, per_din=0),
            ),
            (
                dict(per_dout=0),
                dict(per_dout=0),
                dict(per_dout=0),
            ),
            False,
        ),

        # Different ports write distinct addresses on the same clock.
        (
            (
                dict(per_en=1, per_addr=192, per_we=3, per_din=22136),
                dict(per_en=1, per_addr=194, per_we=3, per_din=61185),
                dict(per_en=1, per_addr=196, per_we=3, per_din=52137),
            ),
            (
                dict(),
                dict(),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(per_en=1, per_addr=193, per_we=3, per_din=4660),
                dict(per_en=1, per_addr=195, per_we=3, per_din=43981),
                dict(per_en=1, per_addr=197, per_we=3, per_din=61677),
            ),
            (
                dict(),
                dict(),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(per_en=1, per_addr=196, per_we=0, per_din=0),
                dict(per_en=1, per_addr=192, per_we=0, per_din=0),
                dict(per_en=1, per_addr=194, per_we=0, per_din=0),
            ),
            (
                dict(per_dout=52137),
                dict(per_dout=22136),
                dict(per_dout=61185),
            ),
            False,
        ),
        (
            (
                dict(per_en=1, per_addr=197, per_we=0, per_din=0),
                dict(per_en=1, per_addr=193, per_we=0, per_din=0),
                dict(per_en=1, per_addr=195, per_we=0, per_din=0),
            ),
            (
                dict(per_dout=61677),
                dict(per_dout=4660),
                dict(per_dout=43981),
            ),
            False,
        ),

        # The lowest numbered port wins a full-word collision.
        (
            (
                dict(per_en=1, per_addr=198, per_we=3, per_din=13124),
                dict(per_en=1, per_addr=198, per_we=3, per_din=30600),
                dict(per_en=1, per_addr=198, per_we=3, per_din=48076),
            ),
            (
                dict(),
                dict(),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(per_en=1, per_addr=199, per_we=3, per_din=4386),
                dict(per_en=1, per_addr=199, per_we=3, per_din=21862),
                dict(per_en=1, per_addr=199, per_we=3, per_din=39338),
            ),
            (
                dict(),
                dict(),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(per_en=1, per_addr=198, per_we=0, per_din=0),
            ),
            (
                dict(),
                dict(),
                dict(per_dout=13124),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(per_en=1, per_addr=199, per_we=0, per_din=0),
            ),
            (
                dict(),
                dict(),
                dict(per_dout=4386),
            ),
            False,
        ),

        # Overlapping byte writes merge the lanes that have different destinations.
        (
            (
                dict(per_en=1, per_addr=198, per_we=2, per_din=43520),
                dict(per_en=1, per_addr=198, per_we=3, per_din=41394),
                dict(),
            ),
            (
                dict(),
                dict(),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(),
                dict(),
                dict(per_en=1, per_addr=199, per_we=3, per_din=50132),
            ),
            (
                dict(),
                dict(),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(per_en=1, per_addr=196, per_we=0, per_din=0),
                dict(per_en=1, per_addr=198, per_we=0, per_din=0),
                dict(),
            ),
            (
                dict(per_dout=52137),
                dict(per_dout=43698),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(per_en=1, per_addr=197, per_we=0, per_din=0),
                dict(per_en=1, per_addr=199, per_we=0, per_din=0),
                dict(),
            ),
            (
                dict(per_dout=61677),
                dict(per_dout=50132),
                dict(),
            ),
            False,
        ),

        # Read-before-write uses the pre-edge word on every reading port.
        (
            (
                dict(per_en=1, per_addr=198, per_we=0, per_din=0),
                dict(per_en=1, per_addr=198, per_we=3, per_din=61441),
                dict(per_en=1, per_addr=198, per_we=0, per_din=0),
            ),
            (
                dict(per_dout=43698),
                dict(),
                dict(per_dout=43698),
            ),
            False,
        ),
        (
            (
                dict(per_en=1, per_addr=199, per_we=0, per_din=0),
                dict(per_en=1, per_addr=199, per_we=3, per_din=48879),
                dict(per_en=1, per_addr=199, per_we=0, per_din=0),
            ),
            (
                dict(per_dout=50132),
                dict(),
                dict(per_dout=50132),
            ),
            False,
        ),
        (
            (
                dict(per_en=1, per_addr=198, per_we=0, per_din=0),
                dict(),
                dict(per_en=1, per_addr=204, per_we=3, per_din=48879),
            ),
            (
                dict(per_dout=61441),
                dict(),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(per_en=1, per_addr=199, per_we=0, per_din=0),
                dict(),
                dict(per_en=1, per_addr=205, per_we=3, per_din=57005),
            ),
            (
                dict(per_dout=48879),
                dict(),
                dict(),
            ),
            False,
        ),

        # An error on one port does not block a different valid transfer.
        (
            (
                dict(per_en=1, per_addr=206, per_we=0, per_din=0),
                dict(per_en=1, per_addr=204, per_we=0, per_din=0),
                dict(per_en=1, per_addr=202, per_we=3, per_din=43690),
            ),
            (
                dict(per_dout=0),
                dict(per_dout=48879),
                dict(),
            ),
            False,
        ),
        (
            (
                dict(per_en=1, per_addr=207, per_we=0, per_din=0),
                dict(per_en=1, per_addr=205, per_we=0, per_din=0),
                dict(per_en=1, per_addr=203, per_we=3, per_din=43690),
            ),
            (
                dict(per_dout=0),
                dict(per_dout=57005),
                dict(),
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
                dict(per_en=1, per_addr=198, per_we=0, per_din=0),
                dict(per_en=1, per_addr=204, per_we=0, per_din=0),
                dict(per_en=1, per_addr=202, per_we=0, per_din=0),
            ),
            (
                dict(per_dout=61441),
                dict(per_dout=48879),
                dict(per_dout=43690),
            ),
            False,
        ),
        (
            (
                dict(per_en=1, per_addr=199, per_we=0, per_din=0),
                dict(per_en=1, per_addr=205, per_we=0, per_din=0),
                dict(per_en=1, per_addr=203, per_we=0, per_din=0),
            ),
            (
                dict(per_dout=48879),
                dict(per_dout=57005),
                dict(per_dout=43690),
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
    print('BackBone MPRAM tests passed')


if __name__ == '__main__':
    self_test()
