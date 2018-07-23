#!/bin/bash

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

function	repeat
{
	printf -- "$2%0.s" $( seq 1 $1 )
}

function gen_genesis
{
    local genesis="${BFANETWORKDIR}/genesis.json"
    test -e "${genesis}" &&
        return
    SECONDS=$( date +%s )
    bfaconfig account
    nodes=$account
    echo "** If you want extra nodes added, add them to nodes.remote.txt and run $0 again."
    test -r "nodes.remote.txt" &&
	    nodes="${nodes} $( cat nodes.remote.txt )"
    allocs=
    sealers=
    for node in ${nodes}
    do
        test "${node:0:2}" = "0x" &&
            node=${node:2}
	allocs="${allocs}"$(
	printf ', "%s": { "balance": "%s" }'	\
		$node				\
          	0x200000000000000000000000000000000000000000000000000000000000000
	)
	sealers="${sealers}${node}"
    done
    # Get rid of leading comma-space
    allocs="${allocs:2}"
    cat <<-EOCONF > ${genesis}
	{
	  "config": {
	    "chainId": ${BFANETWORKID},
	    "homesteadBlock": 0, "eip150Block": 0, "eip155Block": 0, "eip158Block": 0, "byzantiumBlock": 4,
	    "eip150Hash": "0x0000000000000000000000000000000000000000000000000000000000000000",
	    "clique": { "period": 15, "epoch": 30000 }
	  },
	  "nonce": "0x0000000000000000",
	  "timestamp": "$( printf '0x%08x' $SECONDS )",
	  "extraData": "0x426c6f636b636861696e204665646572616c20417267656e74696e61204e4943${sealers}$( repeat 130 0 )",
	  "gasLimit": "0xffeeddcc", "difficulty": "0x1", "number": "0x0", "gasUsed": "0x0",
	  "mixHash": "0x0000000000000000000000000000000000000000000000000000000000000000",
	  "coinbase": "0x0000000000000000000000000000000000000000",
	  "parentHash": "0x0000000000000000000000000000000000000000000000000000000000000000",
	  "alloc": { $allocs }
	}
	EOCONF
}

# Create a genesis.json if one does not already exist
gen_genesis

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
    ${BFAHOME}/bin/log.sh ${BFANODEDIR}/log
