# Blockchain Federal Argentina
## TEST NETWORK

1. Install geth
1.1. For Debian read doc/compiling-geth-on-debian.txt
1.2. For Ubuntu read doc/installing-geth-on-ubuntu.txt
2. `sudo apt install jq ncurses-bin`
3. `mkdir ~/bfa`
4. `PATH=${PATH}:${HOME}/bfa/bin`
5. geth --password /dev/null --datadir $BFANETWORKDIR/node1 account new
6. geth --datadir $BFANETWORKDIR/node1 init $BFAHOME/src/genesis.json
7. run `start.sh`
8. create your contract (there is already one deployed, so do not confuse the two)
9. `insert.sh "I'm doing great today."`
10. wait a bit - if you are lucky 15 seconds only
11. `verify.sh "Hi there"`
12. `verify.sh "I'm doing great today."`
13. Try the basic `explorer.sh`
14. consider this crontab: @reboot bfa/network5445/start.sh
15. Try out walker.pl

## start.sh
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

## walker.pl
requires: **geth**, **perl**, __(libjson-perl)__
