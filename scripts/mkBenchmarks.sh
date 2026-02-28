#!/usr/bin/env zsh
set -euo pipefail

#set -x

USAGE="$0 [--help] <bookName>"
while [ $# -gt 0 ]; do
    case "$1" in
        --help|-h)
            echo "Usage: ${USAGE}"
            exit 0
            ;;
        --)
            shift
            break
            ;;
        -*)
            echo "Unknown option: $1"
            echo "Usage: ${USAGE}"
            exit 1
            ;;
        *)
            break
            ;;
    esac
done

if [ $# -ne 1 ]; then
    echo "Usage: ${USAGE}"
    exit 1
fi

BOOK="$1"


BENCHMARKSDIR=benchmarks

mkdir -p ${BENCHMARKSDIR}
rm -f ${BENCHMARKSDIR}/*(N)

if [ -f "${BOOK}.zip" ]; then
   audioBook="${BOOK}.zip"
else 
   audioBook="${BOOK}.m4b"
fi

run_one() {
  local outName="$1"
  shift
  rm -f -- "${outName}.epub"
  swift run storyalign --outfile="${outName}.epub" --report=json "$@" "${BOOK}.epub" "${audioBook}"
  rm -- "${outName}.epub"
}



outName="${BOOK}_narrated_whisper_tinyEn"
run_one "${outName}" --transcriber=whisper

outName="${BOOK}_narrated_speechanalyzer_fast"
run_one "${outName}" --transcriber=speechanalyzer

outName="${BOOK}_narrated_speechanalyzer_std"
run_one "${outName}" --transcriber=speechanalyzer --speechanalyzer-bias=standard

outName="${BOOK}_narrated_whisper_baseEn"
run_one "${outName}" --transcriber=whisper --whisper-model=/opt/whisper_models/ggml-base.en.bin

outName="${BOOK}_narrated_whisper_largeV3Turbo"
run_one "${outName}" --transcriber=whisper --whisper-model=/opt/whisper_models/ggml-large-v3-turbo.bin


for f in ${BOOK}_narrated_*.json; do
    mv -- "$f" ${BENCHMARKSDIR}/"${f%-[0-9]*-[0-9]*}.json"
done



