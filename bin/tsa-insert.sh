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
while read -p :
do
    sum=$( echo -n "$REPLY" | sha256sum | cut -c -64 )
    echo $sum
    hashes="$hashes,web3.toDecimal(\"0x$sum\")"
done
hashes="${hashes:1}"
echo $hashes
js=$(           mktemp                      )
cleanup "$js"
cat > $js <<EOT
var mycontract  = eth.contract(${abi})
var thecontract = mycontract.at("${basecontract}")
console.log( thecontract.put.sendTransaction( [${hashes}], {from: eth.accounts[0], gas: 1000000} ) )
EOT
out=$(         mktemp                       )
cleanup "$out"
geth_exec_file "${js}" > ${out}
if [ ` wc -l < ${out} ` = 2 -a ` tail -1 < ${out} ` = "true" ]
then
    trans=` head -1 < ${out} `
    echo "Sent checksum(s) in transaction ${trans}."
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
