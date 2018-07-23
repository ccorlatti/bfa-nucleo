// 20180718 Robert Martin-Legene <robert@nic.ar>
// Time stamp authority

pragma solidity ^0.4.24;
      
contract TimeStampAuthority {
	// This mapping is almost an "associative array"
	mapping (bytes32 => uint) private hashes;

	// Stores the hash of the document in the mapping
	function put( bytes32 hash ) public {
                require( hashes[hash] == 0, "That checksum has already been stored." );
		hashes[hash] = block.number;
	}

	// Returns the block number in which the hash was first seen
	function get( bytes32 hash ) public view returns (uint) {
                require( hashes[hash] != 0, "That checksum has never been stored." );
		return hashes[hash];
	}
}
