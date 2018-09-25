// 20180724 Robert Martin-Legene <robert@nic.ar>

module.exports = class Libbfa
{
    constructor() {
        this.fs                     =   require('fs');
        this.Web3                   =   require('web3');
        this._account();
    }

    fatal( txt )
    {
        console.log( txt );
        process.exit( 1 );
    }

    _home()
    {
        if ( this.home != undefined )
            return;
        if ( process.env.BFAHOME == undefined )
            fatal( "$BFAHOME not set. Did you source bfa/bin/env ?" );
        this.home                   =   process.env.BFAHOME;
    }

    _getnetworkid()
    {
        if ( this.networkid != undefined )
            return;
        this._home();
        if ( process.env.BFANETWORKID == undefined )
        {
            var     netw            =   new Array();
            this.fs.readdirSync( this.home ).forEach( function(file){
                if ( file.startWith('network') )
                    netw.push( 0 + file.substring(7) );
            });
            if ( netw.length == 0 )
                fatal( "Can't determine your network ID." );
            netw.sort();
            process.env.BFANETWORKID=
            this.networkid          =   netw[0];
        }
        else
            this.networkid          =   process.env.BFANETWORKID;
    }

    _networkdir()
    {
        if ( this.networkdir != undefined )
            return;
        this._getnetworkid();
        if ( process.env.BFANETWORKDIR == undefined )
            process.env.BFANETWORKDIR   =
                this.networkdir     =   process.env.BFAHOME + '/network' + process.env.BFANETWORKID;
        else
            this.networkdir         =   process.env.BFANETWORKDIR;
    }

    _nodedir()
    {
        if ( this.nodedir != undefined )
            return;
        this._networkdir();
        if ( this.networkdir == undefined )
            return;
        if ( process.env.BFANODEDIR == undefined )
        {
            var     dirs            =   new Array();
            //var     fs              =   this.fs;
            var     nwdir           =   this.networkdir;
            this.fs.readdirSync( this.networkdir ).forEach(
                function findnodedirs(f1) {
                    var name1       =   [nwdir,f1].join('/');
                    var fs          =   require('fs');
                    if ( fs.statSync( name1 ).isDirectory() )
                    {
                        fs.readdirSync( name1 ).forEach(
                            function lookforkeystores(f2) {
                                var name2   =   [nwdir,f1,f2].join('/');
                                if (f2 == "keystore" && fs.statSync( name2 ).isDirectory() )
                                {
                                    dirs.push( name1 );
                                }
                            }
                        )
                    }
                }
            );
            if ( dirs.length == 0 )
                return;
            dirs.sort();
            process.env.BFANODEDIR  =
                this.nodedir        =   dirs[0];
        }
        else
            this.nodedir            =   process.env.BFANODEDIR;
        this.netport                =   Number.parseInt( this.fs.readFileSync( this.nodedir + '/netport' ) );
        this.rpcport                =   Number.parseInt( this.fs.readFileSync( this.nodedir + '/rpcport' ) );
    }

    _account()
    {
        this._nodedir();
        if ( this.acct != undefined )
            return;
        if ( process.env.BFANODEDIR == undefined )
            return;
        var     files               =   new Array();
        this.fs.readdirSync( process.env.BFANODEDIR + '/keystore' ).forEach( function(filename) {
            if ( filename.includes('--') )
                files.push( filename );
        });
        // found none?
        if ( files.length == 0 )
            return;
        files.sort();
        this.account                =   '0x' + files[0].replace( /^.*--/, '' );
    }

    contract(w3, name)
    {
        this._networkdir();
        var     contractdir         =   [ this.networkdir, 'contracts', name ].join('/');
        var     contractaddress     =   this.fs.realpathSync( contractdir ).replace(/^.*\//, '');
        if ( contractaddress == undefined )
            return;
        var     abistr              =   this.fs.readFileSync( contractdir + '/abi' ).toString();
        if ( abistr == undefined )
            return;
        var     abi                 =   JSON.parse( abistr );
        if ( abi == undefined )
            return;
        var     c                   =   new w3.eth.Contract( abi, contractaddress );
        c.abi                       =   abi;
        c.contractaddress           =   contractaddress;
        return c;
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
}
