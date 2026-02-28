#!/usr/bin/env zsh
set -euo pipefail

rootDir="."
if (( $# > 0 )) && [[ "$1" != -* ]]; then
  rootDir="$1"
  shift
fi

targets=()
for dir in "$rootDir"/**/*(/N); do
  [[ -f "$dir/testInfo.json" ]] || continue
  if [[ "$dir" == *"expected" ]]; then
    continue
  fi
  epub="${dir:t}.epub"
  av=("$dir"/*.zip(N) "$dir"/*.m4b(N))
  (( ${#epub} >= 1 && ${#av} >= 1 )) || continue
  targets+=("$dir")
done

N=${#targets}
i=0

for dir in ${targets}; do
  let i=i+1
  epub="${dir:t}.epub"
  (
    cd "$dir"
    basename="${dir:t}"
    echo mkBenchmarks "${basename}" "(${i}/${N})"
    mkBenchmarks.sh "$@" "${basename}"
  )
done
