#!/bin/bash

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

enodeARIU="7ec4dd9d5e1a2b29d6b60aa9f95677c0c3a5f9306e73d65dd3bcbfda3737a8c509b02d1eab763ce39f18cfe96423df7ee544d6c36191ec17f59ade75bc99d358"
bootARIUv4="enode://${enodeARIU}@[170.210.45.179]:30301"
bootARIUv6="enode://${enodeARIU}@[2800:110:44:6300::aad2:2db3]:30301"

enodeUNC="82b66b13d7addcf9ffe1e4e972a105f6ccf50557161c4a0978a5d9ce595ababde609ea8a49897ae89b1d41e90551cb2e9241363238593e950ca68bd5af7c24d6"
bootUNCv4="enode://${enodeUNC}@[200.16.28.28]:30301"

enodeDGSI="59ae768ecdee632e0daceccb6f71b215392eba89230d626573f2fb4e9c0786c9a661027ab7343820ca63d96fe48ffd81ed1bf6e4d512f0ba50ec072c9efd9e4e"
bootDGSIv4="enode://${enodeDGSI}@[200.108.146.100]:30301"
bootnodes="${bootARIUv6},${bootARIUv4},${bootUNCv4},${bootDGSIv4}"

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


function startbootnode
{
    local   ERRTEXT="bootnode section failed"
    local   keyfile=${BFANETWORKDIR}/bootnode/key
    local   pidfile=${BFANETWORKDIR}/bootnode/bootnode.pid
    which bootnode >/dev/null 2>&1  || return 0
    test -r $keyfile                || return 0
    (
        flock --nonblock --exclusive 9 || (
            echo "A bootnode is already running."
            false
        ) || exit
        if [ -t 1 ]
        then
            echo Starting bootnode.
        fi
        while :
        do
            echo
            echo '***'
            echo
            bootnode --nodekey $keyfile &
            echo $! > $pidfile
            wait
            sleep 60
        done 2>&1 | ${BFAHOME}/bin/log.sh ${BFANETWORKDIR}/bootnode/log &
    ) 9>> $pidfile
}

function startmonitor
{
    local   ERRTEXT="monitor section failed"
    local   pidfile=${BFANETWORKDIR}/monitor.pid
    (
        flock --nonblock --exclusive 9 || (
            echo "A monitor is already running."
            false
        ) || exit
        if [ -t 1 ]
        then
            echo Running monitor every 60 seconds.
        fi
        while :
        do
            monitor.js &
            echo $! > $pidfile
            wait
            sleep 60
        done &
    ) 9>> $pidfile
}

function startgeth
{
    # Start the node.
    local   ERRTEXT="geth section failed"
    which geth >/dev/null 2>&1        || return 0
    (
        flock --nonblock --exclusive 9  || (
            echo "A geth is already running."
            false
        ) || exit 1
        echo ${BASHPID} > ${BFANODEDIR}/start-loop.pid
        if [ -t 1 ]
        then
            echo Starting geth
            echo Logging everything to ${BFANODEDIR}/log
            echo Consider running: tail -n 1000 -F ${BFANODEDIR}/log
        fi
        while :
        do
            ERRTEXT="geth"
            echo
            echo '***'
            echo
            # (re)configure parameters (you never know if they changed)
	    flexargs="$( accountlist) $( getminer ) $( getsyncmode ) --extradata $( extradata )"
            set -x
            geth			            \
	        --datadir ${BFANODEDIR}	            \
	        --networkid ${BFANETWORKID}         \
	        --bootnodes "${bootnodes}"          \
	        --rpc			            \
	        --rpcport $rpcport	            \
	        --rpcapi "eth,net,web3,admin,clique,miner,personal"	\
	        --port $netport		            \
	        --nousb			            \
                --gcmode archive                    \
	        --cache 512		            \
	        --verbosity ${BFAVERBOSITY:-3}	    \
	        ${flexargs}			    &
            set +x
            echo $! > ${BFANODEDIR}/geth.pid
            wait
            sleep 60
        done 2>&1 | ${BFAHOME}/bin/log.sh ${BFANODEDIR}/log &
    ) 9>> ${BFANODEDIR}/start-loop.pid
}

startgeth
startbootnode
startmonitor
