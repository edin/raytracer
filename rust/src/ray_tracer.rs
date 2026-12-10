#![allow(unused_must_use, dead_code)]

extern crate rayon;
use std::fs::File;
use std::io::{self, BufWriter, Write};
use std::time::Instant;

use std::{env, ops};

use rayon::prelude::*;

const FAR_AWAY: f64 = 1000000.0;

struct Image {
    width: u32,
    height: u32,
    pixels: Vec<u8>,
}

impl Image {
    fn new(width: u32, height: u32) -> Self {
        Self {
            width,
            height,
            pixels: vec![0; width as usize * height as usize * 4],
        }
    }

    fn set_pixel(&mut self, x: u32, y: u32, color: RgbColor) {
        let offset = (y as usize * self.width as usize + x as usize) * 4;
        self.pixels[offset..offset + 4].copy_from_slice(&[color.b, color.g, color.r, color.a]);
    }

    fn save(&self, path: String) -> io::Result<()> {
        const HEADER_SIZE: u32 = 54;
        let size = self.pixels.len() as u32;
        let mut header = [0; HEADER_SIZE as usize];
        header[0..2].copy_from_slice(b"BM");
        header[2..6].copy_from_slice(&(HEADER_SIZE + size).to_le_bytes());
        header[10..14].copy_from_slice(&HEADER_SIZE.to_le_bytes());
        header[14..18].copy_from_slice(&40u32.to_le_bytes());
        header[18..22].copy_from_slice(&self.width.to_le_bytes());
        header[22..26].copy_from_slice(&(-(self.height as i32)).to_le_bytes());
        header[26..28].copy_from_slice(&1u16.to_le_bytes());
        header[28..30].copy_from_slice(&32u16.to_le_bytes());
        header[34..38].copy_from_slice(&size.to_le_bytes());

        let mut file = BufWriter::new(File::create(path)?);
        file.write_all(&header)?;
        file.write_all(&self.pixels)?;
        file.flush()
    }
}

#[derive(Debug, Copy, Clone)]
struct RgbColor {
    b: u8,
    g: u8,
    r: u8,
    a: u8,
}

#[derive(Debug, Copy, Clone)]
struct Vector {
    x: f64,
    y: f64,
    z: f64,
}

impl Vector {
    fn new(x: f64, y: f64, z: f64) -> Vector {
        Vector { x, y, z }
    }

    fn mag(&self) -> f64 {
        let value = self.x * self.x + self.y * self.y + self.z * self.z;
        value.sqrt()
    }

    fn norm(&self) -> Vector {
        let mag = self.mag();
        let div = if mag == 0.0 { FAR_AWAY } else { 1.0 / mag };
        *self * div
    }

    fn dot(&self, v: Vector) -> f64 {
        self.x * v.x + self.y * v.y + self.z * v.z
    }
}

impl ops::Add<Vector> for Vector {
    type Output = Self;

    fn add(self, v: Vector) -> Self {
        Self::new(self.x + v.x, self.y + v.y, self.z + v.z)
    }
}

impl ops::Sub<Vector> for Vector {
    type Output = Self;

    fn sub(self, v: Vector) -> Self {
        Self::new(self.x - v.x, self.y - v.y, self.z - v.z)
    }
}

impl ops::Mul<Vector> for Vector {
    type Output = Self;

    fn mul(self, v: Self) -> Self {
        Self::new(
            self.y * v.z - self.z * v.y,
            self.z * v.x - self.x * v.z,
            self.x * v.y - self.y * v.x,
        )
    }
}

impl ops::Mul<f64> for Vector {
    type Output = Self;

    fn mul(self, k: f64) -> Self {
        Self::new(k * self.x, k * self.y, k * self.z)
    }
}

#[derive(Debug, Copy, Clone)]
struct Color {
    r: f64,
    g: f64,
    b: f64,
}

const COLOR_WHITE: Color = Color {
    r: 1.0,
    g: 1.0,
    b: 1.0,
};
const COLOR_GREY: Color = Color {
    r: 0.5,
    g: 0.5,
    b: 0.5,
};
const COLOR_BLACK: Color = Color {
    r: 0.0,
    g: 0.0,
    b: 0.0,
};
const COLOR_BACKGROUND: Color = COLOR_BLACK;
const COLOR_DEFAULT_COLOR: Color = COLOR_BLACK;

