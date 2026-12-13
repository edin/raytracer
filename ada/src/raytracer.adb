--
-- Raytracer implementation in Ada
-- by John Perry (github: johnperry-math)
-- 2021
--
-- implementation of Scene type and the ray tracer
--

pragma Ada_2022;

with Ada.Numerics.Generic_Elementary_Functions;
with Interfaces;

package body RayTracer is

   subtype Int32 is Bitmap.Int32;
   subtype UInt8 is Interfaces.Unsigned_8;
   subtype Color_With_Transparency_Type is Bitmap.Pixel;
   use type Interfaces.Integer_32;

   type Float15 is digits 15;
   Far_Away : constant Float15 := 1_000_000.0;

   package Vectors is

      type Vector is record
         X, Y, Z: Float15;
      end record;
      -- 3-dimensional vectors

      function Create_Vector(X, Y, Z: Float15) return Vector;
      -- sets the Vector in the way you'd think
      pragma Inline_Always(Create_Vector);

      function Cross_Product(First, Second: Vector) return Vector;
      -- returns the cross product of First and Second
      pragma Inline_Always(Cross_Product);

      function Length(V: Vector) return Float15;
      -- Euclidean length of V
      pragma Inline_Always(Length);

      function Scale(V: Vector; K: Float15) return Vector;
      -- scales V by a factor of K
      pragma Inline_Always(Scale);
      function "*"(V: Vector; K: Float15) return Vector renames Scale;
      -- scales V by a factor of K

      procedure Self_Scale(V: in out Vector; K: Float15);
      -- scales V by a factor of K and stores result in V
      pragma Inline_Always(Self_Scale);

      function Normal(V: Vector) return Vector;
      -- returns a normalized V
      pragma Inline_Always(Normal);
      function "abs"(V: Vector) return Vector renames Normal;

      procedure Self_Norm(V: in out Vector);
      -- normalizes V
      pragma Inline_Always(Self_Norm);

      function Dot_Product(First, Second: Vector) return Float15;
      -- returns the dot product of First and Second
      pragma Inline_Always(Dot_Product);
      function "*"(First, Second: Vector) return Float15 renames Dot_Product;

      function "+"(First, Second: Vector) return Vector;
      -- returns the sum of First and Second
      pragma Inline_Always("+");

      function "-"(First, Second: Vector) return Vector;
      -- returns the difference of First and Second
      pragma Inline_Always("-");

   end Vectors;

   package body Vectors is

      -------------------------------------------------------------------------
      -- the next package, and the subsequent subprogram,
      -- make the square root function available

      package Float_Numerics is new Ada.Numerics.Generic_Elementary_Functions
            (
             Float_Type => Float15
            );

      function Sqrt(X: Float15) return Float15 renames Float_Numerics.Sqrt;

      -------------------------------------------------------------------------

      function Create_Vector(X, Y, Z: Float15) return Vector is
            ( ( X => X, Y => Y, Z => Z ) );

      function Cross_Product(First, Second: Vector) return Vector is
            (
                  Create_Vector(
                                     First.Y * Second.Z - First.Z * Second.Y,
                                     First.Z * Second.X - First.X * Second.Z,
                                     First.X * Second.Y - First.Y * Second.X
                                    )
                 );

      function Length(V: Vector) return Float15 is
            ( Sqrt( V.X * V.X + V.Y * V.Y + V.Z * V.Z ) );

      function Scale(V: Vector; K: Float15) return Vector is
            ( ( K * V.X, K * V.Y, K * V.Z ) );

      procedure Self_Scale(V: in out Vector; K: Float15) is
      begin
         V.X := @ * K;
         V.Y := @ * K;
         V.Z := @ * K;
      end Self_Scale;

      function Normal(V: Vector) return Vector is
         Mag: Float15 := Length(V);
      begin
         return Scale(
                      V,
                      (
                       if Mag = 0.0 then Far_Away
                       else 1.0 / Mag
                      )
                     );
      end Normal;

      procedure Self_Norm(V: in out Vector) is
         Mag: Float15 := Length(V);
      begin
         Self_Scale( V, ( if Mag = 0.0 then Far_Away else 1.0 / Mag ) );
      end Self_Norm;


      function Dot_Product(First, Second: Vector) return Float15 is
            ( First.X * Second.X + First.Y * Second.Y + First.Z * Second.Z );

      function "+"(First, Second: Vector) return Vector is
            ( Create_Vector( First.X + Second.X, First.Y + Second.Y, First.Z + Second.Z ) );

      function "-"(First, Second: Vector) return Vector is
            ( Create_Vector( First.X - Second.X, First.Y - Second.Y, First.Z - Second.Z ) );

   end Vectors;

   use Vectors;

   package Colors is

      type Color_Type is record
         Blue, Green, Red: Float15;
      end record;
      -- RGB channels only; for transparency channel see Color_With_Transparency

      White:         constant Color_Type := ( 1.0, 1.0, 1.0 );
      Grey:          constant Color_Type := ( 0.5, 0.5, 0.5 );
      Black:         constant Color_Type := ( 0.0, 0.0, 0.0 );
      Background:    constant Color_Type := Black;
      Default_Color: constant Color_Type := Black;

      function Create_Color( Red, Green, Blue: Float15 ) return Color_Type;

      function Scale( Color: Color_Type; K: Float15 ) return Color_Type;
      -- scales Color by a factor of K, returns result
      pragma Inline_Always(Scale);

      procedure Scale_Self( Color: in out Color_Type; K: Float15 );
      -- scales Color by a factor of K, modifies self
      pragma Inline_Always(Scale_Self);

      function "*"(First, Second: Color_Type) return Color_Type;
      -- componentwise product of First and Second, returns result
      pragma Inline_Always("*");

      procedure Color_Multiply_Self(First: in out Color_Type; Second: Color_Type);
      pragma Inline_Always(Color_Multiply_Self);

      function "+"(First, Second: Color_Type) return Color_Type;
      -- returns sum of First and Second
      pragma Inline_Always("+");

      function Legalize(C: Float15) return UInt8;
      -- modifies C, expected in the range 0.0 .. 1.0, to the range 0 .. 255,
      -- with values less than 0.0 converted to 0, and values greater than 1.0
      -- converted to 255
      pragma Inline_Always(Legalize);

      function To_Drawing_Color(C: Color_Type) return Color_With_Transparency_Type;
      -- converts RGB to RGBA with A = 255
      pragma Inline_Always(To_Drawing_Color);

   end Colors;

   package body Colors is

      function Create_Color(Red, Green, Blue: Float15) return Color_Type is
            ( Red => Red, Green => Green, Blue => Blue );

      function Scale( Color: Color_Type; K: Float15 ) return Color_Type is
            (
                  Red => K * Color.Red,
                  Green => K * Color.Green,
                  Blue => K * Color.Blue
                 );

      procedure Scale_Self( Color: in out Color_Type; K: Float15 ) is
      begin
         Color.Red := K * Color.Red;
         Color.Green := K * Color.Green;
         Color.Blue := K * Color.Blue;
      end Scale_Self;

      function "*"(First, Second: Color_Type) return Color_Type is
            (
                  Red   => First.Red * Second.Red,
                  Green => First.Green * Second.Green,
                  Blue  => First.Blue * Second.Blue
                 );

      procedure Color_Multiply_Self(First: in out Color_Type; Second: Color_Type)
      is
      begin
         First.Red := First.Red * Second.Red;
         First.Green := First.Green * Second.Green;
         First.Blue := First.Blue * Second.Blue;
      end Color_Multiply_Self;

      function "+"(First, Second: Color_Type) return Color_Type is
            (
                  Red   => First.Red + Second.Red,
                  Green => First.Green + Second.Green,
                  Blue  => First.Blue + Second.Blue
                 );

      function Legalize(C: Float15) return UInt8 is
            ( (
                    if C < 0.0 then 0
                    elsif C  > 1.0 then 255
                    else UInt8(Float15'Floor(C * 255.0))
                   ) );

      function To_Drawing_Color(C: Color_Type) return Color_With_Transparency_Type
      is
            (
                  Red   => Legalize(C.Red),
                  Green => Legalize(C.Green),
                  Blue  => Legalize(C.Blue),
                  Alpha => 255
                 );

   end Colors;

   use Colors;

   package Rays is


      type Ray_Type is record
         Start, Dir: Vector;
      end record;

      function Create_Ray(Start, Dir: Vector) return Ray_Type;
      pragma Inline_Always(Create_Ray);

   end Rays;

   package body Rays is

      function Create_Ray(start, dir: Vector) return Ray_Type is
         ( ( start => start, dir => dir ) );

   end Rays;

   use Rays;

   package Cameras is

      type Camera_Type is record
         Forward, Right, Up, Position: Vector;
      end record;

      function Create_Camera(Position, Target: Vector) return Camera_Type;
      -- creates a camera at Position that is looking at Target

   end Cameras;

   package body Cameras is

      function Create_Camera(Position, Target: Vector) return Camera_Type is

         Result: Camera_Type;

         Down: Vector := Create_Vector(0.0, -1.0, 0.0);
         Forward: Vector := Target - Position;

         -- computed later
         Right_Norm, Up_Norm: Vector;

      begin

         Result.Position := Position;
         Result.Forward := Normal(Forward);
         Result.Right := Cross_Product(Result.Forward, Down);
         Result.Up := Cross_Product(Result.Forward, Result.Right);

         Right_Norm := Normal(Result.Right);
         Up_Norm := Normal(Result.Up);

         Result.Right := Right_Norm * 1.5;
         Result.Up := Up_Norm * 1.5;
         return Result;

      end Create_Camera;

   end Cameras;

   use Cameras;

   package Lights is

      type Light_Type is private;
      -- Light_Type has a position and a color
      type Light_Array is array( Positive range <> ) of Light_Type;

      function Create_Light(Position: Vector; Color: Color_Type) return Light_Type;

      function Position_Of(Light: Light_Type) return Vector;
      -- the position vector of this Light
      pragma Inline_Always(Position_Of);

      function Color_Of(Light: Light_Type) return Color_Type;
      -- the RGB color of this Light
      pragma Inline_Always(Color_Of);

   private

      type Light_Type is record
         Position: Vector;
         Color: Color_Type;
      end record;

   end Lights;

   package body Lights is

      function Create_Light(Position: Vector; Color: Color_Type) return Light_Type
      is ( ( Position => Position, Color => Color ) );

      function Position_Of(Light: Light_Type) return Vector
      is ( Light.Position );

      function Color_Of(Light: Light_Type) return Color_Type
      is ( Light.Color );

   end Lights;

   use Lights;

   package Objects is

      type Object_Type is ( Sphere, Plane );

      type Surface_Type is ( Shiny, Checkerboard );

      type Surface_Properties is record
         Diffuse, Specular: Color_Type; -- what color is diffused, which one shines
         Reflect, Roughness: Float15;-- strength of reflection (0-1), how rough
      end record;

      procedure Get_Surface_Properties(
                                       Surface: Surface_Type;
                                       Position: Vector;
                                       Properties: out Surface_Properties
                                      );
      -- returns the properties of Surface from position Pos
      pragma Inline_Always(Get_Surface_Properties);

      type Thing_Type(Kind: Object_Type := Plane) is private;
      -- Thing_Type contains information on an object in the scene,
      -- which defaults to Plane
      type Thing_Array is array( Positive range <> ) of Thing_Type;

      function Surface_Of(Thing: Thing_Type) return Surface_Type;
      pragma Inline_Always(Surface_Of);

      type Intersection_Type is record
         Thing: Thing_Type;          -- the Thing intersected
         Ray:   Ray_Type;            -- the Ray intersecting
         Dist:  Float15 := Far_Away; -- distance between thing and Ray's source
      end record; -- information on an Intersection between light and object

      No_Intersection: constant Intersection_Type;
      -- used when a ray of light does not intersect an object

      procedure Create_Plane(
                             Thing: out Thing_Type;
                             Position: Vector;
                             Offset: Float15;
                             Surface: Surface_Type
                            );

      procedure Create_Sphere(
                              Thing: out Thing_Type;
                              Center: Vector;
                              Radius: Float15;
                              Surface: Surface_Type
                             );

      function Intersections(Ray: Ray_Type; Things: Thing_Array)
                             return Intersection_Type;
      -- description of Ray's intersection with Things
      pragma Inline_Always(Intersections);

      function Is_Shadowed
        (Ray : Ray_Type; Things : Thing_Array; Light_Distance : Float15)
         return Boolean;
      pragma Inline_Always(Is_Shadowed);

      function Object_Normal(Obj: Thing_Type; Position: Vector) return Vector;
      -- returns the normal vector of Obj's position and Pos
      pragma Inline_Always(Object_Normal);

   private

      type Thing_Type(Kind: Object_Type := Plane) is record
         Surface: Surface_Type := Shiny;
         case Kind is
            when Sphere =>
               Radius2: Float15 := 0.0;
               Center: Vector;
            when Plane =>
               Offset: Float15 := 0.0;
               Normal: Vector;
         end case;
      end record;

      No_Intersection: constant Intersection_Type := ( others => <> );

   end Objects;

   package body Objects is

      -------------------------------------------------------------------------
      -- the next package, and the following two subprograms,
      -- make the square root and floating-point exponentiation functions available

      package Float_Numerics is new Ada.Numerics.Generic_Elementary_Functions
            (
             Float_Type => Float15
            );

      function Sqrt(X: Float15) return Float15 renames Float_Numerics.Sqrt;

      function "**" (Left, Right : Float15) return Float15
                     renames Float_Numerics."**";

      -------------------------------------------------------------------------

      function Surface_Of(Thing: Thing_Type) return Surface_Type
      is ( Thing.Surface );

      procedure Get_Surface_Properties(
                                       Surface: Surface_Type;
                                       Position: Vector;
                                       Properties: out Surface_Properties
                                      )
      is
      begin

         case Surface is

            when Shiny =>

               Properties.Diffuse := White;
               Properties.Specular := Grey;
               Properties.Reflect := 0.7;
               Properties.Roughness := 250.0;

            when Checkerboard =>

               declare Val: constant Integer
                        := Integer( Float15'Floor(Position.Z)
                                    + Float15'Floor(Position.X) );
               begin

                  if Val mod 2 /= 0 then
                     Properties.Reflect := 0.1;
                     Properties.Diffuse := White;
                  else
                     Properties.Reflect := 0.7;
                     Properties.Diffuse := Black;
                  end if;

                  Properties.Specular := White;
                  Properties.Roughness := 150.0;

               end;

         end case;

      end Get_Surface_Properties;

      function Object_Distance( Obj: Thing_Type; Ray: Ray_Type ) return Float15 is
      begin

         case Obj.Kind is

         when Sphere =>

            declare
               Eo: constant Vector := Obj.Center - Ray.Start;
               V: constant Float15 := Eo * Ray.Dir;
            begin

               if V > 0.0 then
                  declare
                     Disc: constant Float15 := Obj.Radius2 - ( Eo * Eo - V * V );
                  begin
                     if Disc > 0.0 then
                        return V - Sqrt(Disc);
                     end if;
                  end;
               end if;

            end;

         when Plane =>

            declare
               Denom: constant Float15 := Obj.Normal * Ray.Dir;
            begin

               if Denom <= 0.0 then
                  return ( Obj.Normal * Ray.Start + Obj.Offset ) / ( -Denom );
               end if;

            end;

         end case;

         return Far_Away;

      end Object_Distance;
      pragma Inline_Always(Object_Distance);

      function Intersections(Ray: Ray_Type; Things: Thing_Array)
                             return Intersection_Type
      is
         Closest : Float15 := Far_Away;
         Which : Natural := 0;
      begin
         for I in Things'Range loop
            declare
               Distance : constant Float15 := Object_Distance (Things (I), Ray);
            begin
               if Distance < Closest then
                  Closest := Distance;
                  Which := I;
               end if;
            end;
         end loop;

         return
           (if Which = 0 then No_Intersection
            else (Thing => Things (Which), Ray => Ray, Dist => Closest));
      end Intersections;

      function Is_Shadowed
        (Ray : Ray_Type; Things : Thing_Array; Light_Distance : Float15)
         return Boolean
      is
      begin
         for Thing of Things loop
            declare
               Distance : constant Float15 := Object_Distance (Thing, Ray);
            begin
               if Distance < Far_Away and then Distance <= Light_Distance then
                  return True;
               end if;
            end;
         end loop;
         return False;
      end Is_Shadowed;

      function Object_Normal(Obj: Thing_Type; Position: Vector) return Vector is
            (
                        (
                              case Obj.Kind is
                                 when Sphere => ( Normal(Position - Obj.Center ) ),
                                 when Plane => ( Obj.Normal )
                             )
                 );

      function Create_Intersection(
                                   Thing: Thing_Type;
                                   Ray: Ray_Type;
                                   Dist: Float15
                                  )
                                   return Intersection_Type
      is ( ( Thing => Thing, Ray => Ray, Dist => Dist ) );
      pragma Inline_Always(Create_Intersection);

      procedure Create_Sphere(
                              Thing: out Thing_Type;
                              Center: Vector;
                              Radius: Float15;
                              Surface: Surface_Type
                             )
      is
      begin
         Thing := (
                   Kind    => Sphere,
                   Surface => Surface,
                   Radius2 => Radius * Radius,
                   Center  => Center
                  );
      end Create_Sphere;

      procedure Create_Plane(
                             Thing: out Thing_Type;
                             Position: Vector;
                             Offset: Float15;
                             Surface: Surface_Type
                            )
      is
      begin
         Thing := (
                   Kind    => Plane,
                   Surface => Surface,
                   Offset  => Offset,
                   Normal  => Position
                  );
      end Create_Plane;

   end Objects;

   use Objects;

   type Scene_Type (Thing_Count, Light_Count: Natural) is record
      Max_Depth: Natural;
      Things:    Thing_Array(1 .. Thing_Count);
      Lights:    Light_Array(1 .. Light_Count);
      Camera:    Camera_Type;
   end record;

   function Create_Default_Scene return Scene_Type is
      Scene_Lights : constant Lights.Light_Array :=
        (Lights.Create_Light (Vectors.Create_Vector (-2.0, 2.5, 0.0),
                              Colors.Create_Color (0.49, 0.07, 0.07)),
         Lights.Create_Light (Vectors.Create_Vector (1.5, 2.5, 1.5),
                              Colors.Create_Color (0.07, 0.07, 0.49)),
         Lights.Create_Light (Vectors.Create_Vector (1.5, 2.5, -1.5),
                              Colors.Create_Color (0.07, 0.49, 0.071)),
         Lights.Create_Light (Vectors.Create_Vector (0.0, 3.5, 0.0),
                              Colors.Create_Color (0.21, 0.21, 0.35)));
      Camera : constant Cameras.Camera_Type :=
        Cameras.Create_Camera (Vectors.Create_Vector (3.0, 2.0, 4.0),
                               Vectors.Create_Vector (-1.0, 0.5, 0.0));
      Things: Objects.Thing_Array( 1 .. 3 ); -- things present in the image
   begin
      Objects.Create_Plane
        (Things (1), Vectors.Create_Vector (0.0, 1.0, 0.0), 0.0, Objects.Checkerboard);
      Objects.Create_Sphere
        (Things (2), Vectors.Create_Vector (0.0, 1.0, -0.25), 1.0, Objects.Shiny);
      Objects.Create_Sphere
        (Things (3), Vectors.Create_Vector (-1.0, 0.5, 1.5), 0.5, Objects.Shiny);
      return (Thing_Count => Things'Length, Light_Count => Scene_Lights'Length,
              Max_Depth => 5, Things => Things, Lights => Scene_Lights,
              Camera => Camera);
   end Create_Default_Scene;

   Default_Scene : constant Scene_Type := Create_Default_Scene;

   -------------------------------------------------------------------------
   -- the next package, and the subsequent subprogram,
   -- make floating-point exponentiation available

   package Float_Numerics is new Ada.Numerics.Generic_Elementary_Functions
     (
      Float_Type => Float15
     );

   function "**" (Left, Right : Float15) return Float15
                  renames Float_Numerics."**";

   -------------------------------------------------------------------------

   function Get_Natural_Color(
                              Sp: Surface_Properties;
                              Position, Normal_Vector, Reflected_Direction: Vector;
                              Scene: Scene_Type
                             ) return Color_Type
   -- returns the "natural" color of an object with given surface properties
   is
      Result_Color : Color_Type := Black;
      Has_Diffuse : constant Boolean :=
        Sp.Diffuse.Red /= 0.0 or else Sp.Diffuse.Green /= 0.0
        or else Sp.Diffuse.Blue /= 0.0;
   begin
      for Light of Scene.Lights loop
         declare
            To_Light : constant Vector := Position_Of (Light) - Position;
            Light_Distance : constant Float15 := Length (To_Light);
            Light_Direction : constant Vector :=
              To_Light * (if Light_Distance = 0.0 then Far_Away
                          else 1.0 / Light_Distance);
            Illumination : constant Float15 := Light_Direction * Normal_Vector;
            Specular : constant Float15 := Light_Direction * Reflected_Direction;
            Lit : constant Boolean := Has_Diffuse and then Illumination > 0.0;
            Shiny : constant Boolean := Specular > 0.0;
            Shadow_Ray : constant Ray_Type :=
              (Start => Position, Dir => Light_Direction);
            Light_Color : constant Color_Type := Color_Of (Light);
         begin
            if (Lit or else Shiny)
              and then not Is_Shadowed (Shadow_Ray, Scene.Things, Light_Distance)
            then
               if Lit then
                  Result_Color := Result_Color
                    + Scale (Light_Color, Illumination) * Sp.Diffuse;
               end if;
               if Shiny then
                  Result_Color := Result_Color
                    + Scale (Light_Color, Specular ** Sp.Roughness) * Sp.Specular;
               end if;
            end if;
         end;
      end loop;

      return Result_Color;
   end Get_Natural_Color;

   function Shade(Isect: Intersection_Type; Scene: Scene_Type; Depth: Integer)
                  return Color_Type;

   function Trace_Ray(Ray: Ray_Type; Scene: Scene_Type; Depth: Integer)
                      return Color_Type
   -- traces Ray through Scene up to Depth reflections
   is
      Intersect: constant Intersection_Type := Intersections(Ray, Scene.Things);
   begin
      return (
              if Intersect.Dist < Far_Away
              then Shade(Intersect, Scene, Depth)
              else Background
             );
   end Trace_Ray;
   pragma Inline_Always(Trace_Ray);

   function Get_Reflection_Color(
                                 Properties: Surface_Properties;
                                 Position, Reflected_Direction: Vector;
                                 Scene: Scene_Type;
                                 Depth: Integer
                                )
                                 return Color_Type
   -- determines the color reflected off an object with the given Properties,
   -- with up to Depth reflections
   is
      Ray: constant Ray_Type := Create_Ray(Position, Reflected_Direction);
      Col: constant Color_Type := Trace_Ray(Ray, Scene, Depth + 1);
   begin
      return Scale(Col, Properties.Reflect);
   end Get_Reflection_Color;
   pragma Inline_Always(Get_Reflection_Color);

   function Shade(Isect: Intersection_Type; Scene: Scene_Type; Depth: Integer)
                  return Color_Type
   -- determine the shade of the object at Isect
   is

      D : Vector renames Isect.Ray.Dir;
      Scaled: constant Vector := D * Isect.Dist;
      Position: constant Vector := Scaled + Isect.Ray.Start;
      Normal_Vector: constant Vector
        := Object_Normal(Isect.Thing, Position);
      Normal_Dot_D: constant Float15 := Normal_Vector * D;
      Normal_Scaled: constant Vector := Normal_Vector * ( Normal_Dot_D * 2.0 );
      Reflect_Dir: constant Vector := D - Normal_Scaled;

      Natural_Color, Reflected_Color: Color_Type;
      Properties: Surface_Properties;

   begin

      -- get the properties of the surface at the intersection;
      -- determine the natural and reflected colors,
      -- then return their sum

      Get_Surface_Properties(
                             Surface_Of(Isect.Thing),
                             Position,
                             Properties
                            );
      Natural_Color
        := Get_Natural_Color(
                             Properties,
                             Position,
                             Normal_Vector,
                             Normal(Reflect_Dir),
                             Scene
                            );
      Reflected_Color
        := (
            if Depth >= Scene.Max_Depth then Grey
            else Get_Reflection_Color(
              Properties, Position, Reflect_Dir, Scene, Depth
             )
           );
      return Background + Natural_Color + Reflected_Color;
   end Shade;

   function Get_Point(X, Y: Int32; Cam: Camera_Type; Width, Height: Int32)
                      return Vector
   -- gets the 3d point seen by a Camera at position (x,y) in an image
   -- of given width and height
   is

      Fwidth: constant Float15 := Float15(Width);
      Fheight: constant Float15 := Float15(Height);
      Recenter_X: constant Float15
        := ( Float15(X) - Fwidth / 2.0 ) / 2.0 / Fheight;
      Recenter_Y: constant Float15
        := - ( Float15(Y) - Fheight / 2.0 ) / 2.0 / Fheight;
      Vx: constant Vector := Cam.Right * Recenter_X;
      Vy: constant Vector := Cam.Up * Recenter_Y;
      V: constant Vector := Vx + Vy;
      Z: constant Vector := Cam.Forward + V;

   begin
      return Normal(Z);
   end Get_Point;

   procedure Render_Scene
     (Image : out Bitmap.Bitmap_Data; Width, Height : Bitmap.Int32)
   is
      Scene : Scene_Type renames Default_Scene;
      Ray: Ray_Type;
      Position: Int32;
   begin

      Ray.Start := Scene.Camera.Position;

      for Y in 0 .. Height - 1 loop

         Position := Y * Width;

         for X in 0 .. Width - 1 loop

            Ray.Dir := Get_Point(X, Y, Scene.Camera, Width, Height);
            Image (Image'First + Integer (Position + X))
              := To_Drawing_Color(Trace_Ray(Ray, Scene, 0));
         end loop;

      end loop;

   end Render_Scene;

end RayTracer;
