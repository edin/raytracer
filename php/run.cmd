@echo off
setlocal DisableDelayedExpansion

rem PHP 8.5 ships with OPcache built in. Probe older installs before loading the DLL.
set "opcache="
for /f "delims=" %%D in ('php -r "if (PHP_VERSION_ID >= 80500 || PHP_VERSION_ID < 80000 || extension_loaded('Zend OPcache')) { echo 'ready'; } else { $dll = dirname(PHP_BINARY).'/ext/php_opcache.dll'; echo is_file($dll) ? $dll : 'php_opcache.dll'; }"') do set "opcache=%%D"

if not defined opcache (
    >&2 echo Could not query the PHP CLI for OPcache.
    exit /b 1
)

set "jit=-d opcache.enable_cli=1 -d opcache.jit=tracing -d opcache.jit_buffer_size=64M"
if "%opcache%"=="ready" goto run
php -d "zend_extension=%opcache%" %jit% RayTracer.php %*
exit /b %errorlevel%

:run
php %jit% RayTracer.php %*
exit /b %errorlevel%
