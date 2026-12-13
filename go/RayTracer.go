package main

import (
	"encoding/binary"
	"fmt"
	"math"
	"os"
	"strconv"
	"time"
)

type Vector struct {
	x float64
	y float64
	z float64
}

type Color struct {
	r float64
	g float64
	b float64
}

type Ray struct {
	start Vector
	dir   Vector
}

type Colors struct {
	white      Color
	grey       Color
	black      Color
	background Color
}

func (v Vector) mul(k float64) Vector {
	return Vector{k * v.x, k * v.y, k * v.z}
}

func (v Vector) add(v2 Vector) Vector {
	return Vector{v.x + v2.x, v.y + v2.y, v.z + v2.z}
}

func (v Vector) sub(v2 Vector) Vector {
	return Vector{v.x - v2.x, v.y - v2.y, v.z - v2.z}
}

func (v Vector) dot(v2 Vector) float64 {
	return v.x*v2.x + v.y*v2.y + v.z*v2.z
}

func (v Vector) mag() float64 {
	return math.Sqrt(v.x*v.x + v.y*v.y + v.z*v.z)
}

func (v Vector) norm() Vector {
	var magnitude = v.mag()
	var div float64

	if magnitude == 0 {
		div = math.Inf(1)
	} else {
		div = 1.0 / magnitude
	}
	return v.mul(div)
}

func (v Vector) cross(v2 Vector) Vector {
	return Vector{v.y*v2.z - v.z*v2.y,
		v.z*v2.x - v.x*v2.z,
		v.x*v2.y - v.y*v2.x}
}

func (c Color) scale(k float64) Color {
	return Color{k * c.r, k * c.g, k * c.b}
}

func (c Color) add(color Color) Color {
	return Color{c.r + color.r, c.g + color.g, c.b + color.b}
}

func (c Color) times(color Color) Color {
	return Color{c.r * color.r, c.g * color.g, c.b * color.b}
}

func legalize(c float64) uint8 {
	if c < 0.0 {
		return 0
	}
	if c > 1.0 {
		return 255
	}
	return byte(c * 255)
}

var gColors Colors

func init() {
	gColors.white = Color{1.0, 1.0, 1.0}
	gColors.grey = Color{0.5, 0.5, 0.5}
	gColors.black = Color{0.0, 0.0, 0.0}
	gColors.background = gColors.black
}

func main() {
	options := parseBenchmarkOptions()
	start := time.Now()

	width := options.width
	height := options.height
	bitmap, err := newBitmap(width, height)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	var scene = CreateDefaultScene()
	var rayTracer = RayTracerEngine{maxDepth: 5, scene: scene}

	rayTracer.render(bitmap[bitmapHeaderSize:], width, height)

	elapsed := time.Since(start)

	if err := os.WriteFile(options.output, bitmap, 0666); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}

	fmt.Printf("render time_ms=%.4f width=%d height=%d output=\"%s\"\n", float64(elapsed.Nanoseconds())/1000000.0, width, height, options.output)
}

const bitmapHeaderSize = 54

func newBitmap(width, height int) ([]byte, error) {
	// The BMP file length is unsigned 32-bit; the dimensions are signed 32-bit.
	maxSize := int64(math.MaxUint32)
	if maxInt := int64(^uint(0) >> 1); maxInt < maxSize {
		maxSize = maxInt
	}
	if width <= 0 || height <= 0 || width > math.MaxInt32 || height > math.MaxInt32 ||
		int64(width) > (maxSize-bitmapHeaderSize)/4/int64(height) {
		return nil, fmt.Errorf("invalid BMP dimensions %dx%d", width, height)
	}

	pixelSize := width * height * 4
	bitmap := make([]byte, bitmapHeaderSize+pixelSize)
	copy(bitmap, "BM")
	binary.LittleEndian.PutUint32(bitmap[2:], uint32(len(bitmap)))
	binary.LittleEndian.PutUint32(bitmap[10:], bitmapHeaderSize)
	binary.LittleEndian.PutUint32(bitmap[14:], 40)
	binary.LittleEndian.PutUint32(bitmap[18:], uint32(width))
	binary.LittleEndian.PutUint32(bitmap[22:], uint32(-int32(height))) // Top-down rows.
	binary.LittleEndian.PutUint16(bitmap[26:], 1)
	binary.LittleEndian.PutUint16(bitmap[28:], 32)
	binary.LittleEndian.PutUint32(bitmap[34:], uint32(pixelSize))
	return bitmap, nil
}

type BenchmarkOptions struct {
	width  int
	height int
	output string
}

func parseBenchmarkOptions() BenchmarkOptions {
	options := BenchmarkOptions{width: 500, height: 500, output: "go-raytracer.bmp"}
	args := os.Args[1:]

	for i := 0; i < len(args); i++ {
		name := args[i]
		value := ""
		if i+1 < len(args) {
			value = args[i+1]
		}

		if name == "--width" && value != "" {
			if width, err := strconv.Atoi(value); err == nil {
				options.width = width
			}
			i++
		} else if name == "--height" && value != "" {
			if height, err := strconv.Atoi(value); err == nil {
				options.height = height
			}
			i++
		} else if name == "--output" && value != "" {
			options.output = value
			i++
		}
	}

	return options
}

