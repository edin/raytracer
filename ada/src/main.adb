--
-- Raytracer implementation in Ada
-- by John Perry (github: johnperry-math)
-- 2021
--
-- main program
--

-- Ada packages

with Ada.Text_IO; use Ada.Text_IO; -- I/O
with Ada.Real_Time;                -- timing
with Ada.Command_Line; use Ada.Command_Line;
with Ada.Strings; use Ada.Strings;
with Ada.Strings.Fixed; use Ada.Strings.Fixed;

-- local packages

with Bitmap;
with RayTracer;

with Interfaces;

-- @summary
-- creates, draws, and saves an image of two shiny balls
-- on a checkerboard
procedure Main is

   use type Ada.Real_Time.Time;
   use type Interfaces.Integer_32;
   subtype Int32 is Bitmap.Int32;

   Start, Stop : Ada.Real_Time.Time;

   function Option(Name, Default: String) return String is
      I: Positive := 1;
   begin
      while I < Argument_Count loop
         if Argument(I) = Name then
            return Argument(I + 1);
         end if;
         I := I + 2;
      end loop;
      return Default;
   end Option;

   subtype Dimension is Int32 range 1 .. Int32'Last;
   Width:  constant Dimension := Dimension'Value(Option("--width", "500"));
   Height: constant Dimension := Dimension'Value(Option("--height", "500"));
   Output: constant String := Option("--output", "ada-raytracer.bmp");

   Bmp: Bitmap.Bitmap_Data( 1 .. Integer( Width * Height ) ); -- bitmap to save

begin

   -- render and time the rendering

   Start := Ada.Real_Time.Clock;

   RayTracer.Render_Scene(Bmp, Width, Height);

   Stop := Ada.Real_Time.Clock;

   Bitmap.Save_RGB_Bitmap(Bmp, Width, Height, 32, Output);
   Put_Line(
      "render time_ms="
      & Trim (Duration'Image (Ada.Real_Time.To_Duration (Stop - Start) * 1000), Left)
      & " width=" & Trim(Int32'Image(Width), Left)
      & " height=" & Trim(Int32'Image(Height), Left)
      & " output=""" & Output & """");

end Main;
