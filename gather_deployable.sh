#!/bin/bash

# create timing files to track how long each command taks
TIMING_FILE=gather_time.txt

# stoping all running docker containers to ensure faster deployment
./stop.sh
./stop.sh sim

# pull RAD Version from "VERSION.txt"
VERSION=$(head -n 1 VERSION.txt)
IMAGE_TAG=${VERSION}
echo "Targeting $IMAGE_TAG for Release"

# hardcoded docker image folder on the build machine
BUILD_DIR_BASE=/home/kxm/Desktop/
BUILD_DIR=BuildImagesTempdir
BUILD_DIR_FULLPATH=${BUILD_DIR_BASE}${BUILD_DIR}

# WARNING: $BUILD_DIR needs to be mirrored in load_docker_batch.sh

# remove prior image folder and remake
rm -rf $BUILD_DIR_FULLPATH
echo "Remaking $BUILD_DIR_FULLPATH"
mkdir $BUILD_DIR_FULLPATH

# derived params
TAR_FILE=${IMAGE_TAG}_release.tar
RELEASE_FOLDER=Rad_Release_${IMAGE_TAG}

echo "Derived filename $TAR_FILE"
echo "Deliverable will be gathered into the $RELEASE_FOLDER directory"

# tar up all the images in chunks
echo "save_images_by_tag.sh Time:" > $TIMING_FILE
{ time ./ReleaseFiles/save_images_by_tag.sh -t $IMAGE_TAG -f $BUILD_DIR_FULLPATH 2>&1 ; } 2>> $TIMING_FILE
echo "----------------------------" >> $TIMING_FILE

# gather the image folder + the required repo directories
echo "Gathering up files into ${TAR_FILE}"
echo "Tar Time:" >> $TIMING_FILE
{ time tar -cf $TAR_FILE -C $BUILD_DIR_BASE $BUILD_DIR 2>&1 ; } 2>> $TIMING_FILE
echo "----------------------------" >> $TIMING_FILE

# tar -czvf site1.tar.gz -C /var/www/ site1

# compress the tar file with zstdlib
echo "Final Compression into ${TAR_FILE}.zst"
echo "Final Compression Time into ${TAR_FILE}.zst:" >> $TIMING_FILE
if [[ "$1" == "release" ]]; then
    { time zstd -10 --long=30 --rm -f -T0 $TAR_FILE 2>&1 ; } 2>> $TIMING_FILE
else
    { time zstd --fast --rm -f -T0 $TAR_FILE 2>&1 ; } 2>> $TIMING_FILE
fi
echo "----------------------------" >> $TIMING_FILE

# Put them into a release folder
mkdir $RELEASE_FOLDER

# add an installation scripts folder to remove clutter from top-level directory and avoid confusion
SCRIPTS_FOLDER=InstallationScripts
mkdir "${RELEASE_FOLDER}/${SCRIPTS_FOLDER}"

echo "Packaging into $RELEASE_FOLDER"

# copy into the top level of the release folder
mv ${TAR_FILE}.zst	                    				$RELEASE_FOLDER
cp VERSION.txt                            				$RELEASE_FOLDER
cp ReleaseFiles/install_release.sh                 		$RELEASE_FOLDER
cp docker-compose.yml                                   $RELEASE_FOLDER
cp stop.sh									            $RELEASE_FOLDER
cp deploy.sh									        $RELEASE_FOLDER

# copy volume mounted config directories
mkdir -p ${RELEASE_FOLDER}/scripts/Accessories/xatr/vision-pipeline/
cp -r scripts/Accessories/xatr/vision-pipeline/configs ${RELEASE_FOLDER}/scripts/Accessories/xatr/vision-pipeline/

mkdir -p ${RELEASE_FOLDER}/XATR
cp -r XATR/config ${RELEASE_FOLDER}/XATR/

# copy into the nested installation folder
cp ReleaseFiles/zstd_1.4.4+dfsg-3ubuntu0.1_arm64.deb 	"${RELEASE_FOLDER}/${SCRIPTS_FOLDER}/"
cp ReleaseFiles/load_from_tar.sh 						"${RELEASE_FOLDER}/${SCRIPTS_FOLDER}/"
cp ReleaseFiles/load_docker_batch.sh 					"${RELEASE_FOLDER}/${SCRIPTS_FOLDER}/"
cp ReleaseFiles/install_release_timing_helper.sh 		"${RELEASE_FOLDER}/${SCRIPTS_FOLDER}/"


# update folder permissions
sudo chmod a+rwx ${RELEASE_FOLDER}

# clean up the build folder
rm -rf $BUILD_DIR_FULLPATH
echo "Deleting $BUILD_DIR_FULLPATH"

echo "Finished"

# repeat out the gather times on screen
echo "$(cat $TIMING_FILE)"
