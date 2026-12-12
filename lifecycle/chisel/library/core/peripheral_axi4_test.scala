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

package lifecycle.mpram.axi4

import chisel3._
import chiseltest._
import org.scalatest.flatspec.AnyFlatSpec

// Bus transactions advance the DUT only at the protocol's handshake edges.
final class BusTransactions(dut: PeripheralDesign, port: Int = 0) {
  private val bus = dut.io.bus(port)
  private val base = BigInt(0)

  def initialize(): Unit = {
    bus.awvalid.poke(false.B)
    bus.awaddr.poke(0.U)
    bus.awlen.poke(0.U)
    bus.awsize.poke(0.U)
    bus.awburst.poke(0.U)
    bus.awid.poke(0.U)
    bus.awlock.poke(false.B)
    bus.wvalid.poke(false.B)
    bus.wdata.poke(0.U)
    bus.wstrb.poke(0.U)
    bus.wlast.poke(false.B)
    bus.bready.poke(false.B)
    bus.arvalid.poke(false.B)
    bus.araddr.poke(0.U)
    bus.arlen.poke(0.U)
    bus.arsize.poke(0.U)
    bus.arburst.poke(0.U)
    bus.arid.poke(0.U)
    bus.arlock.poke(false.B)
    bus.rready.poke(false.B)
  }

  def read(offset: Int): BigInt = transfer(base + offset, 0, false, 15)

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
    if (writing) {
      // Submit W first to exercise the independence of AW and W.
      bus.wvalid.poke(true.B)
      bus.wdata.poke(value.U)
      bus.wstrb.poke(lanes.U)
      bus.wlast.poke(true.B)
      await(bus.wready)
      dut.clock.step()
      bus.wvalid.poke(false.B)
      bus.awvalid.poke(true.B)
      bus.awaddr.poke(address.U)
      bus.awsize.poke(2.U)
      bus.awburst.poke(1.U)
      bus.awid.poke(1.U)
      await(bus.awready)
      dut.clock.step()
      bus.awvalid.poke(false.B)
      await(bus.bvalid)
      bus.bresp.expect(0.U)
      bus.bid.expect(1.U)
      bus.bready.poke(true.B)
      dut.clock.step()
      bus.bready.poke(false.B)
      BigInt(0)
    } else {
      bus.arvalid.poke(true.B)
      bus.araddr.poke(address.U)
      bus.arsize.poke(2.U)
      bus.arburst.poke(1.U)
      bus.arid.poke(2.U)
      await(bus.arready)
      dut.clock.step()
      bus.arvalid.poke(false.B)
      await(bus.rvalid)
      bus.rresp.expect(0.U)
      bus.rid.expect(2.U)
      bus.rlast.expect(true.B)
      val result = bus.rdata.peek().litValue
      bus.rready.poke(true.B)
      dut.clock.step()
      bus.rready.poke(false.B)
      result
    }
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
        port.awvalid.poke(true.B)
        port.awaddr.poke(designBase.U)
        port.awsize.poke(2.U)
        port.awburst.poke(1.U)
        port.wvalid.poke(true.B)
        port.wdata.poke(value.U)
        port.wstrb.poke(lanes.U)
        port.wlast.poke(true.B)
      }
      dut.clock.step()
      dut.io.bus.foreach { port =>
        port.awvalid.poke(false.B)
        port.wvalid.poke(false.B)
        port.bready.poke(true.B)
      }
      dut.clock.step(2)
      (0 until 2).foreach(index => new BusTransactions(dut, index).initialize())
    }
    writeTogether(1)
    assert(host.read(0) == BigInt("1234ab11", 16))
    writeTogether(2)
    assert(host.read(0) == BigInt("12342211", 16))
  }
}

class PeripheralTest extends AnyFlatSpec with ChiselScalatestTester {
  "The MPRAM AXI4 peripheral" should "complete its reference transactions" in {
    test(PeripheralChecks.design())(PeripheralChecks.run)
  }
}
