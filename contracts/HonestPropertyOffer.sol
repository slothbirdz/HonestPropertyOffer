// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title HonestPropertyOffer (Zama FHE sealed-bid, seller sees only best offer)
/// @notice Buyers submit encrypted bids (external inputs). Contract keeps encrypted bids,
///         updates encrypted best bid using FHE comparisons and select. Seller can request
///         decryption of the current best (via oracle callback) or publish it for public decryption.
///
/// Notes:
/// - Uses Zama FHE Solidity library patterns (fromExternal, select, gt, allow, allowThis,
///   requestDecryption, checkSignatures, makePubliclyDecryptable).
/// - Follows examples/idioms from Zama docs and your prior contracts.
import {FHE, euint32, eaddress, ebool, externalEuint32} from "@fhevm/solidity/lib/FHE.sol";
import {SepoliaConfig} from "@fhevm/solidity/config/ZamaConfig.sol";

contract HonestPropertyOffer is ZamaEthereumConfig {
    address public owner; // seller (property owner)

    // mapping plaintext bidder address -> encrypted bid amount handle
    mapping(address => euint32) private _bids;
    mapping(address => bool) private _hasBid;

    // Best offer handles (encrypted)
    euint32 private _bestAmount;
    eaddress private _bestBidder; // encrypted address handle

    // Whether any bid exists
    bool private _hasAnyBid;

    // Optional: decryption oracle must be set (see docs)
    event BidPlaced(address indexed bidder);
    event BestUpdated(bytes32 bestAmountHandle, bytes32 bestBidderHandle);
    event DecryptionRequested(uint256 requestId);
    event BestPublished(address indexed by);
    event DecryptionCallback(uint256 requestId, uint32 amount, address bidder);

    modifier onlyOwner() {
        require(msg.sender == owner, "not owner");
        _;
    }

    constructor() {
        owner = msg.sender;
        // initialize bestAmount to 0
        _bestAmount = FHE.asEuint32(0);
        // initialize bestBidder to zero address encrypted
        _bestBidder = FHE.asEaddress(address(0));

        // allow contract and owner to use these initial handles
        FHE.allowThis(_bestAmount);
        FHE.allow(_bestAmount, owner);

        FHE.allowThis(_bestBidder);
        FHE.allow(_bestBidder, owner);

        _hasAnyBid = false;
    }

    /// @notice Place an encrypted bid. The frontend/relayer must supply an external handle + attestation.
    /// @param encryptedBid external encrypted uint32 handle (attested)
    /// @param attestation signatures proving the external handle (attestation from coprocessors)
    function placeBid(externalEuint32 encryptedBid, bytes calldata attestation) external {
        // Convert external handle to an internal encrypted handle (grants transient access during tx).
        euint32 bidHandle = FHE.fromExternal(encryptedBid, attestation);

        // store the bidder's encrypted bid handle
        _bids[msg.sender] = bidHandle;
        _hasBid[msg.sender] = true;

        // Grant permissions:
        // - allow this contract to use the stored handle later
        // - allow the bidder to access their own handle (so they can request decryption if needed)
        FHE.allowThis(bidHandle);
        FHE.allow(bidHandle, msg.sender);

        emit BidPlaced(msg.sender);

        // Update the current best offer homomorphically:
        // compare new bid with current best: isGreater = FHE.gt(bidHandle, _bestAmount)
        ebool isGreater = FHE.gt(bidHandle, _bestAmount);

        // choose new best amount: select(isGreater, bidHandle, _bestAmount)
        euint32 newBestAmount = FHE.select(isGreater, bidHandle, _bestAmount);

        // For bidder address: create encrypted address handle for msg.sender (plaintext -> eaddress)
        eaddress msgAsEAddress = FHE.asEaddress(msg.sender);

        // choose best bidder handle similarly
        eaddress newBestBidder = FHE.select(isGreater, msgAsEAddress, _bestBidder);

        // persist selected results
        _bestAmount = newBestAmount;
        _bestBidder = newBestBidder;
        _hasAnyBid = true;

        // Grant permissions to the contract and the owner (seller) to use the new best handles.
        // This lets the seller request decryption of the best.
        FHE.allowThis(_bestAmount);
        FHE.allow(_bestAmount, owner);

        FHE.allowThis(_bestBidder);
        FHE.allow(_bestBidder, owner);

        // Also grant bidder (msg.sender) persistent access to their own stored bid (already done),
        // and keep contract access to all stored bids for future computations.
        FHE.allow(_bids[msg.sender], address(this));
        FHE.allow(_bids[msg.sender], msg.sender);

        emit BestUpdated(FHE.toBytes32(_bestAmount), FHE.toBytes32(_bestBidder));
    }

    /// @notice Get handle of caller's encrypted bid (so frontend can request user-decryption if needed).
    function getMyBidHandle() external view returns (bytes32) {
        require(_hasBid[msg.sender], "no bid");
        return FHE.toBytes32(_bids[msg.sender]);
    }

    /// @notice Seller requests decryption of current best offer (async oracle callback will return plaintext)
    function requestBestDecryption() external onlyOwner {
        require(_hasAnyBid, "no bids");

        bytes32[] memory handles = new bytes32[](2);
        handles[0] = FHE.toBytes32(_bestAmount);
        handles[1] = FHE.toBytes32(_bestBidder);

        // requestDecryption will call the configured oracle which triggers KMS -> oracle -> callback
        FHE.requestDecryption(handles, this._onBestDecryption.selector);

        // Note: oracle flow and callback verification follows Zama docs (FHE.checkSignatures in callback).
        emit DecryptionRequested(0); // requestId will be provided in callback; event here only signals the request
    }

    /// @notice Decryption callback invoked by oracle with plaintexts + signatures.
    /// @dev Signature check must be called to ensure KMS authenticity (see docs).
    ///      The signature-checking pattern follows examples in Zama docs.
    /// @param requestId The request ID for this decryption
    /// @param cleartexts ABI-encoded decrypted values (amount and bidder address)
    /// @param decryptionProof KMS signatures and extra data for verification
    function _onBestDecryption(
        uint256 requestId,
        bytes memory cleartexts,
        bytes memory decryptionProof
    ) public {
        // Verify KMS signatures for integrity (reverts on invalid)
        FHE.checkSignatures(requestId, cleartexts, decryptionProof);

        // Decode the cleartexts to extract the actual values
        // cleartexts contains ABI-encoded (uint32 amount, address bidder)
        (uint32 decryptedAmount, address decryptedBidder) = abi.decode(cleartexts, (uint32, address));

        // Emit event with plaintext result (seller can listen to this event)
        emit DecryptionCallback(requestId, decryptedAmount, decryptedBidder);

        // Note: callback is public; in production you may wish to restrict handling to the oracle address
        // by checking msg.sender against the DecryptionOracle address from ZamaConfig.
    }

    /// @notice Make current best offer publicly decryptable (owner only).
    /// @dev Uses FHE.makePubliclyDecryptable pattern from docs.
    function publishBestOffer() external onlyOwner {
        require(_hasAnyBid, "no bids");

        FHE.makePubliclyDecryptable(_bestAmount);
        FHE.makePubliclyDecryptable(_bestBidder);

        emit BestPublished(msg.sender);
    }

    /// @notice Owner can grant decryption access to a specific address (for auditor, agent, etc.)
    function grantAccessToBest(address to) external onlyOwner {
        require(to != address(0), "invalid addr");
        FHE.allow(_bestAmount, to);
        FHE.allow(_bestBidder, to);
    }

    /// @notice Get best handles (as bytes32) for UI / relayer to request decryption (if allowed).
    function getBestHandles() external view returns (bytes32 amountHandle, bytes32 bidderHandle) {
        require(_hasAnyBid, "no bids");
        return (FHE.toBytes32(_bestAmount), FHE.toBytes32(_bestBidder));
    }

    // --- Safety / helpers ---

    /// @notice For debugging: owner can get the bytes32 handle of the best amount
    function getBestAmountHandleForOwner() external view onlyOwner returns (bytes32) {
        return FHE.toBytes32(_bestAmount);
    }

    /// @notice For debugging: owner can get the bytes32 handle of the best bidder
    function getBestBidderHandleForOwner() external view onlyOwner returns (bytes32) {
        return FHE.toBytes32(_bestBidder);
    }
}