type Camera struct {
	forward Vector
	right   Vector
	up      Vector
	pos     Vector
}

func CreateCamera(pos Vector, lookAt Vector) Camera {
	var result = Camera{}
	result.pos = pos

	var down = Vector{0.0, -1.0, 0.0}
	var forward = lookAt.sub(pos)

	result.forward = forward.norm()

	var fwXdown = result.forward.cross(down)
	fwXdown = fwXdown.norm()
	result.right = fwXdown.mul(1.5)

	var fwXright = result.forward.cross(result.right)
	fwXright = fwXright.norm()
	result.up = fwXright.mul(1.5)

	return result
}

type Surface interface {
	diffuse(pos *Vector) Color
	specular(pos *Vector) Color
	reflect(pos *Vector) float64
	roughness() float64
}

type Thing interface {
	intersectionDistance(ray Ray) float64
	normal(pos *Vector) Vector
	surface() Surface
}

type Light struct {
	pos   Vector
	color Color
}

func CreateLight(pos Vector, color Color) Light {
	var result Light
	result.pos = pos
	result.color = color
	return result
}

type Scene interface {
	Things() []Thing
	Lights() []Light
	Camera() Camera
}

/*Thing*/
type Sphere struct {
	radius2  float64
	center   Vector
	mSurface Surface
}

func CreateSphere(center Vector, radius float64, surface Surface) *Sphere {
	return &Sphere{
		radius * radius,
		center,
		surface,
	}
}

func (sphere *Sphere) normal(pos *Vector) Vector {
	var diff = pos.sub(sphere.center)

	return diff.norm()
}

func (sphere *Sphere) intersectionDistance(ray Ray) float64 {
	var eo = sphere.center.sub(ray.start)
	var v = eo.dot(ray.dir)
	var dist float64

	if v >= 0 {
		var disc = sphere.radius2 - (eo.dot(eo) - v*v)
		if disc >= 0 {
			dist = v - math.Sqrt(disc)
		}
	}

	if dist == 0 {
		return math.Inf(1)
	}
	return dist
}

func (sphere *Sphere) surface() Surface {
	return sphere.mSurface
}

type Plane struct {
	norm     Vector
	offset   float64
	mSurface Surface
}

func (plane *Plane) normal(pos *Vector) Vector {
	return plane.norm
}

func (plane *Plane) intersectionDistance(ray Ray) float64 {
	var denom = plane.norm.dot(ray.dir)
	if denom > 0 {
		return math.Inf(1)
	}
	return (plane.norm.dot(ray.start) + plane.offset) / (-denom)
}

func CreatePlane(norm Vector, offset float64, surface Surface) *Plane {
	return &Plane{
		norm,
		offset,
		surface,
	}
}

func (plane *Plane) surface() Surface {
	return plane.mSurface
}

/* ShinySurface */
type ShinySurface struct {
}

func (surface *ShinySurface) diffuse(pos *Vector) Color {
	return gColors.white
}

func (surface *ShinySurface) specular(pos *Vector) Color {
	return gColors.grey
}

func (surface *ShinySurface) reflect(pos *Vector) float64 {
	return 0.7
}

func (surface *ShinySurface) roughness() float64 {
	return 250.0
}

/* CheckerboardSurface */
type CheckerboardSurface struct {
}

func (surface *CheckerboardSurface) diffuse(pos *Vector) Color {
	var val = (math.Floor(pos.z) + math.Floor(pos.x))
	if math.Mod(val, 2.0) != 0 {
		return gColors.white
	}
	return gColors.black
}

func (surface *CheckerboardSurface) specular(pos *Vector) Color {
	return gColors.white
}

func (surface *CheckerboardSurface) reflect(pos *Vector) float64 {
	var val = (math.Floor(pos.z) + math.Floor(pos.x))
	if math.Mod(val, 2.0) != 0 {
		return 0.1
	}
	return 0.7
}

func (surface *CheckerboardSurface) roughness() float64 {
	return 150.0
}

type DefaultScene struct {
	things []Thing
	lights []Light
	camera Camera
}

func CreateDefaultScene() *DefaultScene {
	var result = &DefaultScene{}
	var shiny = &ShinySurface{}
	var checkerboard = &CheckerboardSurface{}

	var plane1 = CreatePlane(Vector{0.0, 1.0, 0.0}, 0.0, checkerboard)
	var sphere1 = CreateSphere(Vector{0.0, 1.0, -0.25}, 1.0, shiny)
	var sphere2 = CreateSphere(Vector{-1.0, 0.5, 1.5}, 0.5, shiny)

	result.things = []Thing{plane1, sphere1, sphere2}

	result.lights = []Light{
		CreateLight(Vector{-2.0, 2.5, 0.0}, Color{0.49, 0.07, 0.07}),
		CreateLight(Vector{1.5, 2.5, 1.5}, Color{0.07, 0.07, 0.49}),
		CreateLight(Vector{1.5, 2.5, -1.5}, Color{0.07, 0.49, 0.071}),
		CreateLight(Vector{0.0, 3.5, 0.0}, Color{0.21, 0.21, 0.35}),
	}

	result.camera = CreateCamera(Vector{3.0, 2.0, 4.0}, Vector{-1.0, 0.5, 0.0})
	return result
}

