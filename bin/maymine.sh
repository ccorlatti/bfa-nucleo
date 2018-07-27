#!/bin/bash
# Robert Martin-Legene <robert@nic.ar>

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

res=$( geth_execjs "${BFAHOME}/bin/maymine.js" )

if [ "$res" = "true" ]
then
    touch ${BFANODEDIR}/miner
else
    rm -f ${BFANODEDIR}/miner
fi
