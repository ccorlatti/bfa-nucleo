#!/bin/bash

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

bfaconfig network
contract="${BFANETWORKDIR}/contracts/GasWell"
realdir=$(  realpath "${contract}"      )
test    -r "${realdir}"
address=$(  basename "${realdir}"       )
test    -n "${address}"

contractSendTx GasWell selfDestruct | tee /dev/tty | geth_attach
