class BitmapImage
  def initialize(width, height)
    @width = width
    @height = height
    @pixels = "\x00".b * (width * height * 4)
  end

  def set_pixel(x, y, r, g, b)
    offset = (y * @width + x) * 4
    @pixels.setbyte(offset, b)
    @pixels.setbyte(offset + 1, g)
    @pixels.setbyte(offset + 2, r)
    @pixels.setbyte(offset + 3, 255)
  end

  def save(path)
    size = @pixels.bytesize
    File.open(path, "wb") do |file|
      file.write(["BM", 54 + size, 0, 54].pack("a2V3"))
      file.write([40, @width, -@height, 1, 32, 0, size, 0, 0, 0, 0].pack("V3v2V6"))
      file.write(@pixels)
    end
  end
end
