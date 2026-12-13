unit RayTracer;

interface

uses Math, SysUtils, RenderBitmap;

type
  Surface = class;

  Vector = record
    x, y, z: Double;
    class operator Add(const a, b: Vector): Vector;
    class operator Subtract(const a, b: Vector): Vector;
    class operator Multiply(k: Double; const b: Vector): Vector;

    constructor Create(x, y, z: Double);

    function Dot(const v: Vector): Double;
    function Norm(): Vector;
    function Cross(const v: Vector): Vector;
    function Length(): Double;
  end;

  RGBColor = record
    b, g, r, a: Byte
  end;

  Color = record
    r, g, b: Double;

    class var White: Color;
    class var Grey: Color;
    class var Black: Color;
    class var Background: Color;
    class var DefaultColor: Color;

    constructor Create(r, g, b: Double);

    class operator Add(const a, b: Color): Color;
    class operator Multiply(k: Double; const b: Color): Color;
    class operator Multiply(const a, b: Color): Color;
    class function Clamp(v: Double): Byte; static;

    function ToDrawingColor: RGBColor;
  end;

  Camera = record
    ForwardDir: Vector;
    Right: Vector;
    Up: Vector;
    Pos: Vector;
    constructor Create(pos: Vector; lookAt: Vector);
  end;

  Thing = class;

  Ray = record
    Start: Vector;
    Dir: Vector;
    constructor Create(const start, dir: Vector);
  end;

  Intersection = record
    Thing: Thing;
    Ray: Ray;
    Dist: Double;
    constructor Create(Thing: Thing; const Ray: Ray; dist: Double);
    class function Invalid: Intersection; static;
    function IsValid: boolean;
  end;

  Thing = class(TObject)
  public
    function IntersectionDistance(const Ray: Ray): Double; virtual; abstract;
    function Normal(const pos: Vector): Vector; virtual; abstract;
    function Surface: Surface; virtual; abstract;
  end;

  Surface = class abstract
  public
    function Diffuse(const pos: Vector): Color; virtual; abstract;
    function Specular(const pos: Vector): Color; virtual; abstract;
    function Reflect(const pos: Vector): Double; virtual; abstract;
    function Roughness: Integer; virtual; abstract;
  end;

  ShinySurface = class(Surface)
  public
    function Diffuse(const pos: Vector): Color; override;
    function Specular(const pos: Vector): Color; override;
    function Reflect(const pos: Vector): Double; override;
    function Roughness: Integer; override;
  end;

  CheckerboardSurface = class(Surface)
  public
    function Diffuse(const pos: Vector): Color; override;
    function Specular(const pos: Vector): Color; override;
    function Reflect(const pos: Vector): Double; override;
    function Roughness: Integer; override;
  end;

  Light = record
    Pos: Vector;
    Color: Color;
    constructor Create(pos: Vector; Color: Color);
  end;

  Scene = class(TObject)
  public
    things: array of Thing;
    lights: array of Light;
    xcamera: Camera;
    constructor Create;
  end;

  RayTracerEngine = class
  private
    MaxDepth: Integer;
    Scene: Scene;
    function IsShadowed(const Ray: Ray; lightDistance: Double): Boolean;
  public
    constructor Create;
    function Intersections(const Ray: Ray): Intersection;
    function TraceRay(const Ray: Ray; depth: Integer): Color;
    function Shade(isect: Intersection; depth: Integer): Color;
    function GetReflectionColor(Thing: Thing; const pos, normal, rd: Vector;
      depth: Integer): Color;
    function GetNaturalColor(Thing: Thing; const pos, norm, rd: Vector): Color;
    procedure Render(Scene: Scene; img: TBitmap);
  end;

  Sphere = class(Thing)
  private
    radius2: Double;
    center: Vector;
    _surface: Surface;
  public
    function IntersectionDistance(const Ray: Ray): Double; override;
    function Normal(const pos: Vector): Vector; override;
    function Surface: Surface; override;
    constructor Create(center: Vector; radius: Double; Surface: Surface);
  end;

  Plane = class(Thing)
  private
    norm: Vector;
    offset: Double;
    _surface: Surface;
  public
    function IntersectionDistance(const Ray: Ray): Double; override;
    function Normal(const pos: Vector): Vector; override;
    function Surface: Surface; override;
    constructor Create(norm: Vector; offset: Double; Surface: Surface);
  end;

implementation
{ Vector }
constructor Vector.Create(x, y, z: Double);
begin
  Self.x := x;
  Self.y := y;
  Self.z := z;
