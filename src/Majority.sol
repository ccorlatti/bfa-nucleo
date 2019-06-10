// Robert Martin-Legene <robert@nic.ar>
// vim:syntax:filetype=javascript:ai:sm

pragma solidity ^0.5;

// This contract is supposed to maintain a list of accounts authorized
// to control members of "the club" using a majority (n/1+1).
// For instance, could be useful for
// - a list of sealers
// - a board of directors
// - a local chess club
// - even outsourcing this kind of management from another smart contract.

contract Majority {
    // This struct contains a list of votes and who has voted for each victim/beneficiary.
    // Votes taking longer than 30K blocks, will have to restart.
    struct Proposal {
        address         victim;     // Whom are we voting about.
        uint            votestart;  // In which block did this vote begin?
        bool		promotion;  // true=promotion, false=demotion
        address[]	voters;     // List of voters.
    }
    address[]           public  voters;
    Proposal[]          public  voterproposals;

    event               voteCast( address voter, address victim, bool promotionOrDemotion );
    event               adminChange( address admin, bool promotionOrDemotion );

    constructor() public
    {
        // Don't want anyone to find a way to trigger the constructor again.
        if ( voters.length == 0 )
            voters.push( msg.sender );
    }

    // This function is used to know how many voters exist.
    function    votersLength() public view returns (uint)
    {
        return voters.length;
    }

    // This function is to be used to get the address from a specific position in the list.
    // Remember first position is 0.
    // Last position is voters.length-1.
    function    voterPosition( uint idx ) public view returns (address)
    {
        require( idx < voters.length, "There are not that many entries in the list." );
        return voters[idx];
    }

    function    isVoter( address subject ) public view returns (bool)
    {
        return ( _findAddressInList( voters, subject ) > 0 );
    }

    // Returns an index to the position of the needle inside haystack.
    // Beware that:
    // 0 = not found.
    // 1 = first position in a list (so this is actually the real list position + 1).
    function    _findAddressInList( address[] memory haystack, address needle ) private pure returns (uint)
    {
        uint    i   =   haystack.length;
        while ( i-- > 0 )
            if ( needle == haystack[i] )
                return i+1;
        return 0;
    }

    function    _remove_proposal( uint idx ) private
    {
        // Move all items in the list (after idx) one step closer to the
        // front of the list.
        uint    max     =   voterproposals.length;
        while ( ++idx < max )
            voterproposals[idx-1] = voterproposals[idx];
        // "pop" the end of the list, making the list shorter.
        voterproposals.length--;
    }

    function    _del_votes( address victim ) private
    {
        uint    i_max   =   voterproposals.length;
        uint    i       =   i_max;
        // check all proposals
        while ( i-- > 0 )
        {
            // check all voters for every proposal
            uint    j_max   =   voterproposals[i].voters.length;
            uint    j       =   j_max;
            while ( j-- > 0 )
                if ( voterproposals[i].voters[j] == victim )
                {
                    // Found the victim as voter, but since he is about
                    // to be deleted, we will remove him from the list.
                    uint    k   =   j;
                    while ( ++k < j_max )
                        voterproposals[i].voters[k-1] = voterproposals[i].voters[k];
                    voterproposals[i].voters.length--;
                    j_max--;
                    if ( voterproposals[i].voters.length == 0 )
                    {
                        _remove_proposal( i );
                        i_max--;
                    }
                }
        }
    }

    function    _remove_voter( address victim ) private
    {
        // Remove votes that the victim has already cast.
        _del_votes( victim );
        // Move all items in the list (after match) one step closer to the
        // front of the list.
        uint    max         =   voters.length;
        uint    i           =   max;
        while ( i-- > 0 )
            if ( voters[i] == victim )
            {
                // We could have recycled 'i' here, but for clarity, we don't.
                uint    j   =   i;
                while ( ++j < max )
                    voters[j-1] = voters[j];
                // "pop" the end of the list, making the list shorter.
                voters.length--;
                return;
            }
    }

    // This function sees if any proposals have overstayed their welcome and thus
    // needs to be removed. This is a bit like spring cleaning. We remove proposals
    // that are over 30k blocks old.
    function _trimProposals() private
    {
        uint    i           =   voterproposals.length;
        while ( i-- > 0 )
        {
            // If a proposal is more than 30K blocks old, then remove it from the list.
            if ( voterproposals[i].votestart + 30000 <= block.number )
                _remove_proposal( i );
        }
    }

    // We run through the entire list of proposals, checking if they fulfill the
    // requirements. Why the whole list? Because if a voter has been removed, whom has
    // not yet voted for a proposal, that proposal may now have achieved majority.
    function _promotedemote() private
    {
        uint    prevlength  =   0;
        // Keep looping over the list until the number of proposals stops changing.
        while ( prevlength != voterproposals.length )
        {
            uint    i           =   voterproposals.length;
            prevlength          =   i;
            uint    majority    =   voters.length / 2 + 1;
            // Loop over all proposals
            while ( i-- > 0 )
            {
                // If we have enough votes to perform the actual promotion/demotion
                if ( voterproposals[i].voters.length >= majority )
                {
                    // Is it a promotion or a demotion?
                    if (                voterproposals[i].promotion )
                        // Add victim to member list
                        voters.push(   voterproposals[i].victim );
                    else
                        // Remove victim from member list
                        _remove_voter( voterproposals[i].victim );
    
                    // Send notification
                    emit adminChange(   voterproposals[i].victim,
                                        voterproposals[i].promotion );
                    // Remove the proposal because the voting is complete.
                    _remove_proposal( i );
                }
            }
        }
    }
    // Returns an index to the position of the proposal inside matching the [victim,promotion] tuple
    // Beware that:
    // 0 = not found.
    // 1 = first position.
    function    promotionIdx( address victim, bool promotion ) public view returns (uint)
    {
	uint   	i       =   voterproposals.length;
	while ( i-- > 0)
            if ( voterproposals[i].victim == victim && voterproposals[i].promotion == promotion )
                return i+1;
        return 0;
    }

    // You can call this for free and know if your promote call
    // will get accepted. Save the network, call this first.
    function mayVote( address voter, address victim, bool promotion ) public view returns (bool)
    {
        // Is caller a voter?
        if ( !isVoter(voter) )
            return false;

        // Can't promote someone who is already a voter.
        bool victimVoter    =   isVoter( victim );
        if ( victimVoter && promotion )
            return false;

        // Can't demote someone who is not a member.
        if ( !victimVoter && !promotion )
            return false;

        // See if the voter is already in the list of voters for this [victim,promotion] tuple
        uint    proppos     =   promotionIdx( victim, promotion );
        if ( proppos > 0 && _findAddressInList( voterproposals[proppos-1].voters, voter ) > 0 )
            return false;
        return true;
    }

    // Calling this function will vote for adding an additional or
    // removing an existing member of "the inner circle".
    // As per usual, this requires n/2+1 votes.
    // The boolean must be true if you want to add a member
    // and false if you want to remove one.
    function vote( address victim, bool promotion ) public
    {
        if ( ! mayVote(msg.sender, victim, promotion))
            revert("That seems redundant or is otherwise not allowed.");
        _trimProposals();

        // Send notification of the vote
        emit voteCast( msg.sender, victim, promotion );

        uint    proppos     =   promotionIdx( victim, promotion );
        if ( proppos == 0 )
        {
            // This is a new proposal, so we will add it, so we can vote on it.
            address[] memory emptyAddressList;
	    proppos = voterproposals.push( Proposal(victim, block.number, promotion, emptyAddressList ) );
        }
        proppos--;

        // Add our vote
        voterproposals[proppos].voters.push( msg.sender );

        // See if we're ready to promote/demote anyone, based on the proposals.
        _promotedemote();

        // If we have no more voters, we have no reason to live.
        if ( voters.length == 0 )
            selfdestruct( msg.sender );
    }
}

