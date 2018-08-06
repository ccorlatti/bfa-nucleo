#!/bin/bash

trap 'exit 1' ERR
# Go $HOME
cd
# Log in home directory
exec < /dev/null > bfa-cron-output.log 2>&1
# Go to script bin, 'cause we expect to find $BFAHOME/bin/env there
cd `dirname $0`
source ./env
(
    ./start.sh &
    # Yes, we wait 60 seconds after starting the server.
    # If you don't want to wait, kill the sleep.. the || true
    # will capture the ERR trap.
    while sleep 60 || true
    do
        ./monitor.sh
    done &
)
