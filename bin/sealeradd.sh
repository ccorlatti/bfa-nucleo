#!/bin/bash
# Robert Martin-Legene <robert@nic.ar>

# Proposes to promote a new sealer or to demote an existing sealer.
# Also sends this vote to the new Sealers contract, so we have a place
# a contract can look up which addresses are sealers.

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

operation="false"
if [ $( basename $0 ) == "sealeradd.sh" ]
then
    operation="true"
fi
victim="$1"
(
    echo "clique.propose(\"0x${victim#0x}\", ${operation});"
    contractSendTx Sealers admin_promote \"0x${victim#0x}\" ${operation}
) | geth_attach
