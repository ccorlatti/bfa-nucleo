#!/bin/bash
# 20180619 Robert Martin-Legene <robert@nic.ar>

# $BFAHOME must point to a directory. Did you source $BFAHOME/bin/env ?
source ${BFAHOME}/bin/libbfa.sh || exit 1

in=$1
test -n "$in" || in="Hello World!"
cd $( dirname $0 )
account=` ls -1dl node1/keystore/* | head -1 | sed 's/.*--//' `
test -n "$account"
contract=$(	readlink contracts/TimestampDocument	)
abi=$(		cat contracts/${contract}/abi		)
cleanup g1.js
cat > g1.js <<EOT
var mycontract  = eth.contract(JSON.parse($abi))
var thecontract = mycontract.at("$contract");
console.log ( thecontract.checkDocument.call( "${in}" ) )
EOT
cleanup out1
geth --datadir node1 --exec 'loadScript("g1.js")' attach ipc:node1/geth.ipc > out1
if [ ` wc -l < out1 ` = 2 -a `tail -1 < out1` = "true" ]
then
    block=` head -1 < out1 `
    if [ "$block" = "0" ]
    then
	echo "The checksum of this document has not been stored in the smart contract (yet?)."
    else
	echo "Document first seen in block ${block}"
    fi
else
    cat g1.js
    echo
    echo ' ***'
    echo
    cat out1
fi