func (scene *DefaultScene) Things() []Thing {
	return scene.things
}

func (scene *DefaultScene) Lights() []Light {
	return scene.lights
}

func (scene *DefaultScene) Camera() Camera {
	return scene.camera
}

type RayTracerEngine struct {
	maxDepth int
	scene    *DefaultScene
}

func (rayTracer *RayTracerEngine) traceRay(ray Ray, depth int) Color {
	closest := math.Inf(1)
	var hit Thing
	for _, thing := range rayTracer.scene.Things() {
		distance := thing.intersectionDistance(ray)
		if distance < closest {
			closest = distance
			hit = thing
		}
	}
	if hit == nil {
		return gColors.background
	}
	return rayTracer.shade(hit, ray, closest, depth)
}

func (rayTracer *RayTracerEngine) isShadowed(ray Ray, lightDistance float64) bool {
	for _, thing := range rayTracer.scene.Things() {
		distance := thing.intersectionDistance(ray)
		if distance <= lightDistance && distance < math.Inf(1) {
			return true
		}
	}
	return false
}

func (rayTracer *RayTracerEngine) shade(thing Thing, ray Ray, distance float64, depth int) Color {
	d := ray.dir
	pos := d.mul(distance).add(ray.start)
	normal := thing.normal(&pos)

	var normalDotD = normal.dot(d)
	var vec = normal.mul(normalDotD)
	vec = vec.mul(2.0)

	var reflectDir = d.sub(vec)

	var naturalColor = rayTracer.getNaturalColor(thing, &pos, &normal, &reflectDir)
	naturalColor = naturalColor.add(gColors.background)

	getReflectionColor := func() Color {
		var ray = Ray{pos, reflectDir}
		var reflect = thing.surface().reflect(&pos)
		var color = rayTracer.traceRay(ray, depth+1)
		color = color.scale(reflect)
		return color
	}

	var reflectedColor Color
	if depth >= rayTracer.maxDepth {
		reflectedColor = gColors.grey
	} else {
		reflectedColor = getReflectionColor()
	}
	var resultColor = naturalColor.add(reflectedColor)
	return resultColor
}

func (rayTracer *RayTracerEngine) getNaturalColor(thing Thing, pos *Vector, norm *Vector, rd *Vector) Color {
	var resultColor = gColors.black
	var surface = thing.surface()
	var rayDirNormal = rd.norm()

	var colDiffuse = surface.diffuse(pos)
	var colSpecular = surface.specular(pos)

	hasDiffuse := colDiffuse.r != 0 || colDiffuse.g != 0 || colDiffuse.b != 0
	for _, light := range rayTracer.scene.Lights() {
		offset := light.pos.sub(*pos)
		lightDistance := offset.mag()
		inverseLength := math.Inf(1)
		if lightDistance != 0 {
			inverseLength = 1 / lightDistance
		}
		direction := offset.mul(inverseLength)
		illumination := direction.dot(*norm)
		specular := direction.dot(rayDirNormal)
		lit := hasDiffuse && illumination > 0
		shiny := specular > 0
		if (!lit && !shiny) || rayTracer.isShadowed(Ray{*pos, direction}, lightDistance) {
			continue
		}

		if lit {
			resultColor = resultColor.add(light.color.scale(illumination).times(colDiffuse))
		}
		if shiny {
			highlight := light.color.scale(math.Pow(specular, surface.roughness()))
			resultColor = resultColor.add(highlight.times(colSpecular))
		}
	}

	return resultColor
}

func (rayTracer *RayTracerEngine) getPoint(x int, y int, camera Camera, screenWidth int, screenHeight int) Vector {
	var recenterX = (float64(x) - (float64(screenWidth) / 2.0)) / 2.0 / float64(screenHeight)
	var recenterY = -(float64(y) - (float64(screenHeight) / 2.0)) / 2.0 / float64(screenHeight)

	var vx = camera.right.mul(recenterX)
	var vy = camera.up.mul(recenterY)
	var v = vx.add(vy)

	var z = camera.forward.add(v)

	z = z.norm()
	return z
}

func (rayTracer *RayTracerEngine) render(pixels []byte, w int, h int) {
	var camera = rayTracer.scene.Camera()
	var ray Ray
	ray.start = camera.pos

	for y := 0; y < h; y++ {
		for x := 0; x < w; x++ {
			var dir = rayTracer.getPoint(x, y, camera, w, h)
			ray.dir = dir
			color := rayTracer.traceRay(ray, 0)
			offset := (y*w + x) * 4
			pixels[offset] = legalize(color.b)
			pixels[offset+1] = legalize(color.g)
			pixels[offset+2] = legalize(color.r)
			pixels[offset+3] = 255
		}
	}
}
