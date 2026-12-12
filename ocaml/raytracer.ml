type vec = { x : float; y : float; z : float }

let vec x y z = { x; y; z }
let add a b = vec (a.x +. b.x) (a.y +. b.y) (a.z +. b.z)
let sub a b = vec (a.x -. b.x) (a.y -. b.y) (a.z -. b.z)
let scale k v = vec (k *. v.x) (k *. v.y) (k *. v.z)
let multiply a b = vec (a.x *. b.x) (a.y *. b.y) (a.z *. b.z)
let dot a b = a.x *. b.x +. a.y *. b.y +. a.z *. b.z
let length v = sqrt (dot v v)
let unit v = scale (1. /. length v) v

let cross a b =
  vec
    (a.y *. b.z -. a.z *. b.y)
    (a.z *. b.x -. a.x *. b.z)
    (a.x *. b.y -. a.y *. b.x)

type thing =
  | Plane of { normal : vec; offset : float }
  | Sphere of { center : vec; radius_squared : float }

let black = vec 0. 0. 0.
let grey = vec 0.5 0.5 0.5
let white = vec 1. 1. 1.

let things = [|
  Plane { normal = vec 0. 1. 0.; offset = 0. };
  Sphere { center = vec 0. 1. (-0.25); radius_squared = 1. };
  Sphere { center = vec (-1.) 0.5 1.5; radius_squared = 0.25 };
|]

let lights = [|
  (vec (-2.) 2.5 0., vec 0.49 0.07 0.07);
  (vec 1.5 2.5 1.5, vec 0.07 0.07 0.49);
  (vec 1.5 2.5 (-1.5), vec 0.07 0.49 0.071);
  (vec 0. 3.5 0., vec 0.21 0.21 0.35);
|]

(* A miss is NaN, which fails the distance comparisons below. *)
let distance origin direction = function
  | Plane { normal; offset } ->
      let denominator = dot normal direction in
      if denominator > 0. then nan
      else (dot normal origin +. offset) /. (-.denominator)
  | Sphere { center; radius_squared } ->
      let offset = sub center origin in
      let projection = dot offset direction in
      if projection < 0. then nan
      else
        let discriminant =
          radius_squared -. (dot offset offset -. projection *. projection)
        in
        if discriminant < 0. then nan
        else
          let hit = projection -. sqrt discriminant in
          if hit = 0. then nan else hit

let is_shadowed origin direction light_distance =
  Array.exists
    (fun thing -> distance origin direction thing <= light_distance)
    things

let rec trace origin direction depth =
  let closest = ref (-1) in
  let closest_distance = ref infinity in
  for i = 0 to Array.length things - 1 do
    let hit = distance origin direction things.(i) in
    if hit <= !closest_distance then (
      closest := i;
      closest_distance := hit
    )
  done;
  if !closest < 0 then black
  else
    let point = add (scale !closest_distance direction) origin in
    let normal, diffuse, specular, roughness, reflectivity =
      match things.(!closest) with
      | Plane { normal; _ } ->
          let white_tile =
            (int_of_float (floor point.x) + int_of_float (floor point.z)) mod 2 <> 0
          in
          if white_tile then (normal, white, white, 150., 0.1)
          else (normal, black, white, 150., 0.7)
      | Sphere { center; _ } ->
          (unit (sub point center), white, grey, 250., 0.7)
    in
    let reflection = sub direction (scale 2. (scale (dot normal direction) normal)) in
    let reflection_unit = unit reflection in
    let shade color (position, tint) =
      let offset = sub position point in
      let light_distance = length offset in
      let light_direction = scale (1. /. light_distance) offset in
      if is_shadowed point light_direction light_distance then color
      else
        let illumination = dot light_direction normal in
        let highlight = dot light_direction reflection_unit in
        let diffuse_light =
          if illumination > 0. then scale illumination tint else black
        in
        let specular_light =
          if highlight > 0. then scale (highlight ** roughness) tint else black
        in
        add (add color (multiply diffuse_light diffuse))
          (multiply specular_light specular)
    in
    let natural = Array.fold_left shade black lights in
    let reflected =
      if depth >= 5 then grey
      else scale reflectivity (trace point reflection (depth + 1))
    in
    add natural reflected

let header_size = 54

let bitmap width height =
  let pixels = width * height * 4 in
  let bytes = Bytes.make (header_size + pixels) '\000' in
  let write32 offset value = Bytes.set_int32_le bytes offset (Int32.of_int value) in
  Bytes.set bytes 0 'B';
  Bytes.set bytes 1 'M';
  write32 2 (Bytes.length bytes);
  write32 10 header_size;
  write32 14 40;
  write32 18 width;
  write32 22 (-height);
  Bytes.set_uint16_le bytes 26 1;
  Bytes.set_uint16_le bytes 28 32;
  write32 34 pixels;
  bytes

let channel value = int_of_float (max 0. (min 1. value) *. 255.)

let render bytes width height =
  let camera = vec 3. 2. 4. in
  let forward = unit (sub (vec (-1.) 0.5 0.) camera) in
  let right = scale 1.5 (unit (cross forward (vec 0. (-1.) 0.))) in
  let up = scale 1.5 (unit (cross forward right)) in
  let w = float_of_int width and h = float_of_int height in
  let started = Unix.gettimeofday () in
  for y = 0 to height - 1 do
    let dy = (-.(float_of_int y -. h /. 2.)) /. 2. /. h in
    for x = 0 to width - 1 do
      let dx = (float_of_int x -. w /. 2.) /. 2. /. h in
      let direction = unit (add (add (scale dx right) (scale dy up)) forward) in
      let color = trace camera direction 0 in
      let offset = header_size + (y * width + x) * 4 in
      Bytes.set_uint8 bytes offset (channel color.z);
      Bytes.set_uint8 bytes (offset + 1) (channel color.y);
      Bytes.set_uint8 bytes (offset + 2) (channel color.x);
      Bytes.set_uint8 bytes (offset + 3) 255
    done
  done;
  (Unix.gettimeofday () -. started) *. 1000.

let () =
  let width = ref 500 and height = ref 500 in
  let output = ref "ocaml-raytracer.bmp" in
  let options = [
    ("--width", Arg.Set_int width, "Image width");
    ("--height", Arg.Set_int height, "Image height");
    ("--output", Arg.Set_string output, "BMP path");
  ] in
  Arg.parse options (fun arg -> raise (Arg.Bad ("Unexpected argument " ^ arg)))
    "Usage: RayTracer [--width N] [--height N] [--output FILE]";
  let max_pixels = (min 0xffff_ffff Sys.max_string_length - header_size) / 4 in
  if !width < 1 || !height < 1 || !width > max_pixels / !height then (
    prerr_endline "Invalid bitmap dimensions";
    exit 1
  );
  let bytes = bitmap !width !height in
  let elapsed = render bytes !width !height in
  let file = open_out_bin !output in
  Fun.protect ~finally:(fun () -> close_out file) (fun () -> output_bytes file bytes);
  Printf.printf "render time_ms=%.4f width=%d height=%d output=\"%s\"\n"
    elapsed !width !height !output
