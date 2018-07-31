# Blockchain Federal Argentina
## TEST NETWORK

1. Install geth
   - For Debian read doc/compiling-geth-on-debian.txt
   - For Ubuntu read doc/installing-geth-on-ubuntu.txt
2. `sudo apt install jq ncurses-bin`
3. `git clone https://github.com/rlegene/bfa.git`
4. `source ${HOME}/bfa/bin`
   - You can include this line in your .bash_profile if you want.
   - It is perfectly safe to source it multiple times.
5. run `start.sh`
6. create your contract (there is already one deployed, so do not confuse the two)
7. Type lines of text into `tsa-insert.sh` (end with ctrl-D)
   - `tsa-verify.sh "<yourtexthere>"`
     - If the text can not be found, it is because your insert transaction still isn't in the blockchain. Wait a bit and try again.
11. Try the basic `explorer.sh`
12. consider this crontab: @reboot bfa/network5445/start.sh
13. Try out walker.pl

## start.sh
requires: **geth**

Starts a node on the 5445 BFA test net. Creates a genesis.json if you don't have one already.
One is already included in this package, which will allow you to connect to the existing BFA testnet.

## create.contract
requires: **geth**, **solc**, **jq**

Compiles and deploys a contract to the blockchain. A local "node1" must already be running.

Argument 1 is the contract to compile.

Example: `create.contract src/contract.TimestampDocument.sol`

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

The initial Timestamp service.

## src/contract.TimeStampAuthority.sol

Simpler TSA.

## walker.pl
requires: **geth**, **perl**, __(libjson-perl)__
