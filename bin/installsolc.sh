#!/bin/bash

trap "exit 1" ERR
set -x

test -d ~/new || mkdir ~/new
cd ~/new
if [ -d "solidity" ]
then
    cd solidity
    git pull
else
    git clone --recursive https://github.com/ethereum/solidity.git
    cd solidity
fi

scripts/install_deps.sh 

mkdir -p build 
cd build
cmake ..
make solc
install --owner=bfa --target-directory=$( echo ~bfa )/bin solc/solc
