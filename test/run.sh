#!/usr/bin/env bash
# Runs the `@test` functions of src and a short round of the fuzzer, and checks that examples/convert.xl still makes test/shop.xl
# from test/shop.proto. With PEER, a Python that has grpcio-tools, it also holds the package against the library of Google.
#   test/run.sh [xlc] [stdlib dir]        (defaults: $XLC, else `xlc` on PATH; $XLANG_STD)
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
# Git Bash on Windows: xlc is a Windows program and needs `D:/a/...`, not `/d/a/...`.
command -v cygpath >/dev/null 2>&1 && root=$(cygpath -m "$root")
xlc=${1:-${XLC:-xlc}}
std=${2:-${XLANG_STD:?the stdlib directory: test/run.sh <xlc> <std> or XLANG_STD}}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
exe=; case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) exe=.exe ;; esac
pass=0; fail=0

# The packages of xlang.toml, from the cache `xl pkg install` fills; what it lacks is cloned there. ULAK is a checkout of
# xl-ulak to use in place of the release.
modules=(-M "github.com/hasirciogluhq/xl-proto=$root/src")
while read -r name tag; do
  dir=$root/.xlang/cache/$name@$tag
  if [ -n "${ULAK:-}" ]; then
    dir=$ULAK
  elif [ ! -d "$dir" ]; then
    git -c advice.detachedHead=false clone -q --depth 1 --branch "$tag" "https://$name" "$dir" || exit 1
  fi
  modules+=(-M "$name=$dir/src")
done < <(tr -d '\r' <"$root/xlang.toml" | sed -n 's/^"\(github.com[^"]*\)" *= *"\([^"]*\)"$/\1 \2/p')
build() { "$xlc" "$1" -M "std=$std" --import std "${modules[@]}" -DfeatureDefaultAllocator=true "${@:3}" -o "$2"; }

# check NAME COMMAND...: the command must succeed.
check() {
  local name=$1; shift
  if "$@"; then echo "ok   [$name]"; pass=$((pass + 1)); else echo "FAIL [$name]"; fail=$((fail + 1)); fi
}

unit() { build "$root/src/index.xl" "$work/unit$exe" --test && "$work/unit$exe"; }
fuzz() { build "$root/test/fuzz.xl" "$work/fuzz$exe" && "$work/fuzz$exe"; }
convert() {
  build "$root/examples/convert.xl" "$work/convert$exe" || return 1
  "$work/convert$exe" "$root/test/shop.proto" >"$work/shop.xl" || return 1
  diff <(tr -d '\r' <"$root/test/shop.xl") <(tr -d '\r' <"$work/shop.xl")
}
demo() {
  build "$root/examples/demo.xl" "$work/demo$exe" || return 1
  "$work/demo$exe" >"$work/demo.out" || return 1
  diff <(tr -d '\r' <"$root/test/demo.out") <(tr -d '\r' <"$work/demo.out")
}
peer() { build "$root/test/interop.xl" "$work/interop$exe" && "$PEER" "$root/test/interop.py" "$work/interop$exe" 20000; }

check unit unit
check fuzz fuzz
check convert convert
check demo demo
[ -n "${PEER:-}" ] && check google peer

echo "$pass passed, $fail failed"
[ "$fail" = 0 ]
