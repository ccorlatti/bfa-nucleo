#!/bin/bash

if [ -z "${BFAHOME}" ]; then echo "\$BFAHOME not set. Did you source bfa/bin/env ?" >&2; exit 1; fi
source ${BFAHOME}/bin/libbfa.sh || exit 1

contract="TimeStampAuthority"
contract=${BFANETWORKDIR}/contracts/${contract}
contract=$( realpath "${contract}"      )
test    -r "${contract}"
basecontract=$( basename "${contract}"      )
test    -n "${basecontract}"
abi=$(		cat ${BFANETWORKDIR}/contracts/${basecontract}/abi         )
test    -n "${abi}"
hashes=
sum=$( echo -n "$1" | sha256sum | cut -c -64 )
echo $sum
hashes="web3.toDecimal(\"0x$sum\")"
echo $hashes
js=$(           mktemp                      )
cleanup "$js"
cat > $js <<EOT
var mycontract  = eth.contract(${abi})
var thecontract = mycontract.at("${basecontract}")
console.log( thecontract.get.call( [${hashes}], {from: eth.accounts[0], gas: 1000000} ) )
EOT
out=$(         mktemp                       )
cleanup "$out"
geth_exec_file "${js}" > ${out}
if [ ` wc -l < ${out} ` = 2 -a ` tail -1 < ${out} ` = "true" ]
then
    block=` head -1 < $out `
    if [ "${block}" -gt "0" ]
    then
    echo "Checksum first seen in block ${block}"
    else
    echo "The checksum has not been stored in the smart contract yet."
        exit 1
    fi
else
    (
        cat ${js}
        echo
        echo ' ***'
        echo
        cat ${out}
    ) >&2
fi
