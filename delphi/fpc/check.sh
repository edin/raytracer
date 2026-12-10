set -eu
if [ "$1" = build ]; then
    mkdir -p obj/fpc
    exec "${RAY_FPC:-fpc}" -Mdelphi -O2 -FUobj/fpc -oobj/fpc/DelphiRayTracer DelphiRayTracer.dpr
fi
shift
exec ./obj/fpc/DelphiRayTracer "$@"
