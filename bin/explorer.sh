#!/bin/bash
# 20180619 Robert Martin-Legene <robert@nic.ar>

if [ ! -d "${BFAHOME}" ]
then
    echo "\$BFAHOME does not point to a directory. Did you source \$BFAHOME/bin/env ?" >&2
    exit 1
fi

trap "echo Argh;exit 1" ERR
rpcport=8545

cd $(           dirname $0          )
test -r "node1/rpcport" &&
  rpcport=$(    cat node1/rpcport   )
test -n "$rpcport"
width=$(	tput cols           )
height=$(	tput lines          )
block=${1:-0}

function	showblock
{
	hexblock=$( printf '%x' $1 )
	printf '\e[H\e[JBlock %d (0x%x)\n' $block $block
	curl -H 'Content-type: application/json' -X POST --data '{"jsonrpc":"2.0","method":"eth_getBlockByNumber","params":["0x'${hexblock}'", true],"id":1}' http://127.0.0.1:$rpcport 2>/dev/null |
		jq -C . |
		fold --width=$width |
		head -$(( $height - 2 ))
	printf '\e[m'
}

showblock $block
while read -r -s -n 1 -p "j=up k=down q=quit "
do
	if   [ "${REPLY,,}" = "q" ]
	then
		echo
		exit 0
	elif [ "${REPLY,,}" = "k" -a $block -gt 0 ]
	then
		let block--
	elif [ "${REPLY,,}" = "j" ]
	then
		let block++ || true
	fi
	showblock $block
done
