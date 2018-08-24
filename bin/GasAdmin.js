#!/usr/bin/node

var     port        =   14349;      // cloud
port                =   16437;      // bc
const   networkdir  =   'network5445';
const   readline    =   require('readline');
const   rl          =   readline.createInterface( { input: process.stdin, output: process.stdout } );
const   Web3        =   require('web3');
const   fs          =   require('fs');
const   Personal    =   require('web3-eth-personal');
var     web3;
var     GasWell;
var     from;
var     contractbalance;
var     contractaddr;

function    fatal( txt )
{
    console.log( txt );
    process.exit( 1 );
}

function    init()
{
    if ( process.env.BFAHOME == undefined )
        fatal( "$BFAHOME not set. Did you source bfa/bin/env ?" );
    web3            =   new Web3( "http://127.0.0.1:"+port );
    //accounts      =   new Accounts( web3 );
    var     abi     =   "";
    contractaddr    =   fs.realpathSync([ process.env.BFAHOME, networkdir, 'contracts', 'GasWell' ].join('/'));
    if ( contractaddr == undefined )
        fatal( "I can't seem to find the contract directory containing the Gas Well's ABI" );
    contractaddr    =   contractaddr.replace(/^.*\//, '');
    var     abipath =   [ process.env.BFAHOME, networkdir, 'contracts', contractaddr, 'abi' ].join('/');
    var     abifile =   fs.createReadStream( abipath )
        .on('readable', ()          => {
            var     data;
            while (data = abifile.read())
                abi     +=  data;
            })
        .on('end',     ()           =>  {
            GasWell     =   new web3.eth.Contract( JSON.parse(abi), contractaddr );
            web3.eth.getBalance( contractaddr ).then( function(v){contractbalance=v} );
            getlist();
            })
        ;
    getAccount();
}

function    isNumeric(n) {
    return !isNaN(parseFloat(n)) && isFinite(n);
}

function    isAddr(n) {
    return n.length == 42 && n.substring(0,2) == "0x";
}


function    getAccount()
{
    var personal        =   new Personal( web3 );
    personal.getAccounts().then(
        function gotPersonalAccounts(obj) {
            console.log("Setting default account to "+ obj[0]);
            from        =   obj[0];
            web3.eth.defaultAccount = obj[0];
        },
        function failedGettingPersonalAccounts(err){
            fatal ("Did you remember to allow 'personal' via the RPC port? " + err)
        }
    );
}

function    getpos(i)
{
    var arr;
    var p           =   GasWell.methods.atPosition(i).call()
    .then(
        function gotOneAccount(result) {
            console.log( "CC: "+result);
            console.log( "C1: "+result[0]);
            arr     =   result;
        },
        function gotOneAccountError(err) {
            console.log( "DD: "+err);
            console.log(err);
        }
    );
    return arr;
}

function    wellSort(a,b)
{
    if ( b == undefined )
    {
        if ( a == undefined )
            return 0;
        else
            return -1;
    }
    if ( a == undefined )
        return 1;
    var strA    =   a[0].toLowerCase();
    var strB    =   b[0].toLowerCase();
    if ( strA < strB )
        return -1;
    if ( strA > strB )
        return 1;
    return 0;
}

function    requestBalances( count )
{
    var     well    =   new Array;
    var     proms   =   new Array;
    var     i;
    for ( i=0; i<count; i++ )
    {
        proms.push(
            GasWell.methods.atPosition(i).call( {} )
                .then(
                    function(res){
                        well.push(res);
                    },
                    function(err) { console.log("Fetching position data failed: "+err) }
                )
        );
    }
    Promise.all( proms ).then(
        function(x) {
            // The Well has now been filled out
            // so we will ask for the balances of the found accounts
            var     p2          =   new Array();
            for ( i=0; i<count; i++ )
            {
                var     cb      =   setBal.bind(null,well,i);
                p2.push( web3.eth.getBalance( well[i][0] ).then(cb) );
            }
            Promise.all( p2 ).then(
                function allbalances(a) { displayBalances( well ) },
                function(err) { console.log("Getting balances failed: "+err) }
            );
        },
        function(err) { console.log("Getting account list failed: "+err) }
    );
}

function    setBal( arr, idx, val )
{
    arr[idx][2]=val;
}

function    editAccount( entry, well )
{
    if ( entry == undefined )
        return;
    var     acct;
    var     value;
    // it is an existing account address?
    if ( isAddr(entry) )
    {
        var     i       =   0;
        var     n       =   well.length;
        while ( i < n )
        {
            if ( (""+well[i][0]).toLowerCase() == (""+entry).toLowerCase() )
                entry   =   i;
            i++;
        }
    }
    // it is a new account address?
    if ( isAddr(entry) )
    {
        acct            =   entry;
        value           =   0;
    }
    else
    if  ( isNumeric(entry) && entry < well.length )
    {
        acct            =   well[entry][0];
        value           =   well[entry][1];
    }
    else
    if ( entry == "x" )
    {
        // trigger Gas Well distribution
        GasWell.methods.distribute().send( {"from": from, "gas": 1000000 } )
        .then(
            function distOK(x) {
                console.log("Distribute returned succesfully in block# "+x.blockNumber+" using "+x.gasUsed+" gas.");
                getlist();
            },
            function distFail(x) {
                console.log("Distribute returned errors in block# "+x.blockNumber+" using "+x.gasUsed+" gas.");
                console.log(x);
                process.exit( 1 );
            }
        );
        return;
    }
    else
        fatal("I don't know what to do with \""+entry+"\"." );
    rl.question("Adjust the Mwei fill value of "+acct+" (setting to 0 is the same as deleting)\nAmount?: ", (answer) => {
        if ( isNumeric(answer) )
        {
            answer      *=  1000000;
            console.log("Sending update to the Gas Well...");
            GasWell.methods.setEtherAllowance(acct,answer).send( {"from": from } )
            .then(
                function(a){
                    console.log("Update accepted.")
                    getlist();
                },
                function(b){
                    fatal("\nMaybe you are not authorized:\n"+b+"\n\n\nI think you should leave now.\n");
                }
            )
            ;
        }
        else
            fatal( "I have no idea what to do with \""+answer+"\"." );
        rl.close;
    });
}

function    displayBalances( well )
{
    var     n       =   well.length;
    var     i;
    if ( well == undefined )
        fatal( "Bank is not defined." );
    well.sort(wellSort);
    console.log("The contract's account ("+contractaddr+") has "+Math.floor(contractbalance/1000000)+" Mwei.\n");
    var     longestbefore   =   1;
    var     longestafter    =   9;
    for ( i=0; i<n; i++ )
    {
        var len =   Math.floor(well[i][1]/1000000).toString().length;
        if ( len > longestbefore )
            longestbefore = len;
    }
    for ( i=0; i<n; i++ )
    {
        var     entry   =   well[i];
        if ( entry == undefined )
            console.log( i+": <undef>" );
        else
        {
            var     numstr  =   ""+well[i][1]/1000000;
            var     before  =   numstr;
            var     after   =   "";
            if ( numstr.search(/\./) > -1 )
            {
                before      =   numstr.replace(/\.[0-9]+$/, '');
                after       =   numstr.replace(/^[0-9]*\./, '');
            }
            while ( before.length < longestbefore )
                before      =   " "+before;
            while ( after.length < longestafter )
                after       +=  "0";
            numstr          =   before+"."+after;
            var     has     =   well[i][2].toString();
            if ( has.length > 9 )
                has         =   has.replace(/[0-9]{9}$/, ".$&");
            console.log( i+": "+well[i][0]+" fills to "+numstr+" Mwei (has "+has+")." );
        }
    }
    console.log("\n[ Q=quit x=distribute ]");
    rl.question("Which account to edit (enter index number of full account number)?: ",
        (answer) => {
            if ( answer != undefined )
            {
                if ( (""+answer).toUpperCase() == 'Q' )
                    process.exit( 0 );
                else
                    editAccount(answer, well);
            }
            rl.close;
        }
    )
}

function    getlist()
{
    GasWell.methods.numberOfBeneficiaries()
    .call()
    .then(
        requestBalances,
        function beneficiaryFail(x){console.log(x)}
    );
}

init();
