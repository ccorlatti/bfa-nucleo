// 20180724 Robert Martin-Legene <robert@nic.ar>

"use strict"

module.exports = class Libbfa
{
    constructor() {
        this.fs                         =   require('fs');
        this.Web3                       =   require('web3');
        //
        // BFAHOME
        if ( undefined == process.env.BFAHOME )
            fatal( "$BFAHOME not set. Did you source bfa/bin/env ?" );
        // BFANETWORKID
        this.home                       =   process.env.BFAHOME;
        if ( undefined == process.env.BFANETWORKID )
            process.env.BFANETWORKID    =   47525974938;
        this.networkid                  =   process.env.BFANETWORKID;
        // BFANETWORKDIR
        if ( undefined == process.env.BFANETWORKDIR )
            process.env.BFANETWORKDIR   =   process.env.BFAHOME + '/network';
        this.networkdir                 =   process.env.BFANETWORKDIR;
        // BFANODEDIR
        if ( undefined == process.env.BFANODEDIR )
            process.env.BFANODEDIR      =   this.networkdir + "/node";
        this.nodedir                    =   process.env.BFANODEDIR;
        // ACCOUNT
        if ( undefined == process.env.BFAACCOUNT )
        {
            var     files               =   new Array();
            if ( this.fs.existsSync( process.env.BFANODEDIR + '/keystore' ) )
            {
                this.fs.readdirSync(   process.env.BFANODEDIR + '/keystore' ).forEach( function(filename) {
                    if ( filename.includes('--') )
                        files.push( filename );
                });
            }
            // found none?
            if ( files.length > 0 )
            {
                files.sort();
                process.env.BFAACCOUNT  =   '0x' + files[0].replace( /^.*--/, '' );
            }
        }
        //
        this.netport                    =   Number.parseInt( this.setfromfile( this.nodedir+'/netport', 30303 ));
        this.rpcport                    =   Number.parseInt( this.setfromfile( this.nodedir+'/rpcport',  8545 ));
        this.account                    =   process.env.BFAACCOUNT;
    }

    contract(w3, name)
    {
        var     contractdir             =   [ this.networkdir, 'contracts', name ].join('/');
        if ( ! this.fs.existsSync( contractdir ) )
	    this.fatal( 'The directory containing this contract ("' + contractdir + '") does not exist.' );
        var     contractaddress         =   this.fs.realpathSync( contractdir ).replace(/^.*\//, '');
        if ( undefined == contractaddress )
	    this.fatal( 'Contract address for "' + name + '" not found.' );
        var     abistr                  =   this.fs.readFileSync( contractdir + '/abi' ).toString();
        if ( undefined == abistr )
	    this.fatal( 'ABI for contract "' + name + '" not found' );
        var     abi                     =   JSON.parse( abistr );
        if ( undefined == abi )
	    this.fatal( 'Failed to convert ABI for contract "' + name + '" into JSON.' );
        var     c                       =   new w3.eth.Contract( abi, contractaddress );
        c.abi                           =   abi;
        c.contractaddress               =   contractaddress;
        return  c;
    }

    fatal( txt )
    {
        console.log( txt );
        process.exit( 1 );
    }

    newweb3()
    {
        var     provider                =   'http://127.0.0.1:' + this.rpcport;
        var     w3                      =   new this.Web3( provider );
        w3.eth.extend({
            //property: 'bfaclique',
            methods: [{
                name: 'bfaGetSigners',
                call: 'clique_getSigners',
                params: 0
            }]
        });
        w3.eth.extend({
            methods: [{
                name: 'bfaMinerstart',
                call: 'miner_start',
                params: 0
            }]
        });
        w3.eth.extend({
            methods: [{
                name: 'bfaMinerstop',
                call: 'miner_stop',
                params: 0
            }]
        });
        w3.eth.extend({
            methods: [{
                name: 'bfaAdminpeers',
                call: 'admin_peers',
                params: 0
            }]
        });
        w3.eth.extend({
            methods: [{
                name: 'bfaAdminaddPeer',
                call: 'admin_addPeer',
                params: 1
            }]
        });
        w3.eth.personal.extend({
            methods: [{
                name:   'bfalistWallets',
                call:   'personal_listWallets',
                params: 0
            }]
        });
        if ( undefined != process.env.BFAACCOUNT ) {
            w3.eth.defaultAccount  =   this.account;
        }
        return w3;
    }
    isNumeric(n) {
        return !isNaN(parseFloat(n)) && isFinite(n);
    }

    isAddr(n) {
        return n.length == 42 && n.substring(0,2) == "0x";
    }

    setfromfile( filename, defval )
    {
        if ( this.fs.existsSync( filename ) )
            return this.fs.readFileSync( filename );
        return defval;
    }
}
