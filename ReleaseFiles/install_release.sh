#!/bin/bash

# create timing files to track how long each command taks
TIMING_FILE=install_times.txt
touch $TIMING_FILE
chmod 666 $TIMING_FILE

# time the full script
echo "----------------------------" > $TIMING_FILE
{ time ./InstallationScripts/install_release_timing_helper.sh 2>&1 ; } 2>> $TIMING_FILE
echo "Above is the full install time" >> $TIMING_FILE

# repeat out the installation times on screen
echo "$(cat $TIMING_FILE)"
