// SPDX-License-Identifier: GPL-3.0

pragma solidity ^0.8.13;

import "truffle/Assert.sol";
import "truffle/DeployedAddresses.sol";
import "../contracts/AuctionContract.sol";

contract AuctionContractTest {

    AuctionContract auction;
    address auctionManager;

    // Run before every test: Deploying a fresh instance for each test to avoid state interference
    function beforeEach() public {
        auctionManager = msg.sender;
        auction = new AuctionContract();
        
    }

    function testAuctionManagerIsSetCorrectly() public {
        address expected = address(this);
        Assert.equal(auction.getAuctionManager(), expected, "Auction manager should be the contract deployer");
    }


    function testSetAuctionItem() public {

        auction.setAuctionItem("Laptop", 1 ether, 100);

        (string memory itemName, uint initBidValue, bool auctionResult) = auction.auctionItem();

        Assert.equal(itemName, "Laptop", "Auction Item name should be set correctly.");
        Assert.equal(initBidValue, 1 ether, "Initial bid value should be set correctly.");
        Assert.equal(auctionResult, false, "Auction result should be false initially.");
    }

    function testBidderRegistration() public {
        auction.setAuctionItem("Laptop", 1 ether, 100);
        // Simulate bidder registration from a non-manager account
        address bidder = address(0x123); // Example bidder account
        (bool success, ) = bidder.call(abi.encodeWithSignature("BidderRegisterMaster(string)", "Alice")
    );
        Assert.isTrue(success, "Bidder registration should succeed for a non-manager account");
        // Verify registration
        (string memory bidderName, address bidderAddress) = auction.getAuctionBidderRegister(0);
        Assert.equal(bidderName, "Alice", "Bidder name should be correctly registered");
        Assert.equal(bidderAddress, bidder, "Bidder address should be correctly registered");

    }

     function testCannotRegisterAuctionManagerAsBidder() public {
        auction.setAuctionItem("Laptop", 1 ether, 100);
        (bool success, ) = address(auction).call(
            abi.encodeWithSignature("BidderRegisterMaster(string)", "Manager")
        );
        Assert.isFalse(success, "Auction manager should not be able to register as a bidder");
    }

    function testBiddingProcess() public {
        auction.setAuctionItem("Laptop", 1 ether, 100);

        // Simulate a non-manager account (e.g., address(0x123)) registering as a bidder
        address bidder = address(0x123);
        (bool registerSuccess, ) = bidder.call(
            abi.encodeWithSignature("BidderRegisterMaster(string)", "Bob")
        );
        Assert.isTrue(registerSuccess, "Bidder registration should succeed");

        // Simulate the same non-manager account placing a bid
        (bool bidSuccess, ) = bidder.call(
            abi.encodeWithSignature("myBidding(uint256)", 2 ether)
        );
        Assert.isTrue(bidSuccess, "Bidding process should succeed");

        // Verify the bid
        (address bidderAddress, uint bidValue) = auction.getAuctionChain(0);
        Assert.equal(bidderAddress, bidder, "Bidder address should match the registered address");
        Assert.equal(bidValue, 2 ether, "Bid value should be correctly recorded");
        
    }

    function testBidShouldFailIfLowerThanCurrentMax() public {
        auction.setAuctionItem("Laptop", 1 ether, 100);
        auction.BidderRegisterMaster("Bob");
        auction.myBidding(2 ether);

        (bool success, ) = address(auction).call(
            abi.encodeWithSignature("myBidding(uint256)", 1.5 ether)
        );
        Assert.isFalse(success, "Bidding with a lower value should fail");
    }

    function testDeclareAuctionResult() public {
        auction.setAuctionItem("Laptop", 1 ether, 100);
        auction.BidderRegisterMaster("Charlie");
        auction.myBidding(2 ether);

        // Fast forward time by 100 minute
        uint256 newTime = block.timestamp + 60*100;
        (bool success, ) = address(auction).call(
            abi.encodeWithSignature("declareAuctionResult()")
        );
        Assert.isTrue(success, "Auction result should be declared successfully after end time");

        (address winnerAddress, uint winnerBidValue) = auction.winner();
        Assert.equal(winnerAddress, address(this), "Winner should be declared correctly");
        Assert.equal(winnerBidValue, 2 ether, "Winner bid value should be recorded correctly");
    }

    function testTransferBidAmount() public payable {
        auction.setAuctionItem("Laptop", 1 ether, 100);
        auction.BidderRegisterMaster("Charlie");
        auction.myBidding(2 ether);

        // Declare the auction result
        auction.declareAuctionResult();

        // Attempt bid amount transfer
        uint initialBalance = auctionManager.balance;
        auction.transferBidAmount{value: 2 ether}();
        uint finalBalance = auctionManager.balance;

        Assert.isTrue(finalBalance > initialBalance, "Auction manager should receive the winning bid amount");
    }

    function testCannotTransferBidAmountIfNotWinner() public payable {
        auction.setAuctionItem("Laptop", 1 ether, 100);
        auction.BidderRegisterMaster("Bob");
        auction.myBidding(2 ether);

        // Declare the auction result
        auction.declareAuctionResult();

        // Simulate non-winner attempting to transfer funds
        (bool success, ) = address(auction).call{value: 2 ether}(
            abi.encodeWithSignature("transferBidAmount()")
        );
        Assert.isFalse(success, "Only the winner should be able to transfer the bid amount");
    }

    function testAuctionCannotBeDeclaredTwice() public {
        auction.setAuctionItem("Laptop", 1 ether, 100);
        // Simulate bidder registration from a non-manager account
        address bidder = address(0x123);
        (bool registerSuccess, ) = bidder.call(
            abi.encodeWithSignature("BidderRegisterMaster(string)", "Bob")
        );
        Assert.isTrue(registerSuccess, "Bidder registration should succeed for a non-manager account");

        // Simulate the same bidder placing a bid
        (bool bidSuccess, ) = bidder.call(
            abi.encodeWithSignature("myBidding(uint256)", 2 ether)
        );
        Assert.isTrue(bidSuccess, "Bidding process should succeed for a non-manager account");

        auction.declareAuctionResult();
        (bool success, ) = address(auction).call(
            abi.encodeWithSignature("declareAuctionResult()")
        );
        Assert.isFalse(success, "Auction result should not be declared twice");
    }
}