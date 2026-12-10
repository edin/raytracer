# About

Raytracer benchmarks based on [Typescript](http://www.typescriptlang.org) sample.

## Workflow

The camera keeps a fixed vertical field of view. At the same height, wider renders show more of the scene on either side, and objects keep their proportions.

The samples use double-precision floating-point arithmetic for ray tracing to match the precision of JavaScript's `Number` type, which the TypeScript reference uses. They use each language's standard square-root operation and avoid approximate shortcuts such as fast inverse square root. The default benchmark renders run on a single thread.

For pixel checks, render each sample at **200×200** and **300×200**. Compare the dimensions and every decoded RGB channel with the corresponding TypeScript reference. An exact match has zero differing pixels. Use **500×500** for benchmark timings. [200×200 reference](references/typescript-200x200.bmp) · [300×200 reference](references/typescript-300x200.bmp)

Use the root `ray` wrapper as the default way to build, run, compare, and benchmark samples. Per-language `run.bat` and `run.sh` scripts are intentionally not used; commands live in `projects.xml` so the same workflow can run locally and later inside Docker.

```cmd
dotnet build tools\Tools.csproj
ray check-all
ray time csharp --width 500 --height 500
ray time zig --width 500 --height 500 --format json
ray imagediff csharp zig
```

## Results

All 28 samples completed the 500×500 benchmark on 10 December 2026 on Windows 11 Pro x64 with an AMD Ryzen 7 5700X. The runner and .NET samples used .NET 10. The C#, F#, and Visual Basic Release builds disable tiered compilation so the JIT generates optimized code on the first call during these single-render runs.

The PHP runner requests tracing JIT through OPcache. On Windows with PHP 8.0–8.4, load OPcache in the CLI `php.ini` with `zend_extension=php_opcache.dll` if it is not already loaded. PHP 8.5 includes OPcache in the executable.

```cmd
ray time-all --width 500 --height 500
```

The table is sorted by render time. The timing columns show the second of two runs, rounded to the nearest millisecond. Render time comes from the sample's timer. Process time covers the full invocation, including startup and image output. Peak memory is the highest committed memory recorded for the Windows job, including child processes, across both runs. Timing and memory exclude the build step.

| Sample | Render time | Process time | Peak memory |
| --- | ---: | ---: | ---: |
| C | 36 ms | 43 ms | 1.63 MB |
| Nim | 37 ms | 48 ms | 2.23 MB |
| Fortran | 47 ms | 80 ms | 2.09 MB |
| C++ | 51 ms | 59 ms | 1.74 MB |
| Odin | 53 ms | 60 ms | 6.04 MB |
| Rust | 54 ms | 61 ms | 1.67 MB |
| Crystal | 63 ms | 75 ms | 7.07 MB |
| Zig | 76 ms | 84 ms | 6.07 MB |
| Visual Basic | 90 ms | 165 ms | 25.26 MB |
| C# | 108 ms | 175 ms | 25 MB |
| Ada | 117 ms | 144 ms | 1.88 MB |
| V | 122 ms | 133 ms | 4.07 MB |
| Delphi / Free Pascal | 125 ms | 145 ms | 2.31 MB |
| Go | 138 ms | 174 ms | 32.52 MB |
| Haskell | 147 ms | 170 ms | 34.35 MB |
| D | 204 ms | 218 ms | 8.38 MB |
| Java | 207 ms | 328 ms | 657.22 MB |
| JavaScript | 217 ms | 258 ms | 22.38 MB |
| Swift | 231 ms | 261 ms | 6.32 MB |
| Scala | 251 ms | 5223 ms | 782.99 MB |
| Julia | 340 ms | 1009 ms | 1212.07 MB |
| TypeScript | 379 ms | 1253 ms | 167.14 MB |
| Kotlin/Native | 408 ms | 453 ms | 11.51 MB |
| F# | 434 ms | 532 ms | 26.49 MB |
| PHP | 3705 ms | 3869 ms | 88.1 MB |
| JRuby | 6226 ms | 8477 ms | 777.04 MB |
| Ruby | 8597 ms | 8712 ms | 56.87 MB |
| Python | 9084 ms | 9156 ms | 8.24 MB |

## Lines of code

Counts include blank lines, comments, and local helper units used by each renderer. Build scripts, project files, and alternate implementations are excluded. JRuby runs the Ruby renderer and shares its source count.

| Sample | Source lines |
| --- | ---: |
| Ada | 1084 |
| C | 640 |
| C# | 553 |
| C++ | 496 |
| Crystal | 300 |
| D | 523 |
| Delphi / Free Pascal | 773 |
| F# | 322 |
| Fortran | 598 |
| Go | 562 |
| Haskell | 321 |
| Java | 487 |
| JavaScript | 420 |
| JRuby | 346 |
| Julia | 385 |
| Kotlin/Native | 212 |
| Nim | 410 |
| Odin | 402 |
| PHP | 652 |
| Python | 321 |
| Ruby | 346 |
| Rust | 643 |
| Scala | 465 |
| Swift | 431 |
| TypeScript | 437 |
| V | 420 |
| Visual Basic | 512 |
| Zig | 520 |
