<?php

namespace RayTracer;

include "Bitmap.php";

class RGBColor
{
    public int $r = 0;
    public int $g = 0;
    public int $b = 0;
}

class RayTracer
{
    public static function run(array $args)
    {
        $options = BenchmarkOptions::parse($args);
        $w = $options->width;
        $h = $options->height;

        $image = new Image($w, $h);

        $t1 = microtime(true);
        $scene = new Scene();
        $rayTracer = new RayTracerEngine();
        $rayTracer->render($scene, $image, $w, $h);
        $t2 = microtime(true);

        $image->save($options->output);
        $t = ($t2 - $t1) * 1000;

        echo sprintf("render time_ms=%.4f width=%d height=%d output=\"%s\"\n", $t, $w, $h, $options->output);
    }
}

class BenchmarkOptions
{
    public int $width = 500;
    public int $height = 500;
    public string $output = "php-raytracer.bmp";

    public static function parse(array $args): BenchmarkOptions
    {
        $options = new BenchmarkOptions();

        for ($i = 1; $i < count($args); $i++) {
            $name = $args[$i];
            $value = $args[$i + 1] ?? "";

            if ($name === "--width" && $value !== "") {
                $options->width = intval($value);
                $i++;
            } elseif ($name === "--height" && $value !== "") {
                $options->height = intval($value);
                $i++;
            } elseif ($name === "--output" && $value !== "") {
                $options->output = $value;
                $i++;
            }
        }

        return $options;
    }
}

class Vector
{
    public float $x;
    public float $y;
    public float $z;

    public function __construct(float $x, float $y, float $z)
    {
        $this->x = $x;
        $this->y = $y;
        $this->z = $z;
    }

    public function times(float $k): Vector
    {
        return new Vector($k * $this->x, $k * $this->y, $k * $this->z);
    }

    public function minus(Vector $v): Vector
    {
        return new Vector($this->x - $v->x, $this->y - $v->y, $this->z - $v->z);
    }

    public function plus(Vector $v): Vector
    {
        return new Vector($this->x + $v->x, $this->y + $v->y, $this->z + $v->z);
    }

    public function dot(Vector $v): float
    {
        return $this->x * $v->x + $this->y * $v->y + $this->z * $v->z;
    }

    public function mag(): float
    {
        return sqrt($this->x ** 2 + $this->y ** 2 + $this->z ** 2);
    }

    public function norm(): Vector
    {
        $mag = $this->mag();
        $div = ($mag == 0) ? INF : 1.0 / $mag;
        return $this->times($div);
    }

    public function cross(Vector $v): Vector
    {
        return new Vector(
            $this->y * $v->z - $this->z * $v->y,
            $this->z * $v->x - $this->x * $v->z,
            $this->x * $v->y - $this->y * $v->x
        );
    }
}

class Color
{
    public float $r;
    public float $g;
    public float $b;

    public static Color $white;
    public static Color $grey;
    public static Color $black;
    public static Color $background;
    public static Color $defaultColor;

    public function __construct(float $r, float $g, float $b)
    {
        $this->r = $r;
        $this->g = $g;
        $this->b = $b;
    }

    public function scale(float $k): Color
    {
        return new Color($k * $this->r, $k * $this->g, $k * $this->b);
    }

    public function plus(Color $c): Color
    {
        return new Color($this->r + $c->r, $this->g + $c->g, $this->b + $c->b);
    }

    public function times(Color $c): Color
    {
        return new Color($this->r * $c->r, $this->g * $c->g, $this->b * $c->b);
    }

    public function addColor(Color $c)
    {
        $this->r += $c->r;
        $this->g += $c->g;
        $this->b += $c->b;
    }

    public function toDrawingColor(): RGBColor
    {
        $color = new RGBColor;
        $color->r = self::legalize($this->r);
        $color->g = self::legalize($this->g);
        $color->b = self::legalize($this->b);
        return $color;
    }

    public static function legalize(float $c): int
    {
        if ($c < 0.0) {
            $c = 0;
        } elseif ($c > 1.0) {
            $c = 1;
        }
        return (int) ($c * 255);
    }
}

Color::$white = new Color(1.0, 1.0, 1.0);
Color::$grey = new Color(0.5, 0.5, 0.5);
Color::$black = new Color(0.0, 0.0, 0.0);
Color::$background = Color::$black;
Color::$defaultColor = Color::$black;

class Camera
{
    public Vector $forward;
    public Vector $right;
    public Vector $up;
    public Vector $pos;

