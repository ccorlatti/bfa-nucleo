#!/bin/bash

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1
test -e ${BFAHOME}/bin/env || cp -p ${BFANETWORKDIR}/env bin/env

enodeARIU="7ec4dd9d5e1a2b29d6b60aa9f95677c0c3a5f9306e73d65dd3bcbfda3737a8c509b02d1eab763ce39f18cfe96423df7ee544d6c36191ec17f59ade75bc99d358"
bootARIUv4="enode://${enodeARIU}@[170.210.45.179]:30301"
bootARIUv6="enode://${enodeARIU}@[2800:110:44:6300::aad2:2db3]:30301"

enodeUNC="82b66b13d7addcf9ffe1e4e972a105f6ccf50557161c4a0978a5d9ce595ababde609ea8a49897ae89b1d41e90551cb2e9241363238593e950ca68bd5af7c24d6"
bootUNCv4="enode://${enodeUNC}@[200.16.28.28]:30301"

enodeDGSI="59ae768ecdee632e0daceccb6f71b215392eba89230d626573f2fb4e9c0786c9a661027ab7343820ca63d96fe48ffd81ed1bf6e4d512f0ba50ec072c9efd9e4e"
bootDGSIv4="enode://${enodeDGSI}@[200.108.146.100]:30301"
bootnodes="${bootARIUv6},${bootARIUv4},${bootUNCv4},${bootDGSIv4}"

# touch the "miner" file if you are authorized to mine
# If you don't want to restart after touching the file,
# you can use attach.sh and issue the command:
#   miner.start()

function getsyncmode
{
    local syncmode=$( cat "${BFANODEDIR}/syncmode" 2>/dev/null || true )
    syncmode=${syncmode:-fast}
    echo "--syncmode ${syncmode}"
}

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
    if [ -e "${BFANODEDIR}/opentx" ]
    then
        echo "Monitor uses functions which are disabled when running an opentx node, so monitor not started."
        return
    fi
    local   ERRTEXT="monitor section failed"
    local   pidfile=${BFANETWORKDIR}/monitor.pid
    (
        flock --nonblock --exclusive 9 || (
            echo "A monitor is already running."
            false
        ) || exit
        (
            monitor.js &
            echo $! > $pidfile
            wait
        ) 2>&1 | ${BFAHOME}/bin/log.sh ${BFANODEDIR}/log &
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
	    flexargs="$( getsyncmode )"
	    xtra=$( extradata )
	    if [ -n "$xtra" ]
            then
	        flexargs="${flexargs} --extradata $( extradata )"
            fi
	    unset xtra
            if [ "$netport" != 30303 ]
            then
                flexargs="${flexargs} --port $netport"
            fi
            if [ "$rpcport" != 30303 ]
            then
                flexargs="${flexargs} --rpcport $rpcport"
            fi
            if [ -n "$BFAVERBOSITY" -a "$BFAVERBOSITY" != 3 ]
            then
                flexargs="${flexargs} --verbosity ${BFAVERBOSITY:-3}"
            fi
            if [ -e "${BFANODEDIR}/opentx" ]
            then
                # INADDR_ANY
                # Oh, and don't put keys in / :-)
                flexargs="${flexargs} --rpcapi eth,net,web3,clique --rpcaddr 0.0.0.0 --rpcvhosts localhost,opentx.bfa.ar --keystore /"
            else
                flexargs="${flexargs} --rpcapi eth,net,web3,admin,clique,miner,personal"
            fi
            set -x
            geth			            \
	        --datadir ${BFANODEDIR}	            \
	        --networkid ${BFANETWORKID}         \
	        --rpc			            \
                --gcmode archive                    \
	        ${flexargs}			    \
                --rpccorsdomain \*                  \
		--allow-insecure-unlock     	    \
	        --bootnodes "${bootnodes}"          &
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
