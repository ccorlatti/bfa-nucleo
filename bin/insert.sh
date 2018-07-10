#!/bin/bash

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

contract=$1
text=$2
test    -n "${contract}" ||
    contract="TimestampDocument"
if  [ ! -e "${contract}" -a -r "${BFANETWORKDIR}/contracts/${contract}" ]
then
    contract=${BFANETWORKDIR}/contracts/${contract}
fi
test    -L "${contract}" &&
    contract=$( readlink "${contract}"      )
test    -n "${contract}"
basecontract=$( basename "${contract}"      )
test    -n "${basecontract}"
abi=$(		cat ${contract}/abi         )
test    -n "${abi}"
test    -n "$text" || text="Hello World!"
js=$(           bfamktemp                   )
cat > $js <<EOT
var mycontract  = eth.contract(JSON.parse(${abi}))
var thecontract = mycontract.at("${basecontract}");
console.log ( thecontract.storeDocument.sendTransaction( "${text}", {from: eth.accounts[0], gas: 1000000} ) )
EOT
out=$(         bfamktemp                   )
geth --datadir node1 --exec "loadScript(\"${js}\")" attach ipc:node1/geth.ipc > ${out}
if [ ` wc -l < ${out} ` = 2 -a ` tail -1 < ${out} ` = "true" ]
then
    trans=` head -1 < ${out} `
    echo "Sent document in transaction ${trans}."
else
    (
        cat ${js}
        echo
        echo ' ***'
        echo
        cat ${out}
    ) >&2
    exit 1
fi
