local floor, sqrt = math.floor, math.sqrt
local char = string.char

local function add(a, b)
    return { a[1] + b[1], a[2] + b[2], a[3] + b[3] }
end

local function subtract(a, b)
    return { a[1] - b[1], a[2] - b[2], a[3] - b[3] }
end

local function scale(v, k)
    return { k * v[1], k * v[2], k * v[3] }
end

local function multiply(a, b)
    return { a[1] * b[1], a[2] * b[2], a[3] * b[3] }
end

local function dot(a, b)
    return a[1] * b[1] + a[2] * b[2] + a[3] * b[3]
end

local function cross(a, b)
    return {
        a[2] * b[3] - a[3] * b[2],
        a[3] * b[1] - a[1] * b[3],
        a[1] * b[2] - a[2] * b[1],
    }
end

local function unit(v)
    return scale(v, 1.0 / sqrt(dot(v, v)))
end

local black = { 0.0, 0.0, 0.0 }
local grey = { 0.5, 0.5, 0.5 }
local white = { 1.0, 1.0, 1.0 }
local up_normal = { 0.0, 1.0, 0.0 }
local objects = {
    { normal = up_normal, roughness = 150, specular = white },
    { center = { 0.0, 1.0, -0.25 }, radius_squared = 1.0, roughness = 250, specular = grey },
    { center = { -1.0, 0.5, 1.5 }, radius_squared = 0.25, roughness = 250, specular = grey },
}
local lights = {
    { position = { -2.0, 2.5, 0.0 }, color = { 0.49, 0.07, 0.07 } },
    { position = { 1.5, 2.5, 1.5 }, color = { 0.07, 0.07, 0.49 } },
    { position = { 1.5, 2.5, -1.5 }, color = { 0.07, 0.49, 0.071 } },
    { position = { 0.0, 3.5, 0.0 }, color = { 0.21, 0.21, 0.35 } },
}
local camera = { 3.0, 2.0, 4.0 }
local forward = unit(subtract({ -1.0, 0.5, 0.0 }, camera))
local right = scale(unit(cross(forward, { 0.0, -1.0, 0.0 })), 1.5)
local up = scale(unit(cross(forward, right)), 1.5)

local function intersect(object, start, direction)
    if object.normal then
        local denominator = dot(object.normal, direction)
        if denominator <= 0.0 then
            return dot(object.normal, start) / -denominator
        end
        return nil
    end

    local offset = subtract(object.center, start)
    local projection = dot(offset, direction)
    if projection < 0.0 then return nil end
    local discriminant = object.radius_squared - (dot(offset, offset) - projection * projection)
    if discriminant < 0.0 then return nil end
    local distance = projection - sqrt(discriminant)
    if distance ~= 0.0 then return distance end
end

local function closest_hit(start, direction)
    local closest, distance = nil, math.huge
    for i = 1, #objects do
        local object = objects[i]
        local hit = intersect(object, start, direction)
        if hit and hit <= distance then
            closest, distance = object, hit
        end
    end
    return closest, distance
end

local function is_shadowed(start, direction, light_distance)
    for i = 1, #objects do
        local hit = intersect(objects[i], start, direction)
        if hit and hit <= light_distance then return true end
    end
    return false
end

local function trace(start, direction, depth)
    local object, distance = closest_hit(start, direction)
    if not object then return black end

    local position = add(scale(direction, distance), start)
    local normal = object.normal or unit(subtract(position, object.center))
    local reflection = subtract(direction, scale(scale(normal, dot(normal, direction)), 2.0))
    local reflection_unit = unit(reflection)
    local diffuse, reflectivity = white, 0.7
    if object.normal then
        if (floor(position[1]) + floor(position[3])) % 2 ~= 0 then
            reflectivity = 0.1
        else
            diffuse = black
        end
    end

    local color = black
    for i = 1, #lights do
        local light = lights[i]
        local offset = subtract(light.position, position)
        local light_distance = sqrt(dot(offset, offset))
        local light_direction = scale(offset, 1.0 / light_distance)
        if not is_shadowed(position, light_direction, light_distance) then
            local illumination = dot(light_direction, normal)
            local highlight = dot(light_direction, reflection_unit)
            local diffuse_light = illumination > 0.0 and scale(light.color, illumination) or black
            local specular_light = highlight > 0.0 and scale(light.color, highlight ^ object.roughness) or black
            color = add(add(color, multiply(diffuse_light, diffuse)), multiply(specular_light, object.specular))
        end
    end

    local reflected = depth >= 5 and grey or scale(trace(position, reflection, depth + 1), reflectivity)
    return add(color, reflected)
end

local function channel(value)
    return floor(math.min(math.max(value, 0.0), 1.0) * 255.0)
end

local function render(width, height)
    local rows = {}
    for y = 0, height - 1 do
        local row = {}
        local dy = -(y - height / 2.0) / 2.0 / height
        for x = 0, width - 1 do
            local dx = (x - width / 2.0) / 2.0 / height
            local direction = unit(add(add(scale(right, dx), scale(up, dy)), forward))
            local color = trace(camera, direction, 0)
            row[x + 1] = char(channel(color[3]), channel(color[2]), channel(color[1]), 255)
        end
        rows[y + 1] = table.concat(row)
    end
    return rows
end

local function le16(value)
    return char(value % 256, floor(value / 256) % 256)
end

local function le32(value)
    return le16(value % 65536) .. le16(floor(value / 65536))
end

local function save_bitmap(path, width, height, rows)
    local pixel_bytes = width * height * 4
    local file = assert(io.open(path, "wb"))
    assert(file:write(
        "BM", le32(54 + pixel_bytes), le32(0), le32(54),
        le32(40), le32(width), le32(-height), le16(1), le16(32),
        le32(0), le32(pixel_bytes), string.rep("\0", 16)
    ))
    for y = 1, #rows do
        assert(file:write(rows[y]))
    end
    assert(file:close())
end

local width, height, output = 500, 500, "lua-raytracer.bmp"
assert(#arg % 2 == 0, "each option must have a value")
for i = 1, #arg, 2 do
    local option, value = arg[i], arg[i + 1]
    if option == "--width" then
        width = tonumber(value)
    elseif option == "--height" then
        height = tonumber(value)
    elseif option == "--output" then
        output = value
    else
        error("unknown option " .. option)
    end
end
assert(width and height and width >= 1 and height >= 1 and
    width == floor(width) and height == floor(height) and
    width * 1.0 * height <= floor((4294967295 - 54) / 4), "invalid bitmap dimensions")

local start = os.clock()
local rows = render(width, height)
local elapsed_ms = (os.clock() - start) * 1000.0
save_bitmap(output, width, height, rows)
print(string.format('render time_ms=%.3f width=%d height=%d output="%s"', elapsed_ms, width, height, output))
