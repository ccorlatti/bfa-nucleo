#!/bin/bash

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

contract="TimeStampAuthority"
if   [ $# -eq 0 ]
then
    text="Hello World!"
elif [ $# -eq 1 ]
then
    text="$1"
else
    contract="$1"
    text="$2"
fi
if  [ ! -e "${contract}" -a -r "${BFANETWORKDIR}/contracts/${contract}" ]
then
    contract=${BFANETWORKDIR}/contracts/${contract}
fi
test    -L "${contract}" &&
    contract=$( readlink "${contract}"      )
test    -n "${contract}"
basecontract=$( basename "${contract}"      )
test    -n "${basecontract}"
abi=$(		cat ${BFANETWORKDIR}/contracts/${contract}/abi         )
test    -n "${abi}"
test    -n "$text" || text="Hello World!"
js=$(           mktemp                      )
sum=$(          echo $text | sha256sum | cut -c -64     )
cleanup "$js"
cat > $js <<EOT
var mycontract  = eth.contract(${abi})
var thecontract = mycontract.at("${basecontract}")
console.log ( thecontract.put.sendTransaction( "${sum}", {from: eth.accounts[0], gas: 1000000} ) )
EOT
out=$(         mktemp                       )
cleanup "$out"
geth_exec_js "${js}" > ${out}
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
