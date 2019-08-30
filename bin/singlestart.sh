#!/bin/bash
# 20190816 Robert Martin-Legene
# GPL2-only

# BFA tiene 3 bootnodes oficiales.
# Para levantar un bootnode hay que poner la clave en
# este archivo. Se genera la clave con: bootnode -genkey
bootnodekeyfile=${BFANETWORKDIR}/bootnode/key

# Bail out if anything fails.
trap "exit 1" ERR

if [ "$VIRTUALIZATION" = "DOCKER" ]
then
    echo "Some log info can be seen with: docker logs bfanode"
fi

# You can start as:
# BFAHOME=/home/bfa/bfa singlestart.sh
# singlestart.sh /home/bfa/bfa
if [ -z "${BFAHOME}" -a -n "$1" -a -f "$1" ]
then
    BFAHOME="$1"
fi
if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source `dirname $0`/env ?" >&2; exit 1; fi
#
if [ -r "${BFAHOME}/bin/env" ]
then
    source ${BFAHOME}/bin/env
else
    if [ "$VIRTUALIZATION" = "DOCKER" ]
    then
        # The idea is that the environment already is set by the Docker environment.
        touch ${BFAHOME}/bin/env
    else
        echo "Can't do much without a \$BFAHOME/bin/env file. Maybe you can copy one of these?" >&2
        ls -1 ${BFAHOME}/*/env >&2
        exit 1
    fi
fi
source ${BFAHOME}/bin/libbfa.sh

echo "Logging mostly everything to ${BFANODEDIR}/log"
echo "Consider running: tail -n 1000 -F ${BFANODEDIR}/log"
if [ "$VIRTUALIZATION" = "DOCKER" ]
then
    echo "or: docker exec -i bfanode bfalog.sh"
fi

unset LOGDIR LOGPIPE PIDLIST

echo "*** Setting up logging."
# Clean up logging
LOGDIR=$( mktemp -d )
trap "rm -f ${LOGDIR}" EXIT
LOGPIPE=${LOGDIR}/logpipe
mknod ${LOGPIPE} p
${BFAHOME}/bin/log.sh ${BFANODEDIR}/log < ${LOGPIPE} &
PIDLIST="${PIDLIST} $!"

echo "*** Starting geth."
geth --config ${BFATOML} --gcmode archive --verbosity ${BFAVERBOSITY:-3} --allow-insecure-unlock > ${LOGPIPE} 2>&1 &
PIDLIST="${PIDLIST} $!"

# bootnode
if [ -r "$bootnodekeyfile" ]
then
    echo "*** Starting bootnode."
    bootnode --nodekey $bootnodekeyfile &
    PIDLIST="${PIDLIST} $!"
fi

echo "*** Starting monitor.js"
monitor.js &
PIDLIST="${PIDLIST} $!"

wait -n             # if one dies
echo "*** Some process ended, so will shut down other processes too." > ${LOGPIPE}
sleep 2             # give log.sh time to work on the data written, before we kill it.
kill ${PIDLIST}     # kill all
wait                # wait for them all to end
