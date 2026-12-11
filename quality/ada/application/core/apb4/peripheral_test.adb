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

      Signals.Psel := True;
      Signals.Paddr := Address;
      Signals.Pwrite := Writing;
      Signals.Pwdata := Data;
      Signals.Pstrb := (if Writing then Strobe else 0);
      Step (Signals);
      Require (not Reply.Pready, "APB setup cannot complete a transfer");
      Signals.Penable := True;
      loop
         Step (Signals);
         exit when Reply.Pready;
      end loop;
      Require (not Reply.Pslverr, "APB access response");
      Result := Reply.Prdata;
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
        ((Psel => True, Pwrite => True, Paddr => Base, Pwdata => 16#BBAA#, Pstrb => 3, others => <>),
         (Psel => True, Pwrite => True, Paddr => Base, Pwdata => 16#1122_3344#, Pstrb => 15, others => <>));
      Clock_Both
        ((Psel => True, Penable => True, Pwrite => True, Paddr => Base,
          Pwdata => 16#BBAA#, Pstrb => 3, others => <>),
         (Psel => True, Penable => True, Pwrite => True, Paddr => Base,
          Pwdata => 16#1122_3344#, Pstrb => 15, others => <>));
      Require (Replies (0).Pready and Replies (1).Pready, "both APB ports complete");
   end;
   Verify_Read (0, 16#1122_BBAA#);
   Ada.Text_IO.Put_Line ("MPRAM APB4 tests passed");
end Peripheral_Test;