    public function __construct(Vector $pos, Vector $lookAt)
    {
        $this->pos = $pos;
        $down = new Vector(0.0, -1.0, 0.0);
        $this->forward = $lookAt->minus($this->pos)->norm();
        $this->right = $this->forward->cross($down)->norm()->times(1.5);
        $this->up = $this->forward->cross($this->right)->norm()->times(1.5);
    }

    public function getPoint(int $x, int $y, int $screenWidth, int $screenHeight)
    {
        $recenterX = ($x - ($screenWidth / 2.0)) / 2.0 / $screenHeight;
        $recenterY = - ($y - ($screenHeight / 2.0)) / 2.0 / $screenHeight;

        $a = $this->right->times($recenterX);
        $b = $this->up->times($recenterY);
        $c = $a->plus($b);

        return $this->forward->plus($c)->norm();
    }
}

class Ray
{
    public ?Vector $start;
    public ?Vector $dir;

    public function __construct(?Vector $start = null, ?Vector $dir = null)
    {
        $this->start = $start;
        $this->dir = $dir;
    }
}

interface Surface
{
    public function getSurfaceProperties(Vector $pos): SurfaceProperties;
}

abstract class Thing
{
    public Surface $surface;
    abstract public function intersectionDistance(Ray $ray): ?float;
    abstract public function normal(Vector $pos): Vector;
}

class Light
{
    public Vector $pos;
    public Color $color;
    public function __construct(Vector $pos, Color $color)
    {
        $this->pos = $pos;
        $this->color = $color;
    }
}

class Sphere extends Thing
{
    public float $radius2;
    public Vector $center;

    public function __construct(Vector $center, $radius, Surface $surface)
    {
        $this->surface = $surface;
        $this->radius2 = $radius * $radius;
        $this->center = $center;
    }

    public function normal(Vector $pos): Vector
    {
        return $pos->minus($this->center)->norm();
    }

    public function intersectionDistance(Ray $ray): ?float
    {
        $eo = $this->center->minus($ray->start);
        $v = $eo->dot($ray->dir);
        $dist = 0;
        if ($v >= 0) {
            $disc = $this->radius2 - ($eo->dot($eo) - $v * $v);
            $dist = ($disc >= 0) ? $v - sqrt($disc) : $dist;
        }
        return ($dist == 0) ? null : $dist;
    }
}

class Plane extends Thing
{
    private Vector $norm;
    private float $offset;

    public function __construct(Vector $norm, $offset, $surface)
    {
        $this->surface = $surface;
        $this->norm = $norm;
        $this->offset = $offset;
    }

    public function normal(Vector $pos): Vector
    {
        return $this->norm;
    }

    public function intersectionDistance(Ray $ray): ?float
    {
        $denom = $this->norm->dot($ray->dir);
        if ($denom > 0) {
            return null;
        }
        $dist = ($this->norm->dot($ray->start) + $this->offset) / (-$denom);
        return $dist;
    }
}

class SurfaceProperties
{
    public Color $diffuse;
    public Color $specular;
    public float $reflect;
    public float $roughness;

    public function __construct(Color $diffuse, Color $specular, float $reflect, float $roughness)
    {
        $this->diffuse = $diffuse;
        $this->specular = $specular;
        $this->reflect = $reflect;
        $this->roughness = $roughness;
    }
}

class ShinySurface implements Surface
{
    private SurfaceProperties $surfaceProperies;

    public function __construct()
    {
        $this->surfaceProperies = new SurfaceProperties(Color::$white, Color::$grey, 0.7, 250);
    }

    public function getSurfaceProperties(Vector $pos): SurfaceProperties
    {
        return $this->surfaceProperies;
    }
}

class CheckerboardSurface implements Surface
{
    private SurfaceProperties $surfaceProperies1;
    private SurfaceProperties $surfaceProperies2;

    public function __construct()
    {
        $this->surfaceProperies1 = new SurfaceProperties(Color::$white, Color::$white, 0.1, 150);
        $this->surfaceProperies2 = new SurfaceProperties(Color::$black, Color::$white, 0.7, 150);
    }

    public function getSurfaceProperties(Vector $pos): SurfaceProperties
    {
        $condition = ((floor($pos->z) + floor($pos->x)) % 2 != 0);
        return ($condition) ? $this->surfaceProperies1 : $this->surfaceProperies2;
    }
}

class Scene
{
    public array $things;
    public array $lights;
    public Camera $camera;

