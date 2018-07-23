#!/bin/bash

trap 'exit 1' ERR
cd `dirname $0`
source ./env
exec < /dev/null > /dev/null 2> /dev/null
(
    ./start.sh &
    while ./monitor.sh || true
    do
        sleep 60
    done &
)
