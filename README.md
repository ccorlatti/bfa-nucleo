# Blockchain Federal Argentina
## TEST NETWORK

1. Install Ubuntu
2. `sudo apt install software-properties-common`
3. `sudo add-apt-repository -y ppa:ethereum/ethereum`
4. `sudo apt update`
5. `sudo apt install ethereum solc jq ncurses-bin`
6. `mkdir ~/bfa`
7. `PATH=${PATH}:${HOME}/bfa/bin`
8. run `start.sh`
9. create your contract (there is already one deployed, so **do not** confuse the two)
10. `insert.sh "I'm doing great today."`
11. wait for next block to be sealed/mined: `sleep 15`
12. `verify.sh "Hi there"`
13. `verify.sh "I'm doing great today."`
14. Try the basic `explorer.sh`
15. consider this crontab: @reboot bfa/network5445/start.sh

## network5445/start.sh
requires: **geth**

Starts a node on the 5445 BFA test net. Creates a genesis.json if you don't have one already.
One is already included in this package, which will allow you to connect to the existing BFA testnet.

## create.contract
requires: **geth**, **solc**, **jq**

Compiles and deploys a contract to the blockchain. A local "node1" must already be running.

Argument 1 is the contract to compile.

Example: `./create.contract src/contract.TimestampDocument.sol`

## insert.sh
requires: **geth**

Inserts the checksum of a text into the compiled contract.

## verify.sh
requires: **geth**

Returns the first blocknumber where the SHA256 checksum of a document was seen (0 for no match).

## explorer.sh
requires: **curl**, **jq**, **tput** _(ncurses-bin)_

Simple script to look at blocks

## src/contract.TimestampDocument.sol

The initial Timestamp service. Could be made better.