end;

function Vector.Cross(const v: Vector): Vector;
begin
  Result.x := y * v.z - z * v.y;
  Result.y := z * v.x - x * v.z;
  Result.z := x * v.y - y * v.x;
end;

function Vector.Dot(const v: Vector): Double;
begin
  Result := (x * v.x) + (y * v.y) + (z * v.z);
end;

function Vector.Length: Double;
begin
  Result := Sqrt(x * x + y * y + z * z);
end;

class operator Vector.Multiply(k: Double; const b: Vector): Vector;
begin
  Result.x := k * b.x;
  Result.y := k * b.y;
  Result.z := k * b.z;
end;

function Vector.Norm: Vector;
var
  divBy, m: Double;
begin
  m := Self.Length();

  if (m = 0) then
    divBy := MaxDouble
  else
    divBy := 1.0 / m;

  Result := divBy * Self;
end;

class operator Vector.Subtract(const a, b: Vector): Vector;
begin
  Result.x := a.x - b.x;
  Result.y := a.y - b.y;
  Result.z := a.z - b.z;
end;

class operator Vector.Add(const a, b: Vector): Vector;
begin
  Result.x := a.x + b.x;
  Result.y := a.y + b.y;
  Result.z := a.z + b.z;
end;

{ Color }

class operator Color.Add(const a, b: Color): Color;
begin
  Result.r := a.r + b.r;
  Result.g := a.g + b.g;
  Result.b := a.b + b.b;
end;

class operator Color.Multiply(k: Double; const b: Color): Color;
begin
  Result.r := k * b.r;
  Result.g := k * b.g;
  Result.b := k * b.b;
end;

class function Color.Clamp(v: Double): Byte;
begin
  if v > 255 then
    Result := 255
  else
    Result := Byte(Floor(v));
end;

constructor Color.Create(r, g, b: Double);
begin
  Self.r := r;
  Self.g := g;
  Self.b := b;
end;

class operator Color.Multiply(const a, b: Color): Color;
begin
  Result.r := a.r * b.r;
  Result.g := a.g * b.g;
  Result.b := a.b * b.b;
end;

function Color.ToDrawingColor: RGBColor;
begin
  Result.r := Color.Clamp(Self.r * 255.0);
  Result.g := Color.Clamp(Self.g * 255.0);
  Result.b := Color.Clamp(Self.b * 255.0);
  Result.a := 255;
end;

{ Camera }

constructor Camera.Create(pos, lookAt: Vector);
var
  down: Vector;
begin
  down := Vector.Create(0.0, -1.0, 0.0);

  Self.Pos := pos;
  Self.ForwardDir := (lookAt - Self.Pos).Norm;
  Self.Right := 1.5 * Self.ForwardDir.Cross(down).Norm();
  Self.Up := 1.5 * Self.ForwardDir.Cross(Self.Right).Norm();
end;

{ Ray }

constructor Ray.Create(const start, dir: Vector);
begin
  Self.Start := start;
  Self.Dir := dir;
end;

{ Intersection }

constructor Intersection.Create(Thing: Thing; const Ray: Ray; dist: Double);
begin
  Self.Thing := Thing;
  Self.Ray := Ray;
  Self.Dist := dist;
end;

class function Intersection.Invalid: Intersection;
begin
  Result.Thing := nil;
  Result.Dist := 0;
end;

function Intersection.IsValid: boolean;
begin
  Result := Assigned(Self.Thing);
end;

{ Light }
constructor Light.Create(pos: Vector; Color: Color);
begin
  Self.Pos := pos;
  Self.Color := Color;
end;

{ Sphere }
constructor Sphere.Create(center: Vector; radius: Double; Surface: Surface);
begin
  Self.radius2 := radius * radius;
  Self.center := center;
  Self._surface := Surface;
end;

function Sphere.IntersectionDistance(const Ray: Ray): Double;
var
  eo: Vector;
  v, dist, disc: Double;
begin
  eo := Self.center - Ray.Start;
  v := eo.Dot(Ray.Dir);
  dist := 0;

  if (v >= 0) then
  begin
    disc := Self.radius2 - (eo.Dot(eo) - (v * v));
    if (disc >= 0) then
    begin
      dist := v - Sqrt(disc);
    end;
  end;

  if (dist = 0) then
    Result := MaxInt
  else
    Result := dist;
end;

function Sphere.Normal(const pos: Vector): Vector;
begin
  Result := (pos - Self.center).Norm;
end;