impl Color {
    fn new(r: f64, g: f64, b: f64) -> Color {
        Color { r, g, b }
    }

    fn to_drawing_color(&self) -> RgbColor {
        RgbColor {
            r: (self.r.clamp(0.0, 1.0) * 255.0) as u8,
            g: (self.g.clamp(0.0, 1.0) * 255.0) as u8,
            b: (self.b.clamp(0.0, 1.0) * 255.0) as u8,
            a: 255,
        }
    }
}

impl ops::Mul<Color> for Color {
    type Output = Self;
    fn mul(self, c: Color) -> Self {
        Self::new(self.r * c.r, self.g * c.g, self.b * c.b)
    }
}

impl ops::Mul<f64> for Color {
    type Output = Self;
    fn mul(self, k: f64) -> Self {
        Self::new(k * self.r, k * self.g, k * self.b)
    }
}

impl ops::Add<Color> for Color {
    type Output = Self;
    fn add(self, c: Color) -> Self {
        Self::new(self.r + c.r, self.g + c.g, self.b + c.b)
    }
}

impl ops::AddAssign<Color> for Color {
    fn add_assign(&mut self, other: Self) {
        *self = *self + other;
    }
}

#[derive(Debug, Copy, Clone)]
struct Camera {
    forward: Vector,
    right: Vector,
    up: Vector,
    pos: Vector,
}

impl Camera {
    fn new(pos: Vector, look_at: Vector) -> Camera {
        let down = Vector::new(0.0, -1.0, 0.0);
        let forward = (look_at - pos).norm();
        let right = (forward * down).norm() * 1.5;

        Camera {
            pos,
            forward,
            right,
            up: (forward * right).norm() * 1.5,
        }
    }
}

#[derive(Debug, Copy, Clone)]
struct Ray {
    start: Vector,
    dir: Vector,
}

#[derive(Debug, Copy, Clone)]
struct Intersection {
    thing: Thing,
    ray: Ray,
    dist: f64,
}

impl Intersection {
    fn new(thing: Thing, ray: Ray, dist: f64) -> Intersection {
        Intersection { thing, ray, dist }
    }
}

#[derive(Debug, Copy, Clone)]
enum Surface {
    CheckerboardSurface,
    ShinySurface,
}

struct SurfaceProperties {
    diffuse: Color,
    specular: Color,
    reflect: f64,
    roughness: f64,
}

impl Surface {
    fn get_properties(&self, pos: Vector) -> SurfaceProperties {
        match self {
            Surface::CheckerboardSurface => {
                let (diffuse, reflect) = if (pos.z.floor() + pos.x.floor()) as i32 % 2 != 0 {
                    (COLOR_WHITE, 0.1)
                } else {
                    (COLOR_BLACK, 0.7)
                };

                SurfaceProperties {
                    diffuse,
                    specular: COLOR_WHITE,
                    reflect,
                    roughness: 150.0,
                }
            }
            Surface::ShinySurface => SurfaceProperties {
                diffuse: COLOR_WHITE,
                specular: COLOR_GREY,
                reflect: 0.7,
                roughness: 250.0,
            },
        }
    }
}

#[derive(Debug, Copy, Clone)]
struct SphereInfo {
    surface: Surface,
    radius2: f64,
    center: Vector,
}

#[derive(Debug, Copy, Clone)]
struct PlaneInfo {
    surface: Surface,
    offset: f64,
    normal: Vector,
}

#[derive(Debug, Copy, Clone)]
enum Thing {
    Plane(PlaneInfo),
    Sphere(SphereInfo),
}

struct Light {
    pos: Vector,
    color: Color,
}

impl Thing {
    fn new_sphere(center: Vector, radius: f64, surface: Surface) -> Thing {
        Thing::Sphere(SphereInfo {
            surface,
            radius2: radius * radius,
            center,
        })
    }

    fn new_plane(normal: Vector, offset: f64, surface: Surface) -> Thing {
        Thing::Plane(PlaneInfo {
            surface,
            offset,
            normal,
        })
    }

    fn normal(&self, pos: Vector) -> Vector {
        match self {
            Thing::Sphere(ref sphere) => (pos - sphere.center).norm(),
            Thing::Plane(ref plane) => plane.normal,
        }
    }

