@echo off
setlocal
if not defined RAY_CX set "RAY_CX=cx"
"%RAY_CX%" build RayTracer.cx --output RayTracer.exe --c-output bin/RayTracer.c --cc gcc --cc-arg=-O2
exit /b %errorlevel%
