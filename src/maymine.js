// vim:syntax:filetype=javascript:ai:sm
// vim:expandtab:backspace=indent,eol,start:softtabstop=4

var signer
signer = (clique.getSigners().indexOf(eth.accounts[0]) > -1)
if (signer)
    miner.start()
else
    miner.stop()
signer
