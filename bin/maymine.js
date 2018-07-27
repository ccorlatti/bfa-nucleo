var signer
signer = (clique.getSigners().indexOf(eth.accounts[0]) > -1)
if (signer) miner.start() else miner.stop()
console.log( signer )
