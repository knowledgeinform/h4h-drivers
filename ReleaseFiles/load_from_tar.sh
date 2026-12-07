#!/bin/bash

echo "----------------------"
IMAGE_TAR=${1}

# load the images
echo "Loading Image Tar: $IMAGE_TAR"
docker load --input $IMAGE_TAR

# report done
echo "Finished Loading!"

