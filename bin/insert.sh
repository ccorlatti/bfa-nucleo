#!/bin/bash

# $BFAHOME must point to a directory. Did you source $BFAHOME/bin/env ?
source ${BFAHOME}/bin/libbfa.sh || exit 1

trap "echo Argh;exit 1" ERR
cd $( dirname $0 )
in=$1
test -n "$in" || in="Hello World!"
account=` ls -1dl node1/keystore/* | head -1 | sed 's/.*--//' `
test -n "$account"
contract=$(	readlink contracts/TimestampDocument	)
abi=$(		cat contracts/${contract}/abi		)
cleanup g1.js
cat > g1.js <<EOT
var mycontract  = eth.contract(JSON.parse($abi))
var thecontract = mycontract.at("$contract");
console.log ( thecontract.storeDocument.sendTransaction( "${in}", {from: eth.accounts[0], gas: 1000000} ) )
EOT
cleanup out1
geth --datadir node1 --exec 'loadScript("g1.js")' attach ipc:node1/geth.ipc > out1
if [ ` wc -l < out1 ` = 2 -a `tail -1 < out1` = "true" ]
then
    conf=` head -1 < out1 `
    echo "Sent document in transaction ${conf}."
else
    cat g1.js
    echo
    echo ' ***'
    echo
    cat out1
fi