    public function __construct()
    {
        $shiny = new ShinySurface();
        $checkerboard = new CheckerboardSurface();

        $this->things = [
            new Plane(new Vector(0.0, 1.0, 0.0), 0.0, $checkerboard),
            new Sphere(new Vector(0.0, 1.0, -0.25), 1.0, $shiny),
            new Sphere(new Vector(-1.0, 0.5, 1.5), 0.5, $shiny),
        ];

        $this->lights = [
            new Light(new Vector(-2.0, 2.5, 0.0), new Color(0.49, 0.07, 0.07)),
            new Light(new Vector(1.5, 2.5, 1.5), new Color(0.07, 0.07, 0.49)),
            new Light(new Vector(1.5, 2.5, -1.5), new Color(0.07, 0.49, 0.071)),
            new Light(new Vector(0.0, 3.5, 0.0), new Color(0.21, 0.21, 0.35)),
        ];

        $this->camera = new Camera(new Vector(3.0, 2.0, 4.0), new Vector(-1.0, 0.5, 0.0));
    }
}

class RayTracerEngine
{
    private int $maxDepth = 5;
    private Scene $scene;

    private function traceRay(Ray $ray, int $depth): Color
    {
        $closest = INF;
        $hit = null;
        foreach ($this->scene->things as $thing) {
            $distance = $thing->intersectionDistance($ray);
            if ($distance !== null && $distance < $closest) {
                $hit = $thing;
                $closest = $distance;
            }
        }
        return $hit === null ? Color::$background : $this->shade($hit, $ray, $closest, $depth);
    }

    private function isShadowed(Ray $ray, float $lightDistance): bool
    {
        foreach ($this->scene->things as $thing) {
            $distance = $thing->intersectionDistance($ray);
            if ($distance !== null && $distance < INF && $distance <= $lightDistance) {
                return true;
            }
        }
        return false;
    }

    private function shade(Thing $thing, Ray $ray, float $distance, int $depth): Color
    {
        $d = $ray->dir;
        $pos = $d->times($distance)->plus($ray->start);
        $normal = $thing->normal($pos);

        $reflectDir = $d->minus($normal->times($normal->dot($d))->times(2.0));

        $naturalColor = Color::$background->plus($this->getNaturalColor($thing, $pos, $normal, $reflectDir));

        $reflectedColor = ($depth >= $this->maxDepth)
            ? Color::$grey
            : $this->getReflectionColor($thing, $pos, $reflectDir, $depth);

        return $naturalColor->plus($reflectedColor);
    }

    private function getReflectionColor(Thing $thing, Vector $pos, Vector $reflectDir, int $depth): Color
    {
        $k = $thing->surface->getSurfaceProperties($pos)->reflect;
        $ray = new Ray($pos, $reflectDir);
        return $this->traceRay($ray, $depth + 1)->scale($k);
    }

    private function getNaturalColor(Thing $thing, Vector $pos, Vector $norm, Vector $reflectDir): Color
    {
        $natColor = new Color(0, 0, 0);
        $natColor->addColor(Color::$background);
        $surface = $thing->surface->getSurfaceProperties($pos);

        $reflectionUnit = $reflectDir->norm();
        $diffuse = $surface->diffuse;
        $hasDiffuse = $diffuse->r != 0.0 || $diffuse->g != 0.0 || $diffuse->b != 0.0;

        foreach ($this->scene->lights as $light) {
            $offset = $light->pos->minus($pos);
            $lightDistance = $offset->mag();
            $direction = $offset->times($lightDistance == 0.0 ? INF : 1.0 / $lightDistance);
            $illumination = $direction->dot($norm);
            $specular = $direction->dot($reflectionUnit);
            $lit = $hasDiffuse && $illumination > 0.0;
            $shiny = $specular > 0.0;
            if ((!$lit && !$shiny) || $this->isShadowed(new Ray($pos, $direction), $lightDistance)) {
                continue;
            }

            if ($lit) {
                $natColor->addColor($diffuse->times($light->color->scale($illumination)));
            }
            if ($shiny) {
                $highlight = $light->color->scale(pow($specular, $surface->roughness));
                $natColor->addColor($surface->specular->times($highlight));
            }
        }
        return $natColor;
    }

    public function render(Scene $scene, Image $image, int $w, int $h)
    {
        $this->scene = $scene;
        $camera = $scene->camera;
        $camPos = $camera->pos;

        for ($y = 0; $y < $h; ++$y) {
            for ($x = 0; $x < $w; ++$x) {
                $ray = new Ray($camPos, $camera->getPoint($x, $y, $w, $h));
                $color = $this->traceRay($ray, 0)->toDrawingColor();
                $image->setColor($x, $y, $color);
            }
        }
    }
}

RayTracer::run($argv);
