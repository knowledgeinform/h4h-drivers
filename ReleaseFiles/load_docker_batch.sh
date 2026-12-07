#!/bin/bash

# get list string of all files
BUILD_DIR=./BuildImagesTempdir/
FILE_LIST_STR="$(ls $BUILD_DIR)"

# run load on each file
for x in $FILE_LIST_STR
do
    (./InstallationScripts/load_from_tar.sh $BUILD_DIR$x ; rm $BUILD_DIR$x) &
done
wait
echo "Finished Loading Images"