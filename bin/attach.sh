#!/bin/bash
# 20180626 Robert Martin-Legene <robert@nic.ar>

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/libbfa.sh ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

config node
geth attach ipc:${BFANODEDIR}/geth.ipc
