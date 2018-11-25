#!/usr/bin/node
// vim:syntax:filetype=javascript:ai:sm
// vim:expandtab:backspace=indent,eol,start:softtabstop=4

"use strict"

const   Libbfa      =   require( process.env.BFAHOME + '/bin/libbfa.js');
var     bfa         =   new Libbfa();
var     web3        =   bfa.newweb3();
var     now;

function    monitor()
{
    web3.eth.bfaAdminpeers().then(
        function gotAdminPeers( nodelist ) {
            var         peers           =   [];
            nodelist.forEach(
                function(node) {
                    if ( typeof(node.protocols.eth) == 'object' )
                    {   
                        var     dir     =   "out";
                        if ( node.network.inbound )
                            dir         =   "in";
                        peers.push( "peer "+dir+": "+node.enode );
                    }
                }
            );
            bfa.fs.writeFileSync(
                bfa.networkdir + '/status', 
                "UTC: " + now.toUTCString() + "\n"
                    + "BFA peers: " + peers.length + "\n"
                    + peers.sort().join("\n") + "\n",
                { mode: 0o644 }
            );
        },
        function failedToGetAdminPeers(x)
        {
            console.log( x );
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
            console.log(x);
        }
    );
}

function    timer()
{
    now             =   new Date();
    monitor();
    mayseal();
}

setInterval( timer, 60 * 1000 );
