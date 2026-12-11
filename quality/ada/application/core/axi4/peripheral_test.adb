-- Copyright (c) 2020-2024 by the author(s)                                      --
--                                                                               --
-- Permission is hereby granted, free of charge, to any person obtaining a copy  --
-- of this software and associated documentation files (the "Software"), to deal --
-- in the Software without restriction, including without limitation the rights  --
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell     --
-- copies of the Software, and to permit persons to whom the Software is         --
-- furnished to do so, subject to the following conditions:                      --
--                                                                               --
-- The above copyright notice and this permission notice shall be included in    --
-- all copies or substantial portions of the Software.                           --
--                                                                               --
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR    --
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,      --
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE   --
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER        --
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, --
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN     --
-- THE SOFTWARE.                                                                 --
--                                                                               --
-- ============================================================================= --
-- Author(s):                                                                    --
--   Paco Reina Campo <pacoreinacampo@queenfield.tech>                           --
--                                                                               --

with Ada.Text_IO;
with Peripheral_Design; use Peripheral_Design;

procedure Peripheral_Test is
   use type Word;

   Base : constant Word := 16#180#;
   Device : Model (2);
   Reply : Bus_Output;
   Replies : Bus_Output_Array (0 .. 1);
   Resetting : Boolean := False;
   Cycles : Natural := 0;

   procedure Require (Condition : Boolean; Message : String) is
   begin
      if not Condition then
         raise Program_Error with Message;
      end if;
   end Require;

   --  A finite cycle budget makes deadlocked handshakes fail the test.
   procedure Step (Signals : Bus_Input) is
   begin
      Cycles := Cycles + 1;
      Require (Cycles <= 4096, "cycle budget exceeded");
      Tick (Device, (0 => Signals, 1 => (others => <>)), Resetting, Replies);
      Reply := Replies (0);
   end Step;

   procedure Reset_Bus is
   begin
      Resetting := True;
      Step ((others => <>));
      Resetting := False;
   end Reset_Bus;

   --  Drive a complete transaction through this protocol's public tick API.
   procedure Exchange
     (Offset : Word; Writing : Boolean; Data, Strobe : Word; Result : out Word)
   is
      Address : constant Word := Base + Offset;
      Signals : Bus_Input;
   begin

      if Writing then
         --  Supply W before AW to exercise the independent channel buffers.
         Signals := (Wvalid => True, Wdata => Data, Wstrb => Strobe, others => <>);
         Step (Signals);
         Require (Reply.Wready, "AXI write data accepted");
         Signals := (Awvalid => True, Awaddr => Address, others => <>);
         Step (Signals);
         Require (Reply.Awready, "AXI write address accepted");
         Step ((Bready => True, others => <>));
         Require (Reply.Bvalid and Reply.Bresp = 0, "AXI write response");
         Result := 0;
      else
         Step ((Arvalid => True, Araddr => Address, others => <>));
         Require (Reply.Arready, "AXI read address accepted");
         Step ((Rready => True, others => <>));
         Require (Reply.Rvalid and Reply.Rlast and Reply.Rresp = 0, "AXI read response");
         Result := Reply.Rdata;
      end if;
   end Exchange;

   procedure Write_Word (Offset, Data : Word; Strobe : Word := 15) is
      Ignored : Word;
   begin
      Exchange (Offset, True, Data, Strobe, Ignored);
   end Write_Word;

   procedure Verify_Read (Offset, Expected : Word) is
      Data : Word;
   begin
      Exchange (Offset, False, 0, 15, Data);
      Require (Data = Expected, "unexpected value at offset" & Word'Image (Offset) &
        ": expected" & Word'Image (Expected) & ", observed" & Word'Image (Data));
   end Verify_Read;

begin
   Initialize (Device, (Base_Address => Base, others => <>));
   Reset_Bus;

   --  Test zero initialization, byte strobes, and reset retention.
   Verify_Read (0, 0);
   Write_Word (0, 16#1122_3344#);
   Write_Word (0, 16#AA00_CC00#, 10);
   Verify_Read (0, 16#AA22_CC44#);
   Reset_Bus;
   Verify_Read (0, 16#AA22_CC44#);
   Require (Peek (Device, Base) = 16#AA22_CC44#, "RAM peek");

   --  Overlapping bytes go to port zero. Other bytes still reach memory.
   declare
      procedure Clock_Both (First, Second : Bus_Input) is
      begin
         Tick (Device, (0 => First, 1 => Second), False, Replies);
      end Clock_Both;
   begin
      Clock_Both
        ((Awvalid => True, Awaddr => Base, Wvalid => True, Wdata => 16#BBAA#, Wstrb => 3, others => <>),
         (Awvalid => True, Awaddr => Base, Wvalid => True, Wdata => 16#1122_3344#, others => <>));
      Clock_Both ((Bready => True, others => <>), (Bready => True, others => <>));
      Require (Replies (0).Bvalid and Replies (1).Bvalid, "both AXI ports complete");
   end;
   Verify_Read (0, 16#1122_BBAA#);
   Ada.Text_IO.Put_Line ("MPRAM AXI4 tests passed");
end Peripheral_Test;