    fn surface(&self) -> Surface {
        match self {
            Thing::Sphere(ref sphere) => sphere.surface,
            Thing::Plane(ref plane) => plane.surface,
        }
    }

    fn intersect(&self, ray: &Ray) -> Option<Intersection> {
        match self {
            Thing::Sphere(ref sphere) => {
                let eo = sphere.center - ray.start;
                let v = eo.dot(ray.dir);

                if v >= 0.0 {
                    let disc = sphere.radius2 - ((eo.dot(eo)) - (v * v));
                    if disc >= 0.0 {
                        let dist = v - disc.sqrt();
                        if dist != 0.0 {
                            return Some(Intersection::new(*self, *ray, dist));
                        }
                    }
                }
                None
            }

            Thing::Plane(ref plane) => {
                let denom = plane.normal.dot(ray.dir);
                if denom > 0.0 {
                    return None;
                }
                let dist = (plane.normal.dot(ray.start) + plane.offset) / (-denom);
                Some(Intersection::new(*self, *ray, dist))
            }
        }
    }
}

struct Scene {
    things: Vec<Thing>,
    lights: Vec<Light>,
    camera: Camera,
}

impl Scene {
    fn new() -> Scene {
        Scene {
            things: vec![
                Thing::new_plane(
                    Vector::new(0.0, 1.0, 0.0),
                    0.0,
                    Surface::CheckerboardSurface,
                ),
                Thing::new_sphere(Vector::new(0.0, 1.0, -0.25), 1.0, Surface::ShinySurface),
                Thing::new_sphere(Vector::new(-1.0, 0.5, 1.5), 0.5, Surface::ShinySurface),
            ],
            lights: vec![
                Light {
                    pos: Vector::new(-2.0, 2.5, 0.0),
                    color: Color::new(0.49, 0.07, 0.07),
                },
                Light {
                    pos: Vector::new(1.5, 2.5, 1.5),
                    color: Color::new(0.07, 0.07, 0.49),
                },
                Light {
                    pos: Vector::new(1.5, 2.5, -1.5),
                    color: Color::new(0.07, 0.49, 0.071),
                },
                Light {
                    pos: Vector::new(0.0, 3.5, 0.0),
                    color: Color::new(0.21, 0.21, 0.35),
                },
            ],
            camera: Camera::new(Vector::new(3.0, 2.0, 4.0), Vector::new(-1.0, 0.5, 0.0)),
        }
    }
}

struct RayTracerEngine {
    max_depth: i32,
    scene: Scene,
}

impl RayTracerEngine {
    fn intersections(&self, ray: &Ray) -> Option<Intersection> {
        let mut closest = FAR_AWAY;
        let mut closest_intersection: Option<Intersection> = None;

        for thing in &self.scene.things {
            let inter = thing.intersect(ray);

            if let Some(result) = inter {
                if result.dist < closest {
                    closest_intersection = inter;
                    closest = result.dist;
                }
            }
        }
        closest_intersection
    }

    fn test_ray(&self, ray: &Ray) -> Option<f64> {
        self.intersections(ray).map(|r| r.dist)
    }

    fn trace_ray(&self, ray: &Ray, depth: i32) -> Color {
        self.intersections(ray)
            .map_or(COLOR_BACKGROUND, |r| self.shade(r, depth))
    }

    fn shade(&self, isect: Intersection, depth: i32) -> Color {
        let d: Vector = isect.ray.dir;
        let pos: Vector = (d * isect.dist) + isect.ray.start;
        let normal: Vector = isect.thing.normal(pos);
        let reflect_dir: Vector = d - (normal * normal.dot(d) * 2.0);

        let surface = isect.thing.surface().get_properties(pos);

        let natural_color =
            COLOR_BACKGROUND + self.get_natural_color(&surface, pos, normal, reflect_dir);
        let reflected_color = if depth >= self.max_depth {
            COLOR_GREY
        } else {
            self.get_reflection_color(&surface, pos, reflect_dir, depth)
        };

        natural_color + reflected_color
    }

    fn get_reflection_color(
        &self,
        surface: &SurfaceProperties,
        pos: Vector,
        rd: Vector,
        depth: i32,
    ) -> Color {
        let ray = Ray {
            start: pos,
            dir: rd,
        };
        self.trace_ray(&ray, depth + 1) * surface.reflect
    }

