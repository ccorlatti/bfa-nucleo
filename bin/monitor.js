#!/usr/bin/node
// vim:syntax:filetype=javascript:ai:sm
// vim:expandtab:backspace=indent,eol,start:softtabstop=4

"use strict"

const   Libbfa      =   require( process.env.BFAHOME + '/bin/libbfa.js');

function    monitor()
{
    var bfa         =   new Libbfa();
    var web3        =   bfa.newweb3();
    var now         =   new Date();
    //console.log(web3.eth);
    web3.eth.adminpeers().then(
        function(nodelist) {
            var         peers   =   [];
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
        function(x)
        {
            console.log( x );
            process.exit(1)
        }
    );
}

monitor();
