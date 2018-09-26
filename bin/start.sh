#!/bin/bash

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

bootNICv4="enode://37614dc9f5e94efc45eb533ac02e9f1d693c47f0537d818b222f02e1e6d73cf9@[200.108.146.101]:30301"
bootnodes="${bootNICv4}"

function accountlist
{
    local accts=
    local filename
    for filename in ${BFANODEDIR}/keystore/*--*
    do
	if [ -r "$filename" -a ${#filename} -ge 40 ]
	then
	    acct=${filename:$(( ${#filename} - 40 ))}
	    accts="${accts},${acct}"
	fi
    done
    # strip leading comma
    accts=${accts#,}
    if [ ${#accts} -ge 40 ]
    then
        echo "--password /dev/null --unlock ${accts}"
    fi
}

# touch the "miner" file if you are authorized to mine
# If you don't want to restart after touching the file,
# you can use attach.sh and issue the command:
#   miner.start()

function getminer
{
    if [ -e "${BFANODEDIR}/miner" ]
    then
	echo "--mine"
    fi
}

function getsyncmode
{
    local syncmode=$( cat "${BFANODEDIR}/syncmode" 2>/dev/null || true )
    syncmode=${syncmode:-fast}
    echo "--syncmode ${syncmode}"
}

test -n "${BFAACCOUNT}"     ||
    fatal "No account defined."

if [ -t 1 ]
then
    echo Logging everything to ${BFANODEDIR}/log
    echo Consider running: tail -n 1000 -F ${BFANODEDIR}/log
fi

# Start the node.
(
    echo ${BASHPID} > ${BFANODEDIR}/start-loop.pid
    flock --nonblock --exclusive 9 || exit 1
    while :
    do
        echo
        echo '***'
        echo
        # (re)configure parameters (you never know if they changed)
	flexargs="$( accountlist) $( getminer ) $( getsyncmode ) --extradata $( extradata )"
        set -x
        geth			            \
	    --datadir ${BFANODEDIR}	    \
	    --networkid ${BFANETWORKID}     \
	    --bootnodes "${bootnodes}"      \
	    --rpc			    \
	    --rpcport $rpcport	            \
	    --rpcapi "eth,net,web3,admin,clique,miner,personal"	\
	    --port $netport		    \
	    --nousb			    \
            --gcmode archive                \
	    --cache 512		            \
	    --verbosity 3		    \
	    ${flexargs}			    &
        set +x
        echo $! > ${BFANODEDIR}/geth.pid
        wait
        sleep 60
    done 2>&1 | ${BFAHOME}/bin/log.sh ${BFANODEDIR}/log &
) 9>> ${BFANODEDIR}/start-loop.pid
