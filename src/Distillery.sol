// vim:filetype=javascript
pragma solidity ^0.4.24;

contract Distillery {
    address     owner;
    struct      Allowances {
        address         beneficiary;
        uint256         value;
    }
    Allowances[]        thelist;
    // We use distpos to remember where we were stopped processing last time
    // we were called. The idea is, that if we have too many accounts to take
    // care of, and too little gasleft, then we stop before we run out of
    // gas, since that would undo all the transactions we had already handled.
    // Also, we don't want to favour anyone in particular in the list, such
    // that some would have first priority in getting ether at every invocation
    // So we continue checking the list from the same place where we left off
    // at the previous invocation of distribute()
    uint256             distpos;

    constructor() public payable {
        owner = msg.sender;
    }
    modifier onlyOwner {
        require( msg.sender == owner );
        _;
    }
    // Using this function, you can find out how long thelist is.
    function numberOfBeneficiaries() public view returns (uint256) {
        return thelist.length;
    }
    // Using this function, you get the address and "value" at a given position in thelist.
    function atPosition( uint256 idx ) public view returns (address,uint256) {
        require( idx <= thelist.length, "There are not that many addresses in the list." );
        return (thelist[idx].beneficiary,thelist[idx].value);
    }
    // Returns a (signed) position of where an address can be found in thelist.
    // Or returns -1  if the address is not found in thelist.
    function _beneficiaryPosition( address beneficiary ) internal view returns (int256) {
        uint256 pos =   thelist.length & 0x7fffffffffffffffffffffffffffffff;
        while ( pos-- > 0 )
            if ( beneficiary == thelist[pos].beneficiary )
                return int256( pos & 0x7fffffffffffffffffffffffffffffff );
        return -1;
    }
    // This function returns the "allowance" that a given address is set to.
    // Using this function, you don't have to cycle through atPosition() until
    // you find the address you want to know about.
    function    getEtherAllowance( address beneficiary ) public view returns (uint256) {
        int256  pos =   _beneficiaryPosition( beneficiary );
        if ( pos == -1 )
            return 0;
        return thelist[uint256(pos)].value;
    }
    // This admin (ownerOnly) function allows the creator of the contract to
    // add/change/delete "allowances" per address.
    function    setEtherAllowance( address beneficiary, uint256 value ) public onlyOwner {
        int256  pos =   _beneficiaryPosition( beneficiary );
        if ( value > 0 ) {
            if ( pos == -1 )
                // Add the address to thelist if it was not already there
                thelist.push( Allowances(beneficiary, value) );
            else
                // Simple update the value of this address
                thelist[uint256(pos)].value    =   value;
            return;
        } else {
            // The beneficiary is set to have 0 Ether, so we
            // delete the beneficiary from the list
            uint    i   =   uint256(pos) + 1;
            while ( i++ < thelist.length )
                thelist[i] = thelist[i+1];
            // If distpos was past the position that we removed,
            // then move that back one.
            if ( distpos > uint256(pos) )
                distpos--;
            // Shorten the list
            thelist.length--;
        }
    }
    function    selfDestruct() public onlyOwner {
        selfdestruct( owner );
    }
    function distribute() external {
        uint256 listlength  =   thelist.length;
        // Is there anything to do at all
        if ( listlength == 0 )
            return;
        // Has the list gotten shorter since we we were last time?
        // This shouldn't happen, but it's better to be safe than to be sorry.
        if ( distpos >= listlength )
            distpos         =   0;
        uint256 wheretostop =   distpos;
        while ( gasleft() > 54321 ) {
            // Did we get to the end of the list, then start over
            if ( ++distpos >= listlength )
                distpos     =   0;
            uint256 balance =   thelist[distpos].beneficiary.balance;
            uint256 value   =   thelist[distpos].value;
            if ( balance < value && (value+diff) > 0 )
            {
                uint256 diff                =   value - balance;
                // we use send() instead of transfer(), because
                // transfer() can throw(), and we don't want
                // to stop processing because of a single error.
                thelist[distpos].beneficiary.send( diff ) || true;
            }
            if ( wheretostop == distpos )
                return;
        }
    }
    function () external payable {
    }
}