function Sphere.Surface: Surface;
begin
  Result := Self._surface;
end;

{ ShinySurface }
function ShinySurface.Diffuse(const pos: Vector): Color;
begin
  Result := Color.White;
end;

function ShinySurface.Reflect(const pos: Vector): Double;
begin
  Result := 0.7;
end;

function ShinySurface.Roughness: Integer;
begin
  Result := 250;
end;

function ShinySurface.Specular(const pos: Vector): Color;
begin
  Result := Color.Grey;
end;

{ CheckerboardSurface }
function CheckerboardSurface.Diffuse(const pos: Vector): Color;
begin
  if ((Floor(pos.z) + Floor(pos.x)) mod 2) <> 0 then
    Result := Color.White
  else
    Result := Color.Black;
end;

function CheckerboardSurface.Reflect(const pos: Vector): Double;
begin
  if ((Floor(pos.z) + Floor(pos.x)) mod 2) <> 0 then
    Result := 0.1
  else
    Result := 0.7;
end;

function CheckerboardSurface.Roughness: Integer;
begin
  Result := 150;
end;

function CheckerboardSurface.Specular(const pos: Vector): Color;
begin
  Result := Color.White;
end;

{ Plane }

constructor Plane.Create(norm: Vector; offset: Double; Surface: Surface);
begin
  Self.norm := norm;
  Self.offset := offset;
  Self._surface := Surface;
end;

function Plane.IntersectionDistance(const Ray: Ray): Double;
var
  denom: Double;
begin
  denom := Self.norm.Dot(Ray.Dir);
  if denom > 0 then
    Result := MaxInt
  else
    Result := (norm.Dot(Ray.Start) + offset) / (-denom);
end;

function Plane.Normal(const pos: Vector): Vector;
begin
  Result := Self.norm;
end;

function Plane.Surface: Surface;
begin
  Result := _surface;
end;

{ RayTracerEngine }
constructor RayTracerEngine.Create;
begin
  Self.MaxDepth := 5;
end;

function RayTracerEngine.IsShadowed(const Ray: Ray;
  lightDistance: Double): Boolean;
var
  item: Thing;
  distance: Double;
begin
  for item in Scene.things do
  begin
    distance := item.IntersectionDistance(Ray);
    if (distance < MaxInt) and (distance <= lightDistance) then
      Exit(True);
  end;
  Result := False;
end;

function RayTracerEngine.GetNaturalColor(Thing: Thing;
  const pos, norm, rd: Vector): Color;
var
  diffuseColor, specularColor: Color;
  offset, direction, reflectionUnit: Vector;
  shadowRay: Ray;
  lightDistance, inverseLength, illumination, specular: Double;
  roughness: Integer;
  hasDiffuse, lit, shiny: Boolean;
  item: Light;
  material: Surface;
begin
  Result := Color.DefaultColor;
  material := Thing.Surface;
  diffuseColor := material.Diffuse(pos);
  specularColor := material.Specular(pos);
  roughness := material.Roughness;
  reflectionUnit := rd.Norm;
  hasDiffuse := (diffuseColor.r <> 0) or (diffuseColor.g <> 0) or
    (diffuseColor.b <> 0);
  shadowRay.Start := pos;

  for item in Scene.lights do
  begin
    offset := item.Pos - pos;
    lightDistance := offset.Length;
    if lightDistance = 0 then
      inverseLength := MaxDouble
    else
      inverseLength := 1.0 / lightDistance;
    direction := inverseLength * offset;
    illumination := direction.Dot(norm);
    specular := direction.Dot(reflectionUnit);
    lit := hasDiffuse and (illumination > 0);
    shiny := specular > 0;
    if not (lit or shiny) then
      Continue;

    shadowRay.Dir := direction;
    if IsShadowed(shadowRay, lightDistance) then
      Continue;

    if lit then
      Result := Result + diffuseColor * (illumination * item.Color);
    if shiny then
      Result := Result + specularColor * (Math.IntPower(specular, roughness) * item.Color);
  end;
end;

function RayTracerEngine.GetReflectionColor(Thing: Thing;
  const pos, normal, rd: Vector; depth: Integer): Color;
var
  r: Ray;
begin
  r := Ray.Create(pos, rd);
  Result := Thing.Surface.Reflect(pos) * Self.TraceRay(r, depth + 1);
end;

function RayTracerEngine.Intersections(const Ray: Ray): Intersection;
var
  distance, closest: Double;
  item, hit: Thing;
