#!/bin/bash -x
# Robert Martin-Legene <robert@nic.ar>

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

if [ -d "${BFANODEDIR}/geth/chaindata" ]
then
    mkdir -p "${BFANODEDIR}"
    echo "Node is not initialised. Initialising with genesis."
    geth --config "${BFANETWORKDIR}/config.toml" --cache 0 init "${BFANETWORKDIR}/genesis.json"
fi
