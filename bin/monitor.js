#!/usr/bin/node
// vim:syntax:filetype=javascript:ai:sm
// vim:expandtab:backspace=indent,eol,start:softtabstop=4

"use strict"

const   Libbfa      =   require( process.env.BFAHOME + '/bin/libbfa.js');
var     bfa         =   new Libbfa();
var     web3        =   bfa.newweb3();
var     lastUnlock  =   0;

function    peerlist()
{
    web3.eth.bfaAdminpeers().then(
        function gotAdminPeers( nodelist ) {
            var         now                 =   new Date();
            var         nowpeers            =   [];
            var         peers               =   [];
            var         newpeers            =   [];
            if ( bfa.fs.existsSync(  bfa.networkdir + '/peers.cache' ) )
            {
                var     data        =   bfa.fs.readFileSync( bfa.networkdir + '/peers.cache' ).toString();
                if ( data.length > 0 )
                    peers           =   data.split(/\r?\n/);
                var     i           =   peers.length;
                // for some odd reason, I keep seeing empty entries
                while ( i-- > 0 )
                    if ( peers[i] == '' )
                        peers.splice(i,1);
            }
            nodelist.forEach(
                function(node) {
                    if ( 'object' == typeof(node.protocols.eth) )
                    {
                        // default info - likely to get overwritten.
                        var     info        =   "<" + node.id + ">";
                        var     dir         =   "";
                        if ( undefined != node.network )
                        {
                            if ( 'boolean' == typeof(node.network.inbound) )
                            {
                                if ( node.network.inbound )
                                    dir     =   "in";
                                else
                                    dir     =   "out";
                            }
                            if ( 'string' == typeof(node.enode) )
                            {
                                info        =   node.enode;
                                if (peers.indexOf( node.enode ) == -1 && dir == "out" )
                                    newpeers.push( node.enode );
                            }
                            else
                            {
                                info        =   "";
                                if ( undefined != node.id )
                                    info    +=  "<" + node.id + ">";
                                if ( undefined != node.network.remoteAddress )
                                {
                                    if ( info != "" )
                                        info+=  "@";
                                    info    +=  node.network.remoteAddress;
                                }
                            }
                        }
                        nowpeers.push( "peer " + dir + ": " + info );
                    }
                }
            );
            // write network/status
            bfa.fs.writeFileSync(
                bfa.networkdir + '/status', 
                "UTC: " + now.toUTCString() + "\n"
                    + "BFA peers: " + nowpeers.length + "\n"
                    + nowpeers.sort().join("\n") + "\n",
                { mode: 0o644 }
            );
            // Try to connect to a random node if we have very few peers
            if ( nowpeers.length < 5 && peers.length > 0 )
            {
                var     i       =   Math.floor( Math.random() * peers.length );
                var     enode   =   peers[i];
                console.log(
                    "We have "
                    + nowpeers.length
                    + " peer" + ( nowpeers.length==1 ? '' : 's' ) + ", so will try to connect to "
                    + enode
                );
                web3.eth.bfaAdminaddPeer( enode );
            }
            // write network/peers.cache
            // peers.cache is a list of peers we have connected out to in the past.
            peers               =   peers.concat( newpeers );
            if (peers.length > 100)
                peers.splice( 0, peers.length - 100 );
            bfa.fs.writeFileSync(
                bfa.networkdir + '/peers.cache',
                peers.join("\n") + "\n",
                { mode: 0o644 }
            );
        },
        function failedToGetAdminPeers(x)
        {
            // ignore connection problems?
        }
    );
}

// Function to determine if our defaultAccount is allowed to seal/mine.
// It will adjust the behaviour accordingly, i.e. stop or start mining.
function    mayseal()
{
    var me          =   web3.eth.defaultAccount;
    if ( undefined == me )
    {
        console.log( "Failed to get default account information." );
        return;
    }
    me              =   me.toLowerCase();
    web3.eth.isMining().
    then(
        // returns a boolean whether or not we are currently mining/sealing.
        function( isMining )
        {
            // Get a list of clique.getSigners, so we can see if we are
            // in the list of authorized sealers.
            web3.eth.bfaGetSigners()
            .then(
                function gotListOfSealers(x)
                {
                    var lcsealers   =   x.map( name => name.toLowerCase() );
                    var isSigner    =   (lcsealers.indexOf(me) > -1);
                    if ( isSigner )
                    {
                        if ( ! isMining )
                        {
                            console.log( 'Started to seal.' );
                            web3.eth.bfaMinerstart();
                        }
                    }
                    else
                    {
                        if ( isMining )
                        {
                            console.log( 'I was trying to seal, but am not authorized. Stopped trying.' );
                            web3.eth.bfaMinerstop();
                        }
                    }
                },
                function failedToGetListOfSealers(x)
                {
                    console.log(x);
                }
            );
        },
        function failedToGetIsMiningBool(x)
        {
            // Probably geth is not running.
            //console.log(x);
        }
    );
}

function    unlock()
{
    if ( lastUnlock + 600 > Date.now() / 1000 )
        return;
    web3.eth.personal.bfalistWallets()
    .then(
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
        ,
        function err(x)
        {
            // we don't care?
        }
    )
}

function    timer()
{
    peerlist();
    mayseal();
    unlock();
}

setTimeout(  timer,      5 * 1000   );
setInterval( timer,     60 * 1000   );
