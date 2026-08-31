#!/usr/bin/env zsh
set -euo pipefail

#set -x

USAGE="$0 [--force] [--use-xcodebuild] [--help] <bookName>"

useXcodeBuild=0
force=0
while [ $# -gt 0 ]; do
    case "$1" in
        --force|-f)
            force=1
            shift
            ;;
        --use-xcodebuild) 
            useXcodeBuild=1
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

pkgroot() {
    local d=$PWD
    while [ "$d" != / ]; do
        [ -f "$d/Package.swift" ] && { echo "$d"; return; }
        d=$(dirname "$d")
    done
    return 1
}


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

    audioLoaderType=$(jq -r '.audioLoaderType // empty' <<< "$config")
    if [ -n "${audioLoaderType}" ]; then
        args+=(--audio-loader="${audioLoaderType}")
    fi

    transcriberType=$(jq -r '.transcriberType' <<< "$config")
    if [ "${transcriberType}" = "speechanalyzer" ] ; then
        NARRATED="${BOOK}_narrated_speechanalyzer"
        # SpeechAnalyzer is only deterministic in single-threaded mode, it seems
        args+=(--transcriber=speechanalyzer --concurrency=1)
        #args+=(--transcription-cache "${HOME}/.storyalign/transcriptions")
        #args+=(--progress=none)
    else 
        transcriberType="whisper"
        MODELNAME=$(jq -r '.modelName' <<< "$config")
        MODEL=$(echo "$MODELNAME" | sed 's/\.bin$//' | sed 's/ggml-//g')
        NARRATED="${BOOK}_narrated_${MODEL}"
        args+=(--whisper-model="${HOME}/.storyalign/${MODELNAME}")
        args+=(--transcriber=whisper)
        #args+=(--transcription-cache "${HOME}/.storyalign/transcriptions")
        #args+=(--progress=none)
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

    checksumKey="expectedSha256"
    if [ "$useXcodeBuild" -eq 1 ]; then
        checksumKey="expectedSha256_Xcode"
    fi
    if [ "${transcriberType}" = "speechanalyzer" ] ; then
        prev_checksum="$(jq -r --arg transcriberType "${transcriberType}" --arg gran "${GRANULARITY_CFG}" --arg checksumKey "${checksumKey}" '.testConfigs[]? | select(.transcriberType == $transcriberType and ((.granularity // "sentence") == $gran)) | .[$checksumKey] // empty' "testInfo.json" | head -n1)"
    else
        prev_checksum="$(jq -r --arg model "${MODELNAME}" --arg gran "${GRANULARITY_CFG}" --arg checksumKey "${checksumKey}" '.testConfigs[]? | select(.modelName == $model and ((.granularity // "sentence") == $gran)) | .[$checksumKey] // empty' "testInfo.json" | head -n1)"
    fi


    if [ "$useXcodeBuild" -eq 1 ]; then
        buildDir="/tmp/storyalign_build"
        pushd "$(pkgroot)"
        xcodebuild -scheme StoryAlign-Package -configuration Debug -derivedDataPath "${buildDir}" -destination 'platform=macOS'
        popd
        binary="$buildDir/Build/Products/Debug/storyalign"
        echo "$binary" "${args[@]}" ${BOOK}.epub ${audioBook}
        "$binary" "${args[@]}" ${BOOK}.epub ${audioBook}

    else
        echo swift run storyalign "${args[@]}" ${BOOK}.epub ${audioBook}
        swift run storyalign "${args[@]}" ${BOOK}.epub ${audioBook}
    fi

    checksum=`${EPUBSTRIP} ${NARRATED}.epub`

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

    if [ "$useXcodeBuild" -eq 1 ]; then
        rm "${NARRATED}.epub.stripped" 
        for f in "${NARRATED}"-*.json; do
            rm "${f}"
        done
    else 
        mv "${NARRATED}.epub.stripped" ./expected
        for f in "${NARRATED}"-*.json; do
            mv -- "$f" expected/"${f%-[0-9]*-[0-9]*}.json"
        done
    fi

    rm "${NARRATED}.epub"

    test_info="testInfo.json"
    tmp="${test_info}.tmp"

    if [ "${transcriberType}" = "speechanalyzer" ] ; then
        jq --arg transcriberType "${transcriberType}" --arg gran "${GRANULARITY_CFG}" --arg checksum "${checksum}" --arg checksumKey "${checksumKey}" '
                  .testConfigs |= (map(if .transcriberType == $transcriberType and ((.granularity // "sentence") == $gran) then .[$checksumKey] = $checksum else . end))
        ' "$test_info" > "$tmp"
    else 
        jq --arg model "${MODELNAME}" --arg gran "${GRANULARITY_CFG}" --arg checksum "${checksum}" --arg checksumKey "${checksumKey}" '
                  .testConfigs |= (map(if .modelName == $model and ((.granularity // "sentence") == $gran) then .[$checksumKey] = $checksum else . end))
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


