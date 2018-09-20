# Blockchain Federal Argentina

## Website: https://www.bfa.ar/
## Repo: https://gitlab.bfa.ar/blockchain/nucleo.git

1. Install geth
   - For Debian read doc/compiling-geth-on-debian.txt
   - For Ubuntu read doc/installing-geth-on-ubuntu.txt
2. Install packages:
   - `sudo apt-key adv --keyserver keyserver.ubuntu.com --recv 68576280`
   - `sudo apt-add-repository "deb https://deb.nodesource.com/node_7.x $(lsb_release -sc) main"`
   - `sudo apt-get update`
   - `sudo apt install jq ncurses-bin curl`
   - `sudo apt-get install nodejs`
   - `npm init -y`
   - `npm install web3`
3. Install the BFA software:
   - `git clone https://gitlab.bfa.ar/blockchain/nucleo.git`
4. `source ${HOME}/bfa/bin/env`
   - You can include this line in your .bash_profile if you want. It is perfectly safe to source it multiple times.
   - `echo 'source ${HOME}/bfa/bin' > ~/.bashrc`
5. Add crontab to start on system reboot (if you are running a sealer you MUST do this):
   - `crontab -l 2>/dev/null | (grep -v bfa/bin/cron ; echo '@reboot bfa/bin/cron.sh') | crontab -`
6. run `start.sh`. This will start synchronizing and takes some time. This is normally done from cron on system restart.
7. Monitor the logs with `bfalog.sh`. Press CTRL-C at any time to stop the `tail -f`.
7. Change your node's settings with `syncmode.sh`
   - Do this before you have synced too much in the step before, as it might remove all your downloaded chain data and restart synchronizing the chain.
8. Wait for it to finish synchronizing.
9. Run `maymine.sh` to update your configuration (detects if you are allowed to seal/mine or not). You can run this as often as you wish. If you try to mine/seal but is not allowed, your log will show errors (but no harm done).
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
