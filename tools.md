# Ray Tool

The root `ray` wrapper is the default workflow for samples. It reads `projects.xml`, builds the selected sample, passes shared benchmark arguments, captures process timing and memory, and can compare output images.

Per-language `run.bat` and `run.sh` scripts are intentionally not part of the workflow anymore. Keep build/run commands in `projects.xml` so local runs, CI, and Docker can use the same source of truth.

Install the .NET 10 SDK and build the runner.

https://dotnet.microsoft.com/download/dotnet/10.0

```cmd
  dotnet build tools\Tools.csproj
```

## Compare image

Run `ray check-all` from the repository root to build each sample in `projects.xml` once and check both 200Ã—200 and 300Ã—200 against the saved TypeScript references. The command compares decoded RGB pixels, reports mismatches or toolchain failures, and continues through the remaining samples. Exit code 0 means every check passed. Use `--timeout SECONDS` to change the 120-second limit per build or render. The Delphi sample uses Free Pascal and standard Pascal runtime units. On Windows, install Free Pascal with the x86-64 Windows target. On Linux, install the system Free Pascal compiler. Put fpc on PATH or set RAY_FPC to the compiler executable. Open delphi/DelphiRayTracer.dpr in Delphi to build with the Embarcadero compiler.

```cmd
  ray imagediff --source "c\c-raytracer.bmp" --target "php\php-ray-tracer.bmp"
  ray imagediff "c\c-raytracer.bmp" "php\php-ray-tracer.bmp"

  #or just specify folder
  ray imagediff c php
```

## Measure time

Time command uses definitions from `projects.xml` to build and run a project.

Commands can be platform-specific. The runner picks the current OS first
(`Windows`, `Linux`, or `OSX`), then falls back to `Any`, then finally to the
old flat `Build`/`Run` shape if a command has not been migrated yet.

```xml
<Command Name="Default">
  <Platform Name="Windows">
    <Build Process="g++" Arguments="RayTracer.cpp -O2 -o RayTracer.exe" />
    <Run Process="RayTracer.exe" />
  </Platform>
  <Platform Name="Linux">
    <Build Process="g++" Arguments="RayTracer.cpp -O2 -o RayTracer" />
    <Run Process="./RayTracer" />
  </Platform>
</Command>
```

```cmd
  ray time --name php
  ray time --name c
  ray time --name c++

  # or
  ray time php
  ray time c
  ray time c++
```

The benchmark runner also accepts shared render settings and emits a stable summary:

```cmd
  ray time csharp --width 800 --height 600 --iterations 3
  ray time python --width 320 --height 240 --iterations 2 --format json
  ray time javascript --output render.bmp
  ray time-all --width 320 --height 240 --iterations 2 --format text
  ray time-all --width 320 --height 240 --iterations 2 --format json --timeout 60
  ray time-all --skip swift,rust
```

Supported runner options:

| Option | Default | Description |
| ------ | ------- | ----------- |
| `--width` | `500` | Bitmap width passed to the sample. |
| `--height` | `500` | Bitmap height passed to the sample. |
| `--iterations` | `2` | Number of process runs. The first run is reported separately from warm runs. |
| `--format` | `text` | Use `json` for machine-readable output. |
| `--output` | empty | Optional bitmap path. The runner appends `-1`, `-2`, etc. per iteration. |

`time-all` runs every project in `projects.xml`, continues after failures, and
returns a non-zero exit code if any project fails or times out. Its `--timeout`
option is per project and defaults to 60 seconds. Text output is a Markdown
table sorted best-to-worst by the sample-reported warm render time, then peak
memory, so it can be copied into the README. Process timing is still included
as a separate column to show startup/runtime overhead. The text table displays
language names; JSON keeps project folder names for automation. Use `--skip`
with a comma-separated list of project folder names when a compiler is not
available in the current environment.

On Windows, peak memory is the maximum committed memory for the sample's job, including child processes, across the measured runs. A zero means the runner could not collect a measurement. On other platforms the runner samples the launched process's peak working set.

Samples should accept `--width`, `--height`, and `--output`, then print one render line in this form:

```text
render time_ms=123 width=500 height=500 output="sample.bmp"
```

The `time` command wraps every sample with process-level timing and peak memory data, so older samples can still be benchmarked while ports are updated to the shared CLI contract.

## Docker

The Linux amd64 Docker image includes the toolchains for all samples in
`projects.xml` and both TypeScript reference BMPs.

```cmd
docker build -t raytracer-bench .
docker run --rm raytracer-bench check-all
docker run --rm raytracer-bench time-all
```

The pixel checks use 200×200 and 300×200. The benchmark defaults to 500×500
and two iterations per sample.
