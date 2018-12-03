#!/bin/bash

trap 'exit 1' ERR
# Log in home directory
exec < /dev/null > ${HOME}/bfa-cron-output.log 2>&1
# Go to script bin, 'cause we expect to find $BFAHOME/bin/env there
cd `dirname $0`
source ./env
./start.sh
