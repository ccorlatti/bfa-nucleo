# Blockchain Federal Argentina

## Website: https://www.bfa.ar/
## Repo: https://gitlab.bfa.ar/blockchain/nucleo.git

This guide should work on Debian derived systems. Tested on *Debian* and *Ubuntu Server* with no GUI to be installed in either.

1. Install `git`
   - as root: `apt install git`
2. Clone the official BFA repository
   - `git clone https://gitlab.bfa.ar/blockchain/nucleo.git bfa`
3. Run the installation script. This will change settings on your system. If you are worried (you should be?), then you could run this step by step manually.
   - as root: `bfa/bin/installbfa.sh`  
   You will see a lot of warnings when installing web3. This seems to be "normal". Ignoring those errors seems not to cause problems.
4. Switch to user `bfa`
   - as root: `su - bfa`
5. Start synchronizing. Synchronizing can take a while. (This script is automatically run at system restart.)
   - as bfa: `start.sh`
7. Monitor the logs with `bfalog.sh`. Press CTRL-C at any time to stop the `tail -f`.
8. Change your node's settings with `admin.sh syncmode`
   - Do this before you have synced too much in the step before, as it might remove all your downloaded chain data and restart synchronizing the chain.
9. Wait for it to finish synchronizing.
10. Run `maymine.sh` to update your configuration (detects if you are allowed to seal/mine or not). You can run this as often as you wish. If you try to mine/seal but is not allowed, your log will show errors (but no harm done).
11. Simple super basic tools (more actual proof of concepts, to inspire programmers):
    - `explorer.sh` : It follows "latest" by default, but you can specify a block number as argument, e.g. `explorer.sh 0` to see genesis (block 0).
    - `walker.pl` : Also takes a blocknumber to start from. Keeps waiting for new blocks.

There are other "interesting" programs in the bin/ and src/ directories, but for developers, probably the `dev` branch is more interesting.

## start.sh

Starts a node for you on the BFA Ethereum net.

## attach.sh

Connects you to the CLI of your running local geth (fails if it is not already running).

## compile.and.deploy.contract

Compiles and deploys a contract to the blockchain. A local account must already have ether to pay for the tx.

Argument 1 is the filename of the contract to compile.

Example: `compile.and.deploy.contract src/TimestampAuthority.sol`

## explorer.sh

Simple script to look at blocks

## walker.pl

Shows one line per block being sealed in the network, then waits for the next block.

## rewind.sh

If your local node seems stuck and still connected, then you can try
this tool, and it'll back up a few blocks on the chain and try to catch
up from there. It really shouldn't happen, but it was seen a few times
when there were few sealers, that some nodes could get stuck on a side
fork.

## log.sh

Takes stdin and rotates it over a limited number of log files. We pipe
the output from `geth` into `log.sh`, so we still can read the log.

## sendether.sh

If you wish to give someone Ether, this script might be useful.

## MasterDistiller.js

Manages a deployed Distiller contract. It'll show registered users and their
set "allowance".

## sealeradd.sh / sealerrem.sh

When a sealer operator votes to promote or demote a sealer, this script
does most of the typing. Takes a single argument, being the account number
of the sealer which is being voted for.

## monitor.sh

This is being run every minute from `cron.sh`. It will update a file
in `network/status` showing very basic network information.
