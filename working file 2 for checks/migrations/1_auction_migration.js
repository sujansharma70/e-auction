const AuctionContract = artifacts.require("AuctionContract");

module.exports = async function (deployer, network, accounts) {
    // Deploy the AuctionContract
    await deployer.deploy(AuctionContract);

    const auctionInstance = await AuctionContract.deployed();

    console.log("AuctionContract deployed at:", auctionInstance.address);

    // Step 1: Initialize the auction with an item
    const itemName = "Bag";
    const initBidValue = web3.utils.toWei("2", "ether"); // 2 ETH as the initial bid value
    const auctionDuration = 60; // in seconds

    await auctionInstance.setAuctionItem(itemName, initBidValue, auctionDuration, { from: accounts[0] });

    console.log(`Auction started for item: ${itemName} with initial bid: ${initBidValue} wei.`);

    // Step 2: Register bidders and allow them to place bids
    const bidders = [
        { name: "Alice", address: accounts[1], bidValue: web3.utils.toWei("3", "ether") },
        { name: "Bob", address: accounts[2], bidValue: web3.utils.toWei("4", "ether") },
        { name: "Charlie", address: accounts[3], bidValue: web3.utils.toWei("5", "ether") },
        { name: "Diana", address: accounts[4], bidValue: web3.utils.toWei("6", "ether") },
        { name: "Eve", address: accounts[5], bidValue: web3.utils.toWei("7", "ether") }
    ];

    for (const bidder of bidders) {
        auctionInstance.BidderRegisterMaster(bidder.name, { from: bidder.address });
        console.log(`Bidder registered: ${bidder.name} (${bidder.address})`);

        auctionInstance.myBidding(bidder.bidValue, { from: bidder.address, value: bidder.bidValue });
        console.log(`Bid placed by ${bidder.name} with value ${bidder.bidValue} wei.`);
    }

    // Step 3: End the auction (simulating auction duration elapse)
    await new Promise(resolve => setTimeout(resolve, auctionDuration * 1000));
    console.log("Auction ended.");


    // Step 4: Retrieve the winner details
    const winner =  auctionInstance.declareAuctionResult();
    console.log(`Auction winner is: ${winner.userAddress} with a bid of ${winner.bidValue} wei.`);

    console.log("AuctionContract setup and transaction complete.");
};
