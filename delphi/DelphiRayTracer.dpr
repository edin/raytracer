program DelphiRayTracer;

{$APPTYPE CONSOLE}

uses
  SysUtils,
  RenderBitmap,
  RayTracer in 'RayTracer.pas';

var
  sc: Scene;
  rt: RayTracerEngine;
  bmp: TBitmap;
  startTime, elapsed: UInt64;
  width, height, i: Integer;
  outputName: string;

begin
  try
    width := 500;
    height := 500;
    outputName := 'delphi-ray-tracer.bmp';
    i := 1;
    while i <= ParamCount do
    begin
      if i = ParamCount then
        raise Exception.Create('Missing value for ' + ParamStr(i));
      if ParamStr(i) = '--width' then
        width := StrToInt(ParamStr(i + 1))
      else if ParamStr(i) = '--height' then
        height := StrToInt(ParamStr(i + 1))
      else if ParamStr(i) = '--output' then
        outputName := ParamStr(i + 1)
      else
        raise Exception.Create('Unknown option ' + ParamStr(i));
      Inc(i, 2);
    end;
    if (width < 1) or (height < 1) then
      raise Exception.Create('Width and height must be positive');

    bmp := TBitmap.Create(width, height);
    startTime := GetTickCount64;
    sc := Scene.Create();
    rt := RayTracerEngine.Create();
    rt.Render(sc, bmp);
    elapsed := GetTickCount64 - startTime;

    bmp.SaveToFile(outputName);

    sc.Free;
    rt.Free;
    bmp.Free;

    Writeln('render time_ms=', elapsed, ' width=', width,
      ' height=', height, ' output="', outputName, '"');
  except
    on E: Exception do
    begin
      Writeln(E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
