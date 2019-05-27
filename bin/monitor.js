#!/usr/bin/node
// vim:syntax:filetype=javascript:ai:sm
// vim:expandtab:backspace=indent,eol,start:softtabstop=4

"use strict"

const   Libbfa                  =   require( process.env.BFAHOME + '/bin/libbfa.js');
var     bfa                     =   new Libbfa();
var     web3                    =   bfa.newweb3();
var     lastUnlock              =   0;

function readPeersCache()
{
    if ( ! bfa.fs.existsSync(  bfa.networkdir + '/peers.cache' ) )
        return [];
    var     data                =   bfa.fs.readFileSync( bfa.networkdir + '/peers.cache' ).toString();
    if ( data.length > 0 )
        var     p               =   data.split(/\r?\n/);
    // for some odd reason, I keep seeing empty entries
    for ( var i = p.length; i > 0; i-- )
        if ( p[i] == '' )
            p.splice(i,1);
    return p;
}

function writePeersCache( peers )
{
    // max 100 entries, FIFO
    if (peers.length > 100)
        peers.splice( 0, peers.length - 100 );
    // peers.cache is a list of peers we have connected out to in the past.
    bfa.fs.writeFileSync(
        bfa.networkdir + '/peers.cache',
        peers.join("\n") + "\n",
        { mode: 0o644 }
    );
}

function writeStatus( peers )
{
    // write network/status
    bfa.fs.writeFileSync(
        bfa.networkdir + '/status', 
            "UTC: " + new Date().toUTCString() + "\n"
            + "BFA peers: " + peers.length + "\n"
            + peers.sort().join("\n") + "\n",
        { mode: 0o644 }
    );
}

function    parsenode( node )
{
    if ( !node || !node.protocols || typeof node.protocols.eth != 'object' )
        return;
    if ( ! node.network )
        return { info: "<"+node.id+">" };
    var     n                   =   {};
    if ( typeof node.network.inbound == 'boolean' )
	n.dir	                = 	node.network.inbound ? "in" : "out";
    if ( typeof node.enode == 'string' )
        n.info                  =   node.enode;
    else
    {
        if ( node.id )
            n.info              +=  "<" + node.id + ">";
        if ( node.network.remoteAddress )
        {
            if ( n.info )
                n.info          +=  "@";
            n.info              +=  node.network.remoteAddress;
        }
    }
    return n;
}

function gotAdminPeers( nodelist )
{
    var     nowpeers            =   [];
    var     peerscache          =   readPeersCache();
    var     outpeers            =   [];
    var     currentnodes        =   [];

    // The nodelist also contains peers which are not yet validated
    // if they even belong to this network. Parsenode returns an
    // object or nothing, based on our criteria
    nodelist.forEach(
        function(node) {
            var n = parsenode(node);
            if ( n )
                currentnodes.push( n );
        }
    );
    currentnodes.forEach(
        function(n) {
            // Add to list of nowpeers (for stats file)
            nowpeers.push( "peer " + ( n.dir ? n.dir : '') + ": " + n.info );
            // See if this node reported by geth is already a known peers
            // from our peers.cache
            if (( peerscache.indexOf( n.info ) == -1 ) && ( n.dir == 'out' ))
                outpeers.push( n.info );
        }
    );
    writeStatus( nowpeers );
    writePeersCache( peerscache.concat(outpeers) );
    // Try to connect to a random node if we have very few peers
    if ( nowpeers.length < 5 )
    {
        var     candidatenew    =   [];
        // find candidate nodes which we can connect to
        currentnodes.forEach(
            function(n) {
                if ( peerscache.indexOf( n.info ) == -1 )
                    candidatenew.push( n.info );
            }
        );
        if ( candidatenew.length > 0 )
        {
            var     i           =   Math.floor( Math.random() * candidatenew.length );
            var     enode       =   candidatenew[i];
            console.log(
                "We have "
                + nowpeers.length
                + " peer" + ( nowpeers.length==1 ? '' : 's' )
                + ", so will try to connect to "
                + enode
            );
            web3.bfa.admin.addPeer( enode );
        }
    }
}

function    peerlist()
{
    web3.bfa.admin.peers( gotAdminPeers );
}

// Function to determine if our defaultAccount is allowed to seal/mine.
// It will adjust the behaviour accordingly, i.e. stop or start mining.
function    mayseal()
{
    var me          =   web3.eth.defaultAccount;
    if ( undefined == me )
    {
        // Failed to get default account information.
        me	    =	'xxxx'
    }
    me              =   me.toLowerCase();
    web3.eth.isMining().
    then(
        // returns a boolean whether or not we are currently mining/sealing.
        function( isMining )
        {
            // Get a list of clique.getSigners, so we can see if we are
            // in the list of authorized sealers.
            web3.bfa.clique.getSigners(
                function gotListOfSealers(x)
                {
                    var lcsealers   =   x.map( name => name.toLowerCase() );
                    var isSigner    =   (lcsealers.indexOf(me) > -1);
                    if ( isSigner )
                    {
                        if ( ! isMining )
                        {
                            console.log( 'Started to seal.' );
                            web3.bfa.miner.start();
                        }
                    }
                    else
                    {
                        if ( isMining )
                        {
                            console.log( 'I was trying to seal, but am not authorized. Stopped trying.' );
                            web3.bfa.miner.stop();
                        }
                    }
                }
            );
        },
        function failedToGetIsMiningBool(x)
        {
            // Probably geth is not running.
            throw new Error(x);
        }
    );
}

function    unlock()
{
    if ( lastUnlock + 600 > Date.now() / 1000 )
        return;
    web3.bfa.personal.listWallets(
        function pushone(x)
        {
            var     i           =   x.length;
            var     wallets     =   new Array();
            while ( i-- > 0 )
                if ( x[i].status == "Locked" )
                    wallets.push( x[i] );
            i                   =   wallets.length;
            if ( i == 0 )
                return;
            var     promises    =   new Array();
            while ( i-- > 0 )
            {
                var     j       =   wallets[i].accounts.length;
                while ( j-- > 0 )
                {
                    var addr    =   wallets[i].accounts[j].address;
                    var promise =
                        web3.eth.personal.unlockAccount( addr, "", 0 )
                        .catch( error => { } );
                    promises.push( promise );
                }
            }
            lastUnlock = Date.now() / 1000;
        }
    );
}

function    timer()
{
    peerlist();
    mayseal();
    unlock();
}

setTimeout(  timer,      5 * 1000   );
setInterval( timer,     60 * 1000   );
