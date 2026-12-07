#!/bin/bash

# create timing files to track how long each command taks
TIMING_FILE=install_times.txt

# get Version from "VERSION.txt"
VERSION=$(head -n 1 VERSION.txt)

# generate follow on variables
RELEASE_TAG=${VERSION}
RELEASE_PREFIX=${RELEASE_TAG}_release

TAR_FILE=${RELEASE_PREFIX}.tar
IMG_FILE=${RELEASE_TAG}_images.tar

# install zstd from the stored debian file
sudo apt install -y ./InstallationScripts/zstd_1.4.4+dfsg-3ubuntu0.1_arm64.deb

# decompress the file (zstd)
echo "Decompress Time:" >> $TIMING_FILE
{ time unzstd --long=30 --rm ${TAR_FILE}.zst 2>&1 ; } 2>> $TIMING_FILE
echo "----------------------------" >> $TIMING_FILE

# Open up the tar achive
echo "UnTar Time:" >> $TIMING_FILE
{ time tar -xvf $TAR_FILE 2>&1 ; } 2>> $TIMING_FILE
echo "----------------------------" >> $TIMING_FILE
rm $TAR_FILE

# load all the archived docker images
echo "Load Docker Time:" >> $TIMING_FILE
{ time ./InstallationScripts/load_docker_batch.sh 2>&1 ; } 2>> $TIMING_FILE
echo "----------------------------" >> $TIMING_FILE

# Echo out finish
echo "Installation finished!"



