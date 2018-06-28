#!/bin/bash
# 20180619 Robert Martin-Legene <robert@nic.ar>

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/libbfa.sh ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

config max
prereq tput
# rpcport is set per node, in a file. Default is port 8545.
rpcport=8545
cd "${BFANETWORKDIR}"
test -r "$BFANODEDIR/rpcport" &&
  rpcport=$(    cat "$BFANODEDIR/rpcport"   )
test -n "$rpcport"
width=$(	tput cols           )
height=$(	tput lines          )

function	showblock
{
        test "$1" = "latest" &&
            set $maxblock
	hexblock=$( printf '%x' $1 )
	printf '\e[H\e[JBlock %d (0x%x)\n' $block $block
	curl -H 'Content-type: application/json' -X POST --data '{"jsonrpc":"2.0","method":"eth_getBlockByNumber","params":["0x'${hexblock}'", true],"id":1}' http://127.0.0.1:$rpcport 2>/dev/null |
		jq -C . |
		fold --width=$width |
		head -$(( $height - 2 ))
	printf '\e[m'
        maxblock=$( latest )
}

function    latest
{
    curl    \
        -H 'Content-type: application/json'                         \
        -X POST                                                     \
        --data '{"jsonrpc":"2.0","method":"eth_getNumber","id":1}'  \
        http://127.0.0.1:$rpcport                                   \
        2>/dev/null |
    jq -rM .result
}


block=$1
maxblock=$( latest )
if [ -z "$block" ]
then
    block=latest
fi
test -n "$block"

showblock $block
timeout=
while read -r -s -n 1 ${timeout} -p "j=up k=down q=quit "
do
        case "${REPLY,,}" in
	    q)
		echo
		exit 0
                ;;
            k)
                if [ "$block" = "latest" -a $maxblock -gt 0 ]
                then
                    block=$(( $maxblock - 1 ))
                else
                    if [ $block -gt 0 ]
                    then
		        block=$(( $block - 1 ))
                    fi
                fi
                ;;
            j)
                if [ "$block" != "latest" ]
                then
		    block=$(( $block + 1 ))
                fi
	        ;;
            *)
                continue
                ;;
        esac
	showblock $block
        timeout=
        test "$block" = "latest" &&
            timeout="-t 1"
done
