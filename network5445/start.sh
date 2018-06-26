#!/bin/bash

trap "exit 1" ERR
if [ -n "$1" ]
then
	dir="$1"
else
	dir=node1
fi
SECONDS=$( date +%s )
cd `dirname $0`

function	repeat
{
	printf -- "$2%0.s" $( seq 1 $1 )
}

function gen_genesis
{
    nodes=$( ls -1d node*/keystore/* | sed 's/.*--//' )
    test -n "$nodes" &&
	    echo "Found local nodes:" $nodes
    echo "** If you want extra nodes added, add them to nodes.remote.txt and run $0 again."
    test -r "nodes.remote.txt" &&
	    nodes="${nodes} $( cat nodes.remote.txt )"
    allocs=
    sealers=
    for node in ${nodes}
    do
	allocs="${allocs}"$(
	printf ', "%s": { "balance": "%s" }'	\
		$node				\
          	0x200000000000000000000000000000000000000000000000000000000000000
	)
	sealers="${sealers}${node}"
    done
    allocs="${allocs:2}"
    cat << EOCONF > genesis.json
{
  "config": {
    "chainId": ${network},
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

# Get network id
for part in `pwd | sed 's,/, ,g'`
do
    if [ "${part:0:7}" = "network" ]
    then
        network=${part:7}
    fi
done

# Create an account if none was found.
test ` ls -1 ${dir}/keystore 2>/dev/null | wc -l ` -ge 1	||
	geth --datadir ${dir} --password /dev/null account new
# Create a genesis.json if one does not already exist
test -r genesis.json		||
	gen_genesis
# Initialise if needed
test -d ${dir}/geth/chaindata	||
	geth --datadir ${dir} init genesis.json
# Fix on a random port number.
test -r ${dir}/port		||
	echo $(( $RANDOM / 2 + 12345 )) > ${dir}/port
test -r ${dir}/rpcport		||
	echo $(( $RANDOM / 2 + 12345 )) > ${dir}/rpcport
port=$( 	cat ${dir}/port )
rpcport=$(	cat ${dir}/rpcport )
account=$(	ls -1ld ${dir}/keystore/* | head -1 | sed 's/.*--//' )
verbosity=0
if [ -t 1 ]
then
	verbosity=3
	set -x
fi
# Start the miner.
exec flock --nonblock --exclusive ${dir}/rpcport \
    geth			\
	--datadir ${dir}	\
	--unlock "$account"	\
	--password /dev/null	\
	--mine			\
	--networkid $network	\
	--rpc			\
	--rpcport $rpcport	\
	--port $port		\
	--syncmode full		\
	--nousb			\
	--bootnodes 'enode://6c81b38551fec2f1142b58ed65137cc1b7dfdc7b35bc556ef26604c41e30fcdeb12212b3c19913584f71dc7bf87d76cd67fa523e96996c0f148390fb76fdc5f7@[2800:40:1:6::135]:5445,enode://6c81b38551fec2f1142b58ed65137cc1b7dfdc7b35bc556ef26604c41e30fcdeb12212b3c19913584f71dc7bf87d76cd67fa523e96996c0f148390fb76fdc5f7@[200.68.65.135]:5445' \
	--verbosity ${verbosity}
