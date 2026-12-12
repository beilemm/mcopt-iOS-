#!/bin/sh
# Run on a Mac with Xcode installed. Usage: ./build.sh [source.m]   (default: mcopt_unlock.m)
set -eu
SRC="${1:-mcopt_unlock.m}"
OUT="lib$(basename "$SRC" .m).dylib"
xcrun -sdk iphoneos clang -arch arm64 -miphoneos-version-min=15.0 \
  -dynamiclib -fobjc-arc -Wall -install_name "@rpath/$OUT" \
  -framework UIKit -framework QuartzCore -framework Metal -framework Foundation \
  -o "$OUT" "$SRC"
codesign -f -s - "$OUT"
vtool -show-build "$OUT" | grep -i platform
echo "built $OUT"
