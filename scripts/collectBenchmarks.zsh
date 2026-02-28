#!/usr/bin/env zsh
set -euo pipefail

# Usage:
#   ./bench_to_csv.zsh [rootDir] > runs_raw.csv
#
# Finds:   **/benchmarks/*.json
# Writes:  CSV to stdout (safe for LibreOffice / Excel)

rootDir="."
if (( $# > 0 )) && [[ "$1" != -* ]]; then
  rootDir="$1"
  shift
fi

# Prefer jq; bail hard if missing.
if ! command -v jq >/dev/null 2>&1; then
  echo >&2 "error: jq is required"
  exit 1
fi

csv_escape() {
  local s="$1"
  s="${s//\"/\"\"}"
  print -r -- "\"$s\""
}

hhmmss() {
  s=$1
  printf '%02d:%02d:%02d\n' $((s/3600)) $(((s%3600)/60)) $((s%60))
}

# Header (long/tidy)
print -r -- "book,audioDuration_s,engine,score,runtime_s,stage_model_s,stage_transcribe_s,stage_align_s,stage_export_s,stage_epub_s,stage_xml_s,stage_audio_s,json_path"

# Find all benchmarks dirs under root; glob-safe for empty matches with (N)
# We avoid relying on ** glob settings by using find.
while IFS= read -r f; do
  base="${f:t}"           # MemoirsOfSherlockHolmes_narrated_speechanalyzer_std.json
  dir="${f:h}"            # .../benchmarks
  parent="${dir:h}"       # directory containing benchmarks

  # engine = between "_narrated_" and ".json"
  engine="${base#*_narrated_}"
  engine="${engine%.json}"

  # book: prefer epubURL basename, fallback to parent dir name
  epubBase="$(jq -r '.epubURL // empty' "$f" | sed -E 's|^file://||' | sed -E 's|.*/||' | sed -E 's|\.epub$||')"
  if [[ -n "$epubBase" ]]; then
    book="$epubBase"
  else
    book="${parent:t}"
  fi

  score="$(jq -r '.Score // empty' "$f")"
  runtime="$(jq -r '.Runtime // empty' "$f")"
  runtimeHHMMSS=$(hhmmss $runtime)

  audioDuration=$(jq -r '.audioBookDuration // empty' "$f")
  audioDurationHHMMSS=$(hhmmss $audioDuration)


  # stageRunTimes keys are optional; emit blank if missing
  model="$(jq -r '.stageRunTimes.model // empty' "$f")"
  transcribe="$(jq -r '.stageRunTimes.transcribe // empty' "$f")"
  align="$(jq -r '.stageRunTimes.align // empty' "$f")"
  export="$(jq -r '.stageRunTimes.export // empty' "$f")"
  epub="$(jq -r '.stageRunTimes.epub // empty' "$f")"
  xml="$(jq -r '.stageRunTimes.xml // empty' "$f")"
  audio="$(jq -r '.stageRunTimes.audio // empty' "$f")"

  # Output row
  print -r -- "$(csv_escape "$book"), ${audioDuration},$(csv_escape "$engine"),${score},${runtime},${model},${transcribe},${align},${export},${epub},${xml},${audio},$(csv_escape "$f")"
done < <(find "$rootDir" -type f -path '*/benchmarks/*.json' -print | LC_ALL=C sort)



