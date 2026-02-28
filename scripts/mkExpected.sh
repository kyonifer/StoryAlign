#!/usr/bin/env zsh
set -euo pipefail

#set -x

USAGE="$0 [--force] [--help] <bookName>"

force=0
while [ $# -gt 0 ]; do
    case "$1" in
        --force|-f)
            force=1
            shift
            ;;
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


doRunForConfig() {
    config="$1"

    GRANULARITY=$(jq -r '.granularity' <<< "$config")
    GRANULARITY_CFG=$(jq -r '.granularity // "sentence"' <<< "$config")
    if [ "${GRANULARITY_CFG}" = "" ] || [ "${GRANULARITY_CFG}" = "sentence" ] ; then
        GRANULARITY_CFG="sentence"
    fi
    GRANULARITY="${GRANULARITY_CFG}"


    START_CHAPTER=$(jq -r '.startChapter // empty' <<< "$config")
    END_CHAPTER=$(jq -r '.endChapter // empty' <<< "$config")
    #HIGHLIGHT=$(jq -r '.highlight' <<< "$config")

    package_root=$(pwd)
    while [ ! -f "$package_root/Package.swift" ] && [ "$package_root" != "/" ]; do
      package_root=$(dirname "$package_root")
    done

    EPUBSTRIP="${package_root}/scripts/epubstrip.sh"


    args=(--report=json --granularity=${GRANULARITY})
    if [ -n "${START_CHAPTER}" ]; then
        args+=(--start-chapter="${START_CHAPTER}")
    fi
    if [ -n "${END_CHAPTER}" ]; then
        args+=(--end-chapter="${END_CHAPTER}")
    fi



    transcriberType=$(jq -r '.transcriberType' <<< "$config")
    if [ "${transcriberType}" = "speechanalyzer" ] ; then
        NARRATED="${BOOK}_narrated_speechanalyzer"
        # SpeechAnalyzer is only deterministic in single-threaded mode, it seems
        args+=(--transcriber=speechanalyzer --concurrency=1)
    else 
        transcriberType="whisper"
        MODELNAME=$(jq -r '.modelName' <<< "$config")
        MODEL=$(echo "$MODELNAME" | sed 's/\.bin$//' | sed 's/ggml-//g')
        NARRATED="${BOOK}_narrated_${MODEL}"
        args+=(--whisper-model="${HOME}/.storyalign/${MODELNAME}")
        args+=(--transcriber=whisper)
    fi

    if [ "${GRANULARITY}" = "" ] || [ "${GRANULARITY}" = "sentence" ] ; then 
        GRANULARITY="sentence"
    else 
        NARRATED="${NARRATED}_${GRANULARITY//:/-}"
    fi


    #if [ -n "${HIGHLIGHT}" ]; then
    #    args+=(--highlight="${HIGHLIGHT}")
    #    NARRATED="${NARRATED}_${HIGHLIGHT}"
    #    fi
    args+=(--outfile=${NARRATED}.epub)

    if [ -f "${BOOK}.zip" ]; then
        audioBook="${BOOK}.zip"
    else 
        audioBook="${BOOK}.m4b"
    fi
    echo swift run storyalign "${args[@]}" ${BOOK}.epub ${audioBook}
    swift run storyalign "${args[@]}" ${BOOK}.epub ${audioBook}

    checksum=`${EPUBSTRIP} ${NARRATED}.epub`

    if [ "${transcriberType}" = "speechanalyzer" ] ; then
        prev_checksum="$(jq -r --arg transcriberType "${transcriberType}" --arg gran "${GRANULARITY_CFG}" '.testConfigs[]? | select(.transcriberType == $transcriberType and ((.granularity // "sentence") == $gran)) | .expectedSha256 // empty' "testInfo.json" | head -n1)"
    else
        prev_checksum="$(jq -r --arg model "${MODELNAME}" --arg gran "${GRANULARITY_CFG}" '.testConfigs[]? | select(.modelName == $model and ((.granularity // "sentence") == $gran)) | .expectedSha256 // empty' "testInfo.json" | head -n1)"
    fi

    expected_stripped="expected/${NARRATED}.epub.stripped" 
    prev_checksum2=$checksum
    if [ -f "${expected_stripped}" ]; then
        prev_checksum2=`${EPUBSTRIP} --sum-only "${expected_stripped}"`
    fi

    if [ "$force" -eq 0 ] && [ -n "${prev_checksum}" ] && [ "${prev_checksum}" != "null" ] && [ "${checksum}" = "${prev_checksum}" ]; then
        if [ "${checksum}" = "${prev_checksum2}" ]; then
            if [ -f "expected/${NARRATED}.epub.stripped" ] &&  [ -f "expected/${NARRATED}.json" ]; then 
                echo "No change for ${NARRATED}"
                rm -f "${NARRATED}.epub" "${NARRATED}.epub.stripped"
                for f in "${NARRATED}"-*.json; do
                    rm -f "${f}"
                done
                return
            fi
        fi
    fi

    mv "${NARRATED}.epub.stripped" ./expected
    for f in "${NARRATED}"-*.json; do
        mv -- "$f" expected/"${f%-[0-9]*-[0-9]*}.json"
    done

    rm "${NARRATED}.epub"

    test_info="testInfo.json"
    tmp="${test_info}.tmp"

    if [ "${transcriberType}" = "speechanalyzer" ] ; then
        jq --arg transcriberType "${transcriberType}" --arg gran "${GRANULARITY_CFG}" --arg checksum "${checksum}" '
                  .testConfigs |= (map(if .transcriberType == $transcriberType and ((.granularity // "sentence") == $gran) then .expectedSha256 = $checksum else . end))
        ' "$test_info" > "$tmp"
    else 
        jq --arg model "${MODELNAME}" --arg gran "${GRANULARITY_CFG}" --arg checksum "${checksum}" '
                  .testConfigs |= (map(if .modelName == $model and ((.granularity // "sentence") == $gran) then .expectedSha256 = $checksum else . end))
        ' "$test_info" > "$tmp"
    fi

    mv "$tmp" "$test_info"
    echo "${checksum}"
}

################

# Read testConfigs into an array
#configs=()
#while IFS= read -r -d '' line; do
#    configs+=("$line")
#done < <(jq -c '.testConfigs[]' "testInfo.json" && printf '\0')
#read -A configs < <(jq -c '.testConfigs[]' "testInfo.json")
configs=("${(@f)$(jq -c '.testConfigs[]' "testInfo.json")}")

# Loop through the array
for config in "${configs[@]}"; do
    doRunForConfig "${config}"
done


