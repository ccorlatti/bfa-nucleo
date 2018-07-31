#!/bin/bash

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

bootnodeid=6c81b38551fec2f1142b58ed65137cc1b7dfdc7b35bc556ef26604c41e30fcdeb12212b3c19913584f71dc7bf87d76cd67fa523e96996c0f148390fb76fdc5f7
bootnodev6=2800:40:1:6::135
bootnodev4=200.68.65.135
bootnodeport=5445
bootnodes="enode://${bootnodeid}@[$bootnodev6]:${bootnodeport},enode://${bootnodeid}@[$bootnodev4]:${bootnodeport}"

bfaconfig max

function accountlist
{
    local accts=
    for file in ${BFANODEDIR}/keystore/*--*
    do
	if [ -r "$file" ]
	then
	    acct=$( echo $file | sed 's/^.*--//' )
	    accts="${accts},${acct}"
	fi
    done
    # strip first comma
    echo "--password /dev/null --unlock ${accts:1}"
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
    local syncmode=$( cat "${BFANODEDIR}/syncmode" 2>/dev/null )
    syncmode=${syncmode:-fast}
    echo -- "--syncmode ${syncmode}"
}


# Start the miner.
(
    flock --nonblock --exclusive 9 || exit 1
    if [ -t 1 ]
    then
        echo Logging everything to ${BFANODEDIR}/log
        echo Consider running: tail -n 1000 -F ${BFANODEDIR}/log
    fi
    while :
    do
        echo
        echo '***'
        echo
        # (re)configure parameters (you never know if they changed)
	flexargs="$( accountlist) $( getminer ) $( getsyncmode )"
        set -x
        geth			            \
	    --datadir ${BFANODEDIR}	    \
	    ${flexargs}			    \
	    --networkid $BFANETWORKID       \
	    --bootnodes "${bootnodes}"      \
	    --rpc			    \
	    --rpcport $rpcport	            \
	    --rpcapi "eth,net,web3,admin,clique,miner"	\
	    --port $netport		    \
	    --nousb			    \
            --txpool.nolocals               \
            --txpool.accountslots 128       \
            --txpool.globalslots 32768      \
            --txpool.accountqueue 512       \
            --txpool.globalqueue 8192       \
            --extradata "${BFAEXTRADATA}"   \
            --gcmode archive                \
	    --cache 512		            \
	    --verbosity 3			&
        set +x
        echo $! > ${BFANODEDIR}/geth.pid
        wait
        sleep 60
    done 2>&1 | ${BFAHOME}/bin/log.sh ${BFANODEDIR}/log &
) 9>> ${BFANODEDIR}/geth.pid
