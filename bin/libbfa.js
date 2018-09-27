// 20180724 Robert Martin-Legene <robert@nic.ar>

module.exports = class Libbfa
{
    constructor() {
        this.fs                     =   require('fs');
        this.Web3                   =   require('web3');
        //
        // BFAHOME
        if ( undefined == process.env.BFAHOME )
            fatal( "$BFAHOME not set. Did you source bfa/bin/env ?" );
        // BFANETWORKID
        if ( undefined == process.env.BFANETWORKID )
            process.env.BFANETWORKID=   47525974938;
        // BFANETWORKDIR
        if ( undefined == process.env.BFANETWORKDIR )
            process.env.BFANETWORKDIR = process.env.BFAHOME + '/network';
        // BFANODEDIR
        if ( undefined == process.env.BFANODEDIR )
            process.env.BFANODEDIR  =   this.networkdir + "/node";
        // ACCOUNT
        if ( undefined == process.env.BFAACCOUNT )
        {
            var     files               =   new Array();
            this.fs.readdirSync( process.env.BFANODEDIR + '/keystore' ).forEach( function(filename) {
                if ( filename.includes('--') )
                    files.push( filename );
            });
            // found none?
            if ( files.length == 0 )
                fatal( "Found no accounts in your keystore." );
            files.sort();
            process.env.BFAACCOUNT  =   '0x' + files[0].replace( /^.*--/, '' );
        }
        //
        this.home                   =   process.env.BFAHOME;
        this.networkid              =   process.env.BFANETWORKID;
        this.networkdir             =   process.env.BFANETWORKDIR;
        this.nodedir                =   process.env.BFANODEDIR;
        this.netport                =   Number.parseInt( this.setfromfile( this.nodedir+'/netport', 30303 );
        this.rpcport                =   Number.parseInt( this.setfromfile( this.nodedir+'/rpcport',  8545 );
        this.account                =   process.env.BFAACCOUNT;
    }

    contract(w3, name)
    {
        this._networkdir();
        var     contractdir         =   [ this.networkdir, 'contracts', name ].join('/');
        var     contractaddress     =   this.fs.realpathSync( contractdir ).replace(/^.*\//, '');
        if ( undefined == contractaddress )
            return;
        var     abistr              =   this.fs.readFileSync( contractdir + '/abi' ).toString();
        if ( undefined == abistr )
            return;
        var     abi                 =   JSON.parse( abistr );
        if ( undefined == abi )
            return;
        var     c                   =   new w3.eth.Contract( abi, contractaddress );
        c.abi                       =   abi;
        c.contractaddress           =   contractaddress;
        return  c;
    }

    fatal( txt )
    {
        console.log( txt );
        process.exit( 1 );
    }

    newweb3()
    {
        this._nodedir();
        var     provider            =   'http://127.0.0.1:' + this.rpcport;
        var     w3                  =   new this.Web3( provider );
        w3.eth.extend({
            //property: 'bfaclique',
            methods: [{
                name: 'getSigners',
                call: 'clique_getSigners',
                params: 0
            }]
        });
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
        if ( this.fs.statSync( filename ).isFile() )
            return this.fs.readFileSync( filename );
        return defval;
    }
}
