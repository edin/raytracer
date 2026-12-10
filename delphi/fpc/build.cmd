@echo off
setlocal
if not defined RAY_FPC set "RAY_FPC=fpc"
if not exist "obj\fpc" mkdir "obj\fpc" || exit /b 1
"%RAY_FPC%" -Px86_64 -Twin64 -Mdelphi -O2 -FUobj\fpc -oobj\fpc\DelphiRayTracer.exe DelphiRayTracer.dpr
exit /b %errorlevel%
