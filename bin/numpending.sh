#!/bin/bash

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

echo txpool.status.pending | geth_attach | grep -Ev '^> $' | tail -1
exit


function json_query
{
  cmd=$1
  params=$2
  if [ -n "$params" ]
  then
    params=",\"parameters\":[$2]"
  fi
  json=$(
    curl -s -H 'Content-type: application/json' -X POST --data "{\"jsonrpc\":\"2.0\",\"method\":\"${cmd}\"${params},\"id\":1}" http://127.0.0.1:$rpcport
  )
}

bfaconfig node 
json_query web3j_txpool
echo $json | jq
exit

