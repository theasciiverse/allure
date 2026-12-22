#!/bin/sh
# The release build of Allure's terminal edition (cabal.project.asciiverse:
# LambdaHack's ANSI frontend, no SDL2), into stage/ with the readme, help
# and licence.
#   Linux x86-64: one static binary (glibc, gmp, zlib and the rest linked
#       in, through asciiverse/cc-static.sh)
#   Linux ARM64 (LINK=dynamic): glibc, gmp and libffi linked as shared
#       libraries, every Haskell library still built in; the static link
#       overflows the small GOT of glibc's libc.a there
#   macOS: GHC's own link; only the system's libraries
#   Windows: not yet (PATCHES.md says what was tried)
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
P="--project-file=cabal.project.asciiverse --builddir=dist-static"
jobs=${JOBS:-4}
case "$(uname -s)" in
  Linux)
    if [ "${LINK:-static}" = dynamic ]; then opts=""
    else opts="-pgml $root/asciiverse/cc-static.sh"; fi ;;
  Darwin) opts="" ;;
  *) echo "build.sh: no Windows build yet (PATCHES.md)" >&2; exit 1 ;;
esac
if [ -n "$opts" ]; then cabal build -j"$jobs" $P --ghc-options="$opts" exe:Allure
else cabal build -j"$jobs" $P exe:Allure; fi
rm -rf stage
mkdir -p stage
cp "$(cabal list-bin $P exe:Allure)" stage/
strip stage/Allure
cp README.md CHANGELOG.md CREDITS LICENSE COPYLEFT GameDefinition/PLAYING.md stage/
if [ "$(uname -s)" = Linux ]; then ldd stage/Allure || true; fi
if [ "$(uname -s)" = Darwin ]; then
  otool -L stage/Allure
  if otool -L stage/Allure | tail -n +2 | grep -v -E "^\s*/(usr/lib|System/Library)/"; then
    echo "Allure links a library outside the system" >&2; exit 1
  fi
fi
ls -l stage
