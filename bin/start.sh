#!/bin/bash

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

function	repeat
{
	printf -- "$2%0.s" $( seq 1 $1 )
}

bootnodeid=6c81b38551fec2f1142b58ed65137cc1b7dfdc7b35bc556ef26604c41e30fcdeb12212b3c19913584f71dc7bf87d76cd67fa523e96996c0f148390fb76fdc5f7
bootnodev6=2800:40:1:6::135
bootnodev4=200.68.65.135
bootnodeport=5445
bootnodes="enode://${bootnodeid}@[$bootnodev6]:${bootnodeport},enode://${bootnodeid}@[$bootnodev4]:${bootnodeport}"

bfaconfig max
(
  echo
  echo '***'
  echo
  set -x
  # Start the miner.
  exec flock --nonblock --exclusive ${BFANODEDIR}/rpcport \
    geth			    \
	--datadir ${BFANODEDIR}	    \
	--unlock "$account"	    \
	--password /dev/null	    \
	--mine			    \
	--networkid $BFANETWORKID   \
	--rpc			    \
	--rpcport $rpcport	    \
	--rpcapi "eth,net,web3,admin,clique,miner"	\
	--port $netport		    \
	--syncmode full		    \
	--nousb			    \
	--bootnodes "${bootnodes}"  \
        --txpool.nolocals           \
        --txpool.accountslots 128   \
        --txpool.globalslots 32768  \
        --txpool.accountqueue 512   \
        --txpool.globalqueue 8192   \
        --extradata "${BFAEXTRADATA}"	\
	--gcmode archive	    \
	--cache 512		    \
	--verbosity 3
) 2>&1 |
    ${BFAHOME}/bin/log.sh ${BFANODEDIR}/log &
if [ -t 1 ]
then
    echo Logging everything to ${BFANODEDIR}/log
    echo Consider running: tail -F ${BFANODEDIR}/log
fi
