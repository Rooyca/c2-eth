// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract RooyC2 {
    address public owner;
    address public pendingOwner;
    string public payloadURL;
    uint256 public constant MAX_URL_LENGTH = 512;
    
    event URLUpdated(string newURL);
    event OwnershipTransferInitiated(address indexed newOwner);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    
    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }
    
    modifier validURL(string memory _url) {
        require(bytes(_url).length > 0, "URL cannot be empty");
        require(bytes(_url).length <= MAX_URL_LENGTH, "URL too long");
        _;
    }
    
    constructor(string memory _url) validURL(_url) {
        owner = msg.sender;
        payloadURL = _url;
        emit URLUpdated(_url);
    }
    
    function updateURL(string memory _newURL) external onlyOwner validURL(_newURL) {
        payloadURL = _newURL;
        emit URLUpdated(_newURL);
    }
    
    // Two-step ownership transfer for operational succession
    function initiateOwnershipTransfer(address _newOwner) external onlyOwner {
        require(_newOwner != address(0), "Invalid address");
        pendingOwner = _newOwner;
        emit OwnershipTransferInitiated(_newOwner);
    }
    
    function acceptOwnership() external {
        require(msg.sender == pendingOwner, "Not pending owner");
       
        address oldOwner = owner;
        owner = pendingOwner;
        pendingOwner = address(0);
        emit OwnershipTransferred(oldOwner, owner);
    }
    
    function cancelOwnershipTransfer() external onlyOwner {
        require(pendingOwner != address(0), "No pending transfer");
        pendingOwner = address(0);
    }
}
