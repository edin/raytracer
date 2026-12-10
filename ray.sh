#!/bin/sh
exec dotnet "$(dirname "$0")/tools/bin/Debug/net10.0/Tools.dll" "$@"
