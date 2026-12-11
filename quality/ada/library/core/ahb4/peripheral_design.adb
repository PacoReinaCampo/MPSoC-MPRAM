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

with Interfaces; use Interfaces;

package body Peripheral_Design is
   subtype Wide is Unsigned_64;

   --  Translate a byte address to its aligned register or RAM word offset.
   function Decode (Device : Model; Address : Word) return Word is
      Offset : Word;
   begin
      if Address < Device.Config.Base_Address or else
        Wide (Address - Device.Config.Base_Address) >= Device.Window
      then
         raise Decode_Error;
      end if;
      Offset := (Address - Device.Config.Base_Address) and not 3;

      return Offset;
   end Decode;

   --  Compute the lane enables for naturally aligned byte, halfword, or word access.
   function Transfer_Lanes (Address : Word; Size : Natural) return Word is
   begin
      if Size > 2 or else Address mod (2 ** Size) /= 0 then
         raise Access_Error;
      end if;
      return Shift_Left (2 ** (2 ** Size) - 1, Natural (Address and 3));
   end Transfer_Lanes;

   function Byte_Mask (Lanes : Word) return Word is
      Mask : Word := 0;
   begin
      if Lanes > 15 then
         raise Access_Error;
      end if;
      for Lane in 0 .. 3 loop
         if (Lanes and Shift_Left (1, Lane)) /= 0 then
            Mask := Mask or Shift_Left (255, 8 * Lane);
         end if;
      end loop;
      return Mask;
   end Byte_Mask;

   function Merge (Old_Value, Data, Mask : Word) return Word is
     ((Old_Value and not Mask) or (Data and Mask));

   procedure Reset_Core (Device : in out Model) is
   begin
      null;  --  Reset the bus interface without disturbing RAM.
   end Reset_Core;

   procedure Initialize (Device : in out Model; Config : Configuration := (others => <>))
   is
      Window : constant Wide := 4 * Wide (Config.Depth_Words);
   begin
      if Config.Base_Address mod 4 /= 0 or Wide (Config.Base_Address) + Window > 2 ** 32 then
         raise Constraint_Error with "invalid peripheral address window";
      end if;

      Device := (Port_Count => Device.Port_Count, Config => Config,
                 Window => Window, others => <>);
      Device.Ports := (others => (others => <>));
      Reset_Core (Device);
   end Initialize;

   function Read_Register
     (Device : in out Model; Offset, Lanes : Word; Commit : Boolean) return Word
   is
      pragma Unreferenced (Lanes);
      pragma Unreferenced (Commit);

   begin
      --  The first access to an unwritten word returns its power-on value.
      if Device.Core.Memory.Contains (Offset) then
         return Device.Core.Memory.Element (Offset);
      end if;
      return 0;
   end Read_Register;

   procedure Write_Register (Device : in out Model; Offset, Data, Mask : Word) is

   begin
      Device.Core.Memory.Include (Offset,
        Merge (Read_Register (Device, Offset, 15, False), Data, Mask));
   end Write_Register;

   function Access_Read
     (Device : in out Model; Address, Lanes : Word; Commit : Boolean := True) return Word
   is
      Offset : constant Word := Decode (Device, Address);
   begin
      if Lanes = 0 then
         return 0;
      end if;
      return Read_Register (Device, Offset, Lanes, Commit) and Byte_Mask (Lanes);
   end Access_Read;

   procedure Access_Write
     (Device : in out Model; Port_State : in out Peripheral_Design.Port_State;
      Address, Data, Lanes : Word; Commit : Boolean := True)
   is

      Offset : constant Word := Decode (Device, Address);
      Mask : constant Word := Byte_Mask (Lanes);
   begin
      if Commit and Mask /= 0 then
         Port_State.Store_Valid := True;
         Port_State.Store_Offset := Offset;
         Port_State.Store_Data := Data;
         Port_State.Store_Mask := Mask;
      end if;
   end Access_Write;

   procedure Tick_Bus
     (Device : in out Model; Port_State : in out Peripheral_Design.Port_State;
      Signals : Bus_Input; Reply : out Bus_Output)
   is
      Address, Lanes : Word;

   begin
      Reply := (others => <>);
      --  The saved address phase uses HWDATA from the current data phase.
      if Port_State.Pending then
         if Port_State.Error_Phase then
            Reply.Hresp := True;
         elsif Port_State.Delay_Left > 0 then
            Port_State.Delay_Left := Port_State.Delay_Left - 1;
            Reply.Hreadyout := False;
         else
            begin
               Address := Port_State.Saved.Haddr;
               Lanes := Transfer_Lanes (Address, Port_State.Saved.Hsize);
               if Port_State.Saved.Hwrite then
                  Access_Write (Device, Port_State, Address, Signals.Hwdata, Lanes,
                                Commit => Signals.Hready);
               else
                  Reply.Hrdata :=
                    Access_Read (Device, Address, Lanes, Commit => Signals.Hready);
               end if;
            exception
               when Decode_Error | Access_Error =>
                  Reply.Hresp := True;
                  Reply.Hreadyout := False;
                  Port_State.Error_Phase := True;
            end;
         end if;
      end if;

      --  A completed data phase may accept the next address on the same edge.
      if Reply.Hreadyout and Signals.Hready then
         Port_State.Pending := Signals.Hsel and Signals.Htrans in 2 .. 3;
         Port_State.Error_Phase := False;
         Port_State.Saved := Signals;
         Port_State.Delay_Left := Device.Config.Wait_States;
      end if;
   end Tick_Bus;

   procedure Tick
     (Device   : in out Model;
      Requests : Bus_Input_Array;
      Reset    : Boolean;
      Replies  : out Bus_Output_Array)
   is
      Port_Copy : Port_State;
      Output_Index : Natural;
   begin
      if Requests'Length /= Device.Port_Count or Replies'Length /= Device.Port_Count then
         raise Constraint_Error with "expected one request and reply per RAM port";
      end if;
      if Reset then
         Device.Ports := (others => (others => <>));
         Replies := (others => (others => <>));
         return;
      end if;

      for Signals of Requests loop
         if not Signals.Hresetn then
            raise Constraint_Error with "use the shared RAM reset argument";
         end if;
      end loop;

      --  Evaluate every port against the pre-edge contents.
      for Index in Device.Ports'Range loop
         Port_Copy := Device.Ports (Index);
         Output_Index := Replies'First + (Index - 1);
         Tick_Bus (Device, Port_Copy, Requests (Requests'First + (Index - 1)),
                   Replies (Output_Index));
         Device.Ports (Index) := Port_Copy;
      end loop;

      --  Apply writes from lowest to highest priority. Disjoint lanes merge.
      for Index in reverse Device.Ports'Range loop
         Port_Copy := Device.Ports (Index);
         if Port_Copy.Store_Valid then
            Write_Register (Device, Port_Copy.Store_Offset, Port_Copy.Store_Data,
                            Port_Copy.Store_Mask);
            Device.Ports (Index).Store_Valid := False;
         end if;
      end loop;
   end Tick;

   function Peek (Device : Model; Address : Word) return Word is
      Offset : constant Word := Decode (Device, Address);
   begin
      if Address mod 4 /= 0 then
         raise Access_Error;
      end if;
      if Device.Core.Memory.Contains (Offset) then
         return Device.Core.Memory.Element (Offset);
      end if;
      return 0;
   end Peek;
end Peripheral_Design;
