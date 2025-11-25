// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "../src/RooyC2.sol";

contract RooyC2Test is Test {
    RooyC2 public rooyC2;
    address public owner = address(0x1);
    address public user = address(0x2);
    address public newOwner = address(0x3);
    
    string public constant INITIAL_URL = "https://example.com/payload";
    string public constant NEW_URL = "https://example.com/new-payload";
    
    // Define events that match the contract events for testing
    event URLUpdated(string newURL);
    event OwnershipTransferInitiated(address indexed newOwner);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);
    
    function setUp() public {
        vm.startPrank(owner);
        rooyC2 = new RooyC2(INITIAL_URL);
        vm.stopPrank();
    }

    // ===== Constructor Tests =====
    function test_Constructor_SetsInitialState() public view {
        assertEq(rooyC2.owner(), owner);
        assertEq(rooyC2.payloadURL(), INITIAL_URL);
        assertEq(rooyC2.MAX_URL_LENGTH(), 512);
    }

    function test_Constructor_RevertIfEmptyURL() public {
        vm.expectRevert("URL cannot be empty");
        new RooyC2("");
    }

    function test_Constructor_RevertIfURLTooLong() public {
        string memory longUrl = new string(513);
        vm.expectRevert("URL too long");
        new RooyC2(longUrl);
    }

    function test_Constructor_EmitsURLUpdated() public {
        // Test that constructor emits event
        vm.expectEmit(true, true, true, true);
        emit URLUpdated(INITIAL_URL);
        
        new RooyC2(INITIAL_URL);
    }

    // ===== updateURL Tests =====
    function test_UpdateURL_Success() public {
        vm.startPrank(owner);
        
        vm.expectEmit(true, true, true, true);
        emit URLUpdated(NEW_URL);
        
        rooyC2.updateURL(NEW_URL);
        
        assertEq(rooyC2.payloadURL(), NEW_URL);
        vm.stopPrank();
    }

    function test_UpdateURL_RevertIfNotOwner() public {
        vm.startPrank(user);
        vm.expectRevert("Not owner");
        rooyC2.updateURL(NEW_URL);
        vm.stopPrank();
    }

    function test_UpdateURL_RevertIfEmptyURL() public {
        vm.startPrank(owner);
        vm.expectRevert("URL cannot be empty");
        rooyC2.updateURL("");
        vm.stopPrank();
    }

    function test_UpdateURL_RevertIfURLTooLong() public {
        string memory longUrl = new string(513);
        vm.startPrank(owner);
        vm.expectRevert("URL too long");
        rooyC2.updateURL(longUrl);
        vm.stopPrank();
    }

    // ===== Ownership Transfer Tests =====
    function test_InitiateOwnershipTransfer_Success() public {
        vm.startPrank(owner);
        
        vm.expectEmit(true, true, true, true);
        emit OwnershipTransferInitiated(newOwner);
        
        rooyC2.initiateOwnershipTransfer(newOwner);
        
        assertEq(rooyC2.pendingOwner(), newOwner);
        vm.stopPrank();
    }

    function test_InitiateOwnershipTransfer_RevertIfNotOwner() public {
        vm.startPrank(user);
        vm.expectRevert("Not owner");
        rooyC2.initiateOwnershipTransfer(newOwner);
        vm.stopPrank();
    }

    function test_InitiateOwnershipTransfer_RevertIfZeroAddress() public {
        vm.startPrank(owner);
        vm.expectRevert("Invalid address");
        rooyC2.initiateOwnershipTransfer(address(0));
        vm.stopPrank();
    }

    function test_AcceptOwnership_Success() public {
        // Start transfer
        vm.startPrank(owner);
        rooyC2.initiateOwnershipTransfer(newOwner);
        vm.stopPrank();

        // Accept ownership
        vm.startPrank(newOwner);
        
        vm.expectEmit(true, true, true, true);
        emit OwnershipTransferred(owner, newOwner);
        
        rooyC2.acceptOwnership();
        
        assertEq(rooyC2.owner(), newOwner);
        assertEq(rooyC2.pendingOwner(), address(0));
        vm.stopPrank();
    }

    function test_AcceptOwnership_RevertIfNotPendingOwner() public {
        vm.startPrank(owner);
        rooyC2.initiateOwnershipTransfer(newOwner);
        vm.stopPrank();

        vm.startPrank(user);
        vm.expectRevert("Not pending owner");
        rooyC2.acceptOwnership();
        vm.stopPrank();
    }

    function test_CancelOwnershipTransfer_Success() public {
        // Start transfer
        vm.startPrank(owner);
        rooyC2.initiateOwnershipTransfer(newOwner);
        assertEq(rooyC2.pendingOwner(), newOwner);
        
        // Cancel transfer
        rooyC2.cancelOwnershipTransfer();
        assertEq(rooyC2.pendingOwner(), address(0));
        vm.stopPrank();
    }

    function test_CancelOwnershipTransfer_RevertIfNotOwner() public {
        vm.startPrank(owner);
        rooyC2.initiateOwnershipTransfer(newOwner);
        vm.stopPrank();

        vm.startPrank(user);
        vm.expectRevert("Not owner");
        rooyC2.cancelOwnershipTransfer();
        vm.stopPrank();
    }

    function test_CancelOwnershipTransfer_RevertIfNoPendingTransfer() public {
        vm.startPrank(owner);
        vm.expectRevert("No pending transfer");
        rooyC2.cancelOwnershipTransfer();
        vm.stopPrank();
    }

    function test_OwnershipTransfer_CompleteFlow() public {
        // 1. Initiate transfer
        vm.startPrank(owner);
        rooyC2.initiateOwnershipTransfer(newOwner);
        vm.stopPrank();

        // 2. Verify pending owner
        assertEq(rooyC2.pendingOwner(), newOwner);
        assertEq(rooyC2.owner(), owner);

        // 3. Accept ownership
        vm.startPrank(newOwner);
        rooyC2.acceptOwnership();
        vm.stopPrank();

        // 4. Verify new owner can perform owner actions
        vm.startPrank(newOwner);
        rooyC2.updateURL(NEW_URL);
        assertEq(rooyC2.payloadURL(), NEW_URL);
        vm.stopPrank();

        // 5. Verify old owner cannot perform owner actions
        vm.startPrank(owner);
        vm.expectRevert("Not owner");
        rooyC2.updateURL("https://hacked.com");
        vm.stopPrank();
    }

    // ===== Edge Case Tests =====
    function test_MaxURLLength_Allowed() public {
        // Create a string of exactly 512 characters
        bytes memory tempBytes = new bytes(512);
        for (uint256 i = 0; i < 512; i++) {
            tempBytes[i] = "a";
        }
        string memory maxLengthUrl = string(tempBytes);
        
        vm.startPrank(owner);
        rooyC2.updateURL(maxLengthUrl);
        assertEq(rooyC2.payloadURL(), maxLengthUrl);
        vm.stopPrank();
    }

    function test_Events_EmittedCorrectly() public {
        // Test constructor event
        vm.expectEmit(true, true, true, true);
        emit URLUpdated(INITIAL_URL);
        new RooyC2(INITIAL_URL);

        // Test URL update event
        vm.startPrank(owner);
        vm.expectEmit(true, true, true, true);
        emit URLUpdated(NEW_URL);
        rooyC2.updateURL(NEW_URL);
        vm.stopPrank();
    }

    // Test that the contract correctly handles valid URLs
    function testFuzz_ValidURLs(string memory url) public {
        // Only test with URLs that meet our criteria
        vm.assume(bytes(url).length > 0 && bytes(url).length <= 512);
        
        vm.startPrank(owner);
        
        // Should not revert with valid URLs
        rooyC2.updateURL(url);
        
        assertEq(rooyC2.payloadURL(), url);
        vm.stopPrank();
    }
}
