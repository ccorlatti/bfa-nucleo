#!/bin/bash

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

bootnodeid=6c81b38551fec2f1142b58ed65137cc1b7dfdc7b35bc556ef26604c41e30fcdeb12212b3c19913584f71dc7bf87d76cd67fa523e96996c0f148390fb76fdc5f7
bootnodev6=2800:40:1:6::135
bootnodev4=200.68.65.135
bootnodeport=5445
bootnodes="enode://${bootnodeid}@[$bootnodev6]:${bootnodeport},enode://${bootnodeid}@[$bootnodev4]:${bootnodeport}"

bfaconfig max

function startgeth
{
    while :
    do
        echo
        echo '***'
        echo
        set -x
        geth			            \
	    --datadir ${BFANODEDIR}	    \
	    $( accountlist )	            \
	    $( miner )		            \
	    --networkid $BFANETWORKID       \
	    --bootnodes "${bootnodes}"      \
	    --rpc			    \
	    --rpcport $rpcport	            \
	    --rpcapi "eth,net,web3,admin,clique,miner"	\
	    --port $netport		    \
	    --syncmode full		    \
	    --nousb			    \
            --txpool.nolocals               \
            --txpool.accountslots 128       \
            --txpool.globalslots 32768      \
            --txpool.accountqueue 512       \
            --txpool.globalqueue 8192       \
            --extradata "${BFAEXTRADATA}"   \
	    --cache 512		            \
	    --verbosity 3			&
        set +x
        echo $! > ${BFANODEDIR}/geth.pid
        wait
        sleep 60
    done
}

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

function miner
{
    if [ -e "${BFANODEDIR}/miner" ]
    then
	echo -- "--miner"
    fi
}



# Start the miner.
test -e "${BFANODEDIR}/geth.pid" ||
    touch ${BFANODEDIR}/geth.pid
(
    flock --nonblock --exclusive 9 || exit 1
    startgeth 2>&1 |
        ${BFAHOME}/bin/log.sh ${BFANODEDIR}/log &
    if [ -t 1 ]
    then
        echo Logging everything to ${BFANODEDIR}/log
        echo Consider running: tail -n 1000 -F ${BFANODEDIR}/log
    fi
) 9>> ${$BFANODEDIR}/geth.pid
