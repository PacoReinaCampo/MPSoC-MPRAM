// Copyright (c) 2022-2023 by the author(s)
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// furnished to do so, subject to the following conditions:
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.
// Author(s):
// Paco Reina Campo <pacoreinacampo@queenfield.tech>

package lifecycle.mpram.apb4

import chisel3._
import chiseltest._
import org.scalatest.flatspec.AnyFlatSpec

// Bus transactions advance the DUT only at the protocol's handshake edges.
final class BusTransactions(dut: PeripheralDesign, port: Int = 0) {
  private val bus = dut.io.bus(port)
  private val base = BigInt(0)

  def initialize(): Unit = {
    bus.psel.poke(false.B)
    bus.penable.poke(false.B)
    bus.paddr.poke(0.U)
    bus.pwrite.poke(false.B)
    bus.pwdata.poke(0.U)
    bus.pstrb.poke(0.U)
    bus.pprot.poke(0.U)
  }

  def read(offset: Int): BigInt = transfer(base + offset, 0, false, 0)

  def write(offset: Int, value: BigInt, lanes: Int = 15): Unit = {
    transfer(base + offset, value, true, lanes)
    ()
  }

  private def await(signal: Bool): Unit = {
    var elapsed = 0
    while (!signal.peek().litToBoolean && elapsed < 64) {
      dut.clock.step()
      elapsed += 1
    }
    signal.expect(true.B)
  }

  private def transfer(address: BigInt, value: BigInt, writing: Boolean, lanes: Int): BigInt = {
    bus.psel.poke(true.B)
    bus.penable.poke(false.B)
    bus.paddr.poke(address.U)
    bus.pwrite.poke(writing.B)
    bus.pwdata.poke(value.U)
    bus.pstrb.poke(lanes.U)
    dut.clock.step()
    bus.penable.poke(true.B)
    await(bus.pready)
    bus.pslverr.expect(false.B)
    val result = bus.prdata.peek().litValue
    dut.clock.step()
    bus.psel.poke(false.B)
    bus.penable.poke(false.B)
    result
  }

}

object PeripheralChecks {
  def design(): PeripheralDesign = new PeripheralDesign()

  def run(dut: PeripheralDesign): Unit = {
    val host = new BusTransactions(dut)
    (0 until 2).foreach(port => new BusTransactions(dut, port).initialize())

    dut.io.busReset.poke(true.B)
    dut.clock.step(2)
    dut.io.busReset.poke(false.B)

    val peer = new BusTransactions(dut, 1)
    host.write(0, BigInt("12345678", 16))
    assert(peer.read(0) == BigInt("12345678", 16))
    peer.write(0, 0xab00, 2)
    assert(host.read(0) == BigInt("1234ab78", 16))
    // The lowest port wins overlapping lanes. Nonoverlapping lanes both persist.
    val designBase = 0
    def writeTogether(secondMask: Int): Unit = {
      for (index <- 0 until 2) {
        val port = dut.io.bus(index)
        val value = if (index == 0) 0x000011 else 0x002222
        val lanes = if (index == 0) 1 else secondMask
        port.psel.poke(true.B)
        port.paddr.poke(designBase.U)
        port.pwrite.poke(true.B)
        port.pwdata.poke(value.U)
        port.pstrb.poke(lanes.U)
      }
      dut.clock.step()
      dut.io.bus.foreach(_.penable.poke(true.B))
      dut.io.bus.foreach(_.pready.expect(true.B))
      dut.clock.step()
      (0 until 2).foreach(index => new BusTransactions(dut, index).initialize())
    }
    writeTogether(1)
    assert(host.read(0) == BigInt("1234ab11", 16))
    writeTogether(2)
    assert(host.read(0) == BigInt("12342211", 16))
  }
}

class PeripheralTest extends AnyFlatSpec with ChiselScalatestTester {
  "The MPRAM APB4 peripheral" should "complete its reference transactions" in {
    test(PeripheralChecks.design())(PeripheralChecks.run)
  }
}
