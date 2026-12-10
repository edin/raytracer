--
-- Raytracer implementation in Ada
-- by John Perry (github: johnperry-math)
-- 2021
--
-- specification of Scene type and the ray tracer
--

with Bitmap;

package RayTracer is

   procedure Render_Scene
     (Image : out Bitmap.Bitmap_Data; Width, Height : Bitmap.Int32);
   -- Renders the sample scene into a bitmap of the given dimensions.

end RayTracer;