begin
  closest := MaxInt;
  hit := nil;
  for item in Scene.things do
  begin
    distance := item.IntersectionDistance(Ray);
    if distance < closest then
    begin
      closest := distance;
      hit := item;
    end;
  end;
  if hit = nil then
    Result := Intersection.Invalid()
  else
    Result := Intersection.Create(hit, Ray, closest);
end;

procedure RayTracerEngine.Render(Scene: Scene; img: TBitmap);
var
  x, y, w, h: Integer;
  destColor: Color;
  testRay: Ray;
  c: RGBColor;
  pos: Integer;
  start: PBYTE;

  function getPoint(x, y: Integer; Camera: Camera): Vector;
  var
    screenWidth, screenHeight, recenterX, recenterY: Double;
  begin
    screenWidth := w;
    screenHeight := h;
    recenterX := (x - screenWidth / 2.0) / 2.0 / screenHeight;
    recenterY := -(y - screenHeight / 2.0) / 2.0 / screenHeight;
    Result := (Camera.ForwardDir + ((recenterX * Camera.Right) +
      (recenterY * Camera.Up))).Norm();
  end;

begin
  Self.Scene := Scene;
  w := img.Width;
  h := img.Height;

  for y := 0 to h - 1 do
  begin
    start := img.ScanLine[y];
    pos := 0;
    for x := 0 to w - 1 do
    begin
      testRay.Start := Scene.xcamera.Pos;
      testRay.Dir := getPoint(x, y, Scene.xcamera);

      destColor := Self.TraceRay(testRay, 0);

      c := destColor.ToDrawingColor;
      start[pos] := c.b;
      start[pos + 1] := c.g;
      start[pos + 2] := c.r;
      start[pos + 3] := 255;
      pos := pos + 4;
    end;
  end;
end;

function RayTracerEngine.Shade(isect: Intersection; depth: Integer): Color;
var
  d: Vector;
  pos, normal, reflectDir: Vector;
  naturalColor, reflectedColor: Color;

begin
  d := isect.Ray.Dir;
  pos := (isect.Dist * d) + isect.Ray.Start;
  normal := isect.Thing.Normal(pos);
  reflectDir := d - (2.0 * normal.Dot(d) * normal);

  naturalColor := Color.Background + Self.GetNaturalColor(isect.Thing, pos,
    normal, reflectDir);

  if depth >= Self.MaxDepth then
    reflectedColor := Color.Grey
  else
    reflectedColor := Self.GetReflectionColor(isect.Thing, pos, normal,
      reflectDir, depth);

  Result := naturalColor + reflectedColor;
end;

function RayTracerEngine.TraceRay(const Ray: Ray; depth: Integer): Color;
var
  isect: Intersection;
begin
  isect := Self.Intersections(Ray);
  if (isect.IsValid()) then
  begin
    Result := Self.Shade(isect, depth);
  end
  else
  begin
    Result := Color.Background;
  end;
end;

{ Scene }
constructor Scene.Create;
var
  shiny: ShinySurface;
  checkerboard: CheckerboardSurface;
begin
  SetLength(things, 3);
  SetLength(lights, 4);

  shiny := ShinySurface.Create;
  checkerboard := CheckerboardSurface.Create;

  things[0] := (Plane.Create(Vector.Create(0.0, 1.0, 0.0), 0.0, checkerboard));
  things[1] := (Sphere.Create(Vector.Create(0.0, 1.0, -0.25), 1.0, shiny));
  things[2] := (Sphere.Create(Vector.Create(-1.0, 0.5, 1.5), 0.5, shiny));

  lights[0] := (Light.Create(Vector.Create(-2.0, 2.5, 0.0), Color.Create(0.49, 0.07, 0.07)));
  lights[1] := (Light.Create(Vector.Create(1.5, 2.5, 1.5), Color.Create(0.07, 0.07, 0.49)));
  lights[2] := (Light.Create(Vector.Create(1.5, 2.5, -1.5), Color.Create(0.07, 0.49, 0.071)));
  lights[3] := (Light.Create(Vector.Create(0.0, 3.5, 0.0), Color.Create(0.21, 0.21, 0.35)));

  Self.xcamera := Camera.Create(Vector.Create(3.0, 2.0, 4.0), Vector.Create(-1.0, 0.5, 0.0));
end;

initialization
  Color.White := Color.Create(1, 1, 1);
  Color.Grey := Color.Create(0.5, 0.5, 0.5);
  Color.Black := Color.Create(0, 0, 0);

  Color.DefaultColor := Color.Black;
  Color.Background := Color.Black;
end.
