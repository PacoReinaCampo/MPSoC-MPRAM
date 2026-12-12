// Copyright (c) 2020-2024 by the author(s)                                      //
//                                                                               //
// Permission is hereby granted, free of charge, to any person obtaining a copy  //
// of this software and associated documentation files (the "Software"), to deal //
// in the Software without restriction, including without limitation the rights  //
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     //
// copies of the Software, and to permit persons to whom the Software is         //
// furnished to do so, subject to the following conditions:                      //
//                                                                               //
// The above copyright notice and this permission notice shall be included in    //
// all copies or substantial portions of the Software.                           //
//                                                                               //
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    //
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      //
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   //
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        //
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, //
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     //
// THE SOFTWARE.                                                                 //
//                                                                               //
// ============================================================================= //
// Author(s):                                                                    //
//   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           //
//                                                                               //
///////////////////////////////////////////////////////////////////////////////////

use core_library_ahb4::code::peripheral_design::*;

fn main() {
    let mut invalid = Config::default();
    invalid.base_addr |= 1;
    assert!(Model::new(invalid).is_err());

    let config = Config::default();
    let mut model = Model::new(config).expect("valid configuration");

    let mut idle = Input::default();
    let mut value: u32;
    assert_eq!(model.cycle(), 0);
    idle.reset = true;
    model.tick(idle);
    idle.reset = false;
    assert_eq!(model.cycle(), 1);
    // Verify little-endian byte enables, alignment and reset retention.
    value = 0xaabbccdd;
    assert_eq!(model.write(4, 4, value), STATUS_OK);
    value = 0x12;
    assert_eq!(model.write(5, 1, value), STATUS_OK);
    assert_eq!(read_into(&mut model, 4, 4, &mut value), STATUS_OK);
    assert_eq!(value, 0xaabb12dd);
    assert_eq!(read_into(&mut model, 6, 2, &mut value), STATUS_OK);
    assert_eq!(value, 0xaabb);
    assert_eq!(read_into(&mut model, 5, 2, &mut value), STATUS_ACCESS_ERROR);
    assert!(read_into(&mut model, (config.depth_words * 4) as u32, 4, &mut value) != STATUS_OK);
    idle.reset = true;
    model.tick(idle);
    idle.reset = false;
    assert_eq!(peek_into(&mut model, config.base_addr + 4, &mut value), STATUS_OK);
    assert_eq!(value, 0xaabb12dd);
    // Both writes retire on this edge. The low port owns the overlapping byte.
    let mut requests = [Input::default(); 2];
    let responses;
    for i in 0..2 {
        requests[i as usize].h_sel = true;
        requests[i as usize].h_write = true;
        requests[i as usize].h_trans = 2;
        if i == 0 {
            requests[i as usize].h_size = 0;
        } else {
            requests[i as usize].h_size = 2;
        }
        requests[i as usize].h_addr = config.base_addr + 8;
    }
    let _ = model.tick_ports(&requests[..], false).expect("valid RAM port count");

    for i in 0..2 {
        requests[i as usize].h_sel = false;
        if i == 0 {
            requests[i as usize].hw_data = 0xcd;
        } else {
            requests[i as usize].hw_data = 0x12345678;
        }
    }
    responses = model.tick_ports(&requests[..], false).expect("valid RAM port count");

    assert!(responses[0].h_ready_out && responses[1].h_ready_out);
    assert_eq!(peek_into(&mut model, config.base_addr + 8, &mut value), STATUS_OK);
    assert_eq!(value, 0x123456cd);
    let before = model.cycle();
    let _ = model.tick_ports(&[], false).expect("valid RAM port count");
    assert!(model.cycle() == before + 1);
    println!("MPRAM / AHB4 passed");
}

fn read_into(model: &mut Model, offset: u32, bytes: u32, value: &mut u32) -> Status {
    let (data, status) = model.read(offset, bytes);
    if status == STATUS_OK {
        *value = data;
    }
    status
}

fn peek_into(model: &mut Model, address: u32, value: &mut u32) -> Status {
    let (data, status) = model.peek(address);
    *value = data;
    status
}
