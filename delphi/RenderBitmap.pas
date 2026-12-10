unit RenderBitmap;

interface

uses Classes;

type
  TBitmap = class
  private
    FWidth, FHeight: Integer;
    pixels: array of Byte;
    function Row(y: Integer): PByte;
  public
    constructor Create(AWidth, AHeight: Integer);
    property Width: Integer read FWidth;
    property Height: Integer read FHeight;
    property ScanLine[y: Integer]: PByte read Row;
    procedure SaveToFile(const name: string);
  end;

implementation

constructor TBitmap.Create(AWidth, AHeight: Integer);
begin
  inherited Create;
  FWidth := AWidth;
  FHeight := AHeight;
  SetLength(pixels, Int64(Width) * Height * 4);
end;

function TBitmap.Row(y: Integer): PByte;
begin
  Result := @pixels[(Int64(Height) - 1 - y) * Width * 4];
end;

procedure TBitmap.SaveToFile(const name: string);
type
  THeader = packed record
    magic: Word;
    size, reserved, offset, info: Cardinal;
    w, h: LongInt;
    planes, bits: Word;
    compression, bytes, xppm, yppm, colors, important: Cardinal;
  end;
var
  header: THeader;
  stream: TFileStream;
begin
  FillChar(header, SizeOf(header), 0);
  header.magic := $4D42;
  header.offset := SizeOf(header);
  header.info := 40;
  header.bytes := Length(pixels);
  header.size := header.offset + header.bytes;
  header.w := Width;
  header.h := Height;
  header.planes := 1;
  header.bits := 32;

  stream := TFileStream.Create(name, fmCreate);
  try
    stream.WriteBuffer(header, SizeOf(header));
    stream.WriteBuffer(pixels[0], Length(pixels));
  finally
    stream.Free;
  end;
end;

end.
