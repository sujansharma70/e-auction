// SPDX-License-Identifier: GPL-3.0

pragma solidity ^0.8.13;

// import "./BlockMaster.sol";

contract AuctionContract {
    struct Item {
    string itemName;
    uint initBidValue;
    bool auctionResult;


    }

    struct Bidder {
        string bidderName;
        address payable bidderAddress;
        //uint bidValue;
        
    }

    struct AuctionRegister
    {
        address payable userAddress;
        uint bidValue;
    }

    address payable auctionManager;
    Item public auctionItem;
    uint public auctionStartTime;
    uint public auctionEndTime;
    // Bidder[] public allBidders;
    Bidder auctionBidder;
    uint regNo;
    uint maxBidValue;
    uint chainNo;
    AuctionRegister public winner;

    mapping(uint=>Bidder) auctionBidderRegister;
    mapping(uint=>AuctionRegister) auctionChain;


    constructor() payable {
        auctionManager = payable(msg.sender);
        regNo = 0;
    }

    // Event declarations for transparency
    event AuctionItemSet(string itemName, uint minBid, uint startTime, uint endTime);
    event BidderRegistered(string bidderName, address bidderAddress);
    event NewBid(address bidder, uint bidValue);
    event AuctionWinnerDeclared(address winner, uint bidValue, string itemName);

    /**************  Modifier  ****************/
    modifier checkUserIsAuctionManager(){
        require(msg.sender == auctionManager,"Action Deny.. Not valid Auction Manager Account..");
        _;
    }

    modifier checkUserIsNotAuctionManager(){
        require(msg.sender != auctionManager,"Action Deny.. Auction Manager cant participate as bidder..");
        _;
    } 

    modifier checkAuctionBidderRegister(){

        Bidder memory userBlock;
        bool token =false;
        uint regcnt = 0;
        while(regcnt < regNo){
            userBlock = auctionBidderRegister[regcnt];
            if(userBlock.bidderAddress == msg.sender){
                token = true;
                break;
            }
            
            regcnt++;
        }
        require(token==false, "Action Deny. You are already registered");
        _;
    } 
     modifier checkAuctionBidderExistence(){
        Bidder memory userBlock;
        bool token =false;
        uint regcnt = 0;
        while(regcnt<regNo){
            userBlock = auctionBidderRegister[regcnt];
            if(userBlock.bidderAddress == msg.sender){
                token = true;
                break;
            }
            
            regcnt++;
        }
        require(token==true, "Action Deny. Dear Guest, Please register for Auction Process");
        _;
    }

    modifier checkBidValue(uint bidderValue){

        require(bidderValue>maxBidValue,"Bidding Action Deny, Invalid Bid Value");
        _;

    }

    modifier checkWinnerAddress()
    {
        require(msg.sender == winner.userAddress,"Action Deny. You are not Winner..");
        _;
    }

    modifier checkTransactionAmount()
    {
        uint ethtowei = winner.bidValue * 1000000000000000000;
        require(ethtowei == msg.value, "Action Deny. Invalid Transaction value");
        _;
    }

    modifier checkItemBiddingStatus()
    {
        require(auctionItem.auctionResult == false,"Auction Over, Thank you");
        _;
    }

    modifier checkAuctionTimeStatus()
    {
        require(block.timestamp < auctionEndTime,"Auction ended");
        _;
    }

    modifier checkAuctionEndStatus()
    {
        require(block.timestamp >= auctionEndTime,"Auction ongoing");
        _;
    }

    modifier checkNoBidStatus()
    {
        require(chainNo > 0, "No Bid Placed");
        _;

    }

    /**************  End of Modifiers  ****************/


    /**************  Auction Functions  ****************/
    /************** Bid Value  = ETH */
    function setAuctionItem(string memory name, uint bidValue, uint durationMinutes) public checkUserIsAuctionManager(){
        auctionItem = Item(name, bidValue, false);
        maxBidValue = bidValue;
        chainNo = 0;
        auctionStartTime = block.timestamp;
        auctionEndTime = block.timestamp + (durationMinutes * 1 minutes);
        emit AuctionItemSet(name, bidValue, auctionStartTime, auctionEndTime);
    }

    function BidderRegisterMaster(string memory name) public checkUserIsNotAuctionManager() checkAuctionBidderRegister() {
        //New Bidder
        auctionBidderRegister[regNo] = Bidder(name, payable(msg.sender));
        emit BidderRegistered(name, msg.sender);
        gotoNextBidder();

    }

    function  gotoNextBidder() private {
        regNo++;
    }

    function myBidding(uint myBidValue) public 
    checkItemBiddingStatus()
    checkUserIsNotAuctionManager()
    checkAuctionTimeStatus()
    checkAuctionBidderExistence() 
    checkBidValue(myBidValue){
    
        // Add this block
        AuctionRegister memory auctionBlock = AuctionRegister(payable(msg.sender), myBidValue);
        auctionChain[chainNo] = auctionBlock;
        maxBidValue = myBidValue;
        emit NewBid(msg.sender, myBidValue);
        gotoNextBlockChain();
        

    }

    function  gotoNextBlockChain() private {
        chainNo++;
    }

    function declareAuctionResult() public checkUserIsAuctionManager() checkAuctionEndStatus() checkNoBidStatus(){

        uint winnerIndex = chainNo - 1;
        winner = auctionChain[winnerIndex];
        auctionItem = Item(auctionItem.itemName, auctionItem.initBidValue, true);
        emit AuctionWinnerDeclared(winner.userAddress, winner.bidValue, auctionItem.itemName);
    
    }

    function transferBidAmount() public payable
    checkUserIsNotAuctionManager()
    checkWinnerAddress()
    checkTransactionAmount()

    {
        // Testing 1) AsM not valid
        // Testing 2) Only called by winner address
        // Testing 3) msg.value..... E == maxBidValue
        //Transfer
        auctionManager.transfer(msg.value);


    }

    function getAuctionManager() public view returns (address payable) {
    return auctionManager;
    }

    function getAuctionBidderRegister(uint index) public view returns (string memory, address payable) {
    Bidder memory bidder = auctionBidderRegister[index];
    return (bidder.bidderName, bidder.bidderAddress);
    }

    function getAuctionChain(uint index) public view returns (address payable, uint) {
    AuctionRegister memory auctionBlock = auctionChain[index];
    return (auctionBlock.userAddress, auctionBlock.bidValue);
    }



    /**************  End of Auction Functions  ****************/
}