    fn get_natural_color(
        &self,
        surface: &SurfaceProperties,
        pos: Vector,
        norm: Vector,
        rd: Vector,
    ) -> Color {
        let mut result = COLOR_BLACK;
        let rd_norm = rd.norm();

        for light in &self.scene.lights {
            let ldis = light.pos - pos;
            let livec = ldis.norm();
            let ray = Ray {
                start: pos,
                dir: livec,
            };

            let is_in_shadow = if let Some(value) = self.test_ray(&ray) {
                value <= ldis.mag()
            } else {
                false
            };

            if !is_in_shadow {
                let illum = livec.dot(norm);
                let specular = livec.dot(rd_norm);

                let lcolor = if illum > 0.0 {
                    light.color * illum
                } else {
                    COLOR_DEFAULT_COLOR
                };

                let scolor = if specular > 0.0 {
                    light.color * specular.powf(surface.roughness)
                } else {
                    COLOR_DEFAULT_COLOR
                };

                result += lcolor * surface.diffuse;
                result += scolor * surface.specular;
            }
        }
        result
    }

    pub fn get_point(
        &self,
        x: u32,
        y: u32,
        camera: Camera,
        screen_width: u32,
        screen_height: u32,
    ) -> Vector {
        let rx = (x as f64 - (screen_width as f64 / 2.0)) / 2.0 / screen_height as f64;
        let ry = -(y as f64 - (screen_height as f64 / 2.0)) / 2.0 / screen_height as f64;
        ((camera.right * rx) + (camera.up * ry) + camera.forward).norm()
    }

    pub fn render(&self, image: &mut Image, w: u32, h: u32) {
        let mut ray = Ray {
            start: self.scene.camera.pos,
            dir: Vector::new(0.0, 0.0, 0.0),
        };

        for y in 0..h {
            for x in 0..w {
                ray.dir = self.get_point(x, y, self.scene.camera, w, h);
                let color = self.trace_ray(&ray, 0).to_drawing_color();
                image.set_pixel(x, y, color);
            }
        }
    }

    pub fn parallel_render(&self, image: &mut Image, w: u32, h: u32) {
        let data: Vec<(u32, u32, RgbColor)> = (0..(h * w))
            .into_par_iter()
            .map(|v| (v / w, v % w))
            .map(|(y, x)| {
                let ray = Ray {
                    start: self.scene.camera.pos,
                    dir: self.get_point(x, y, self.scene.camera, w, h),
                };
                let color = self.trace_ray(&ray, 0).to_drawing_color();

                (y, x, color)
            })
            .collect();

        for (y, x, p) in data {
            image.set_pixel(x, y, p);
        }
    }
}

struct BenchmarkOptions {
    width: u32,
    height: u32,
    output: String,
    is_parallel: bool,
}

fn parse_benchmark_options() -> BenchmarkOptions {
    let mut options = BenchmarkOptions {
        width: 500,
        height: 500,
        output: "RayTracer.bmp".to_string(),
        is_parallel: false,
    };

    let args: Vec<String> = env::args().skip(1).collect();
    let mut i = 0;

    while i < args.len() {
        let name = &args[i];
        let value = args.get(i + 1);

        if name == "parallel" {
            options.is_parallel = true;
        } else if name == "--width" {
            if let Some(value) = value {
                if let Ok(width) = value.parse() {
                    options.width = width;
                }
                i += 1;
            }
        } else if name == "--height" {
            if let Some(value) = value {
                if let Ok(height) = value.parse() {
                    options.height = height;
                }
                i += 1;
            }
        } else if name == "--output" {
            if let Some(value) = value {
                options.output = value.clone();
                i += 1;
            }
        }

        i += 1;
    }

    options
}

fn main() {
    let options = parse_benchmark_options();
    let width = options.width;
    let height = options.height;

    let mut image = Image::new(width, height);

    let engine = RayTracerEngine {
        max_depth: 5,
        scene: Scene::new(),
    };

    let now = Instant::now();

    if options.is_parallel {
        engine.parallel_render(&mut image, width, height);
    } else {
        engine.render(&mut image, width, height);
    }

    let t = now.elapsed().as_millis();

    println!(
        "render time_ms={} width={} height={} output=\"{}\"",
        t, width, height, options.output
    );

    image.save(options.output).expect("could not save BMP");
}
