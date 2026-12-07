#!/bin/bash

# these are default values
TAG_REGEX=sanitized_v1.0
OUTPUT_FILE=sanitized_images.tar
OUTPUT_FOLDER=/home/kxm/Desktop/ReleaseFiles/deployment_images
BUILD_SLOW_RELEASE=false

# parse argument flags
while getopts "t:o:f:" opt; do
    case $opt in
        t)
            TAG_REGEX="$OPTARG"
            ;;
        o)
            OUTPUT_FILE="$OPTARG"
            ;;
        f)
            OUTPUT_FOLDER="$OPTARG"
            ;;
        \?)
            echo "Invalid Argument Flag: -$OPTARG" >&2
            exit 1
            ;;
    esac
done

echo "Finding all files tagged with \"$TAG_REGEX\" and saving to \"$OUTPUT_FOLDER\""

# Define image families (to share base layers) in docker_image_families.conf
# located in the top-level directory
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
FAMILY_CONFIG="$SCRIPT_DIR/../docker_image_families.conf"
if [[ ! -f "$FAMILY_CONFIG" ]]; then
    echo "Family configuration not found: $FAMILY_CONFIG" >&2
    exit 1
fi

# List images once, then select the requested tag explicitly. This avoids
# relying on Docker's handling of multiple reference filters.
DOCKER_IMAGE_LIST=$(docker images --format "{{.Repository}}:{{.Tag}}" |
    while IFS= read -r image; do
        if [[ "$image" == *":$TAG_REGEX" || "$image" == "ros:noetic-ros-core" ]] &&
           [[ "$image" != *_base_d:* ]]; then
            printf '%s\n' "$image"
        fi
    done)


echo "Docker Images to be saved:"
echo "-----------------------"
echo $DOCKER_IMAGE_LIST | tr " " "\n"
echo "-----------------------"

# recreate the output folder
echo "Removing Existing Folder $OUTPUT_FOLDER"
rm -rf $OUTPUT_FOLDER

echo "Making Folder $OUTPUT_FOLDER"
mkdir $OUTPUT_FOLDER

# convert to bash array
DOCKER_ID_ARRAY=()
while IFS= read -r image; do
    [[ -n "$image" ]] && DOCKER_ID_ARRAY+=("$image")
done <<< "$DOCKER_IMAGE_LIST"

if [[ ${#DOCKER_ID_ARRAY[@]} -eq 0 ]]; then
    echo "No images found for tag '$TAG_REGEX'." >&2
    exit 1
fi

declare -a FAMILY_NAMES=()
declare -a FAMILY_PATTERNS=()
declare -a FAMILY_SET=()
declare -A KNOWN_FAMILIES=()
while IFS='|' read -r family pattern; do
    [[ -z "$family" || "$family" == \#* ]] && continue
    if [[ -z "$pattern" ]]; then
        echo "Invalid family configuration entry: $family" >&2
        exit 1
    fi
    FAMILY_NAMES+=("$family")
    FAMILY_PATTERNS+=("$pattern")
    if [[ -z "${KNOWN_FAMILIES[$family]:-}" ]]; then
        FAMILY_SET+=("$family")
        KNOWN_FAMILIES["$family"]=1
    fi
done < "$FAMILY_CONFIG"

declare -A FAMILY_IMAGES=()
for image in "${DOCKER_ID_ARRAY[@]}"; do
    family=other
    for index in "${!FAMILY_NAMES[@]}"; do
        if [[ "$image" == ${FAMILY_PATTERNS[$index]} ]]; then
            family="${FAMILY_NAMES[$index]}"
            break
        fi
    done
    FAMILY_IMAGES["$family"]+=" $image"
done

for family in "${FAMILY_SET[@]}" other; do
    [[ -n "${FAMILY_IMAGES[$family]:-}" ]] || continue
    read -r -a family_images <<< "${FAMILY_IMAGES[$family]}"
    TAR_NAME="${OUTPUT_FOLDER}/${family}.tar"
    echo "Saving ${#family_images[@]} images to $TAR_NAME"
    (docker save -o "$TAR_NAME" "${family_images[@]}") &
done
wait

echo "Done"
