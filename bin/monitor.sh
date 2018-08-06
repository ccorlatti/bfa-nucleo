#!/bin/bash

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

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

function json_err
{
  echo "$json" | jq -r '.result'
}

function json_arraylength
{
  jq -r length
}

function json_result
{
  echo "$json" | jq -r '.result'
}

bfaconfig node
json_query admin_peers
numpeers=$( json_result | json_arraylength )
statusfile=$( mktemp )
cleanup     "${statusfile}"
chmod 644   "${statusfile}"
echo -n "time: "                        >   ${statusfile}
date                                    >>  ${statusfile}
echo "total-peer-count: ${numpeers}"    >>  ${statusfile}
peercount=0
for idx in $( seq 0 $(( $numpeers - 1 )) )
do
  eth=$( echo "$json" | jq -r .result[$idx].protocols.eth )
  if [ "$eth" = "handshake" ]
  then
    continue
  fi
  #echo -n "$idx: "; echo "$eth" | jq -c
  remoteid=$(
	echo "$json" |
	jq -r .result[$idx].id
  )
  remoteaddress=$(
	echo "$json" |
	jq -r .result[$idx].network.remoteAddress
  )
  remoteip=$(
	echo "$remoteaddress" |
	sed 's/:[0-9][0-9]*$//'
  )
  # IPv6 has the address surrounded by [ and ] - we strip that away
  if [ "${remoteip:0:1}" = "[" -a "${remoteip:$((${#remoteip}-1))}" = "]" ]
  then
    remoteip="${remoteip:1:$((${#remoteip}-2))}"
  fi
  remoteport=$(
	echo "$remoteaddress" |
	sed 's/^.*://'
  )
  echo "peer: enode://${remoteid}@[${remoteip}]:${remoteport}" >> $statusfile
  mkdir -p "${BFANETWORKDIR}/lastseen/${remoteid}"
  if [ -r "${BFANETWORKDIR}/lastseen/${remoteid}/${remoteip}" ]
  then
  	storedport=$( cat "${BFANETWORKDIR}/lastseen/${remoteid}/${remoteip}" )
  	test "${remoteport}" = "${storedport}" &&
		unset remoteport
  fi
  if [ -n "${remoteport}" ]
  then
  	echo "${remoteport}" > "${BFANETWORKDIR}/lastseen/${remoteid}/${remoteip}"
  else
  	touch    "${BFANETWORKDIR}/lastseen/${remoteid}/${remoteip}"
  fi
  peercount=$(( $peercount + 1 ))
done
echo "valid-peer-count: ${peercount}" >> $statusfile
mv -f $statusfile ${BFANETWORKDIR}/status
