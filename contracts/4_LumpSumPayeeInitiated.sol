pragma solidity >=0.8.2 <0.9.0;

/**
 * @title LumpSumPayeeInitiated
 * @dev A lump sum payment contract initiated by the payee
 * @custom:dev-run-script ./scripts/deploy_with_ethers.ts
 */
contract LumpSumPayeeInitiated {
    address public constant DEVELOPER_ADDRESS = 0xB86E4C03992C28a2B4A939520BaE1Bc67Bc4126F;
    uint16 public constant BPS_DENOMINATOR = 1000;
    uint8 public constant DEVELOPER_BPS_SHARE = 5; // Share of payment sent to developer
    uint8 public constant PAYOR_WITHDRAWAL_BPS_SHARE = 10; // This is in addition to the DEVELOPER_SHARE and is to disincentive payor withdrawal from the contract

    address immutable payee;
    address payor;

    uint256 immutable lumpSumAmount;

    function calculateShare(uint256 amount, uint256 bpsShare) public pure returns (uint256) {
        require(bpsShare <= BPS_DENOMINATOR, "Share exceeds 100%");
        
        // Multiply first, then divide
        return (amount * bpsShare) / BPS_DENOMINATOR;
    }

    function disburse(address to, uint256 developerShare) public {
        uint256 remaining = address(this).balance - developerShare;

        (bool developerSuccess, ) = DEVELOPER_ADDRESS.call{value: developerShare}("");
        (bool toSuccess, ) = to.call{value: remaining}("");

        require(developerSuccess, "Failed to send to developer");
        require(toSuccess, "Failed to send to payor/payee");
    }

    modifier onlyPayee() { // Modifier
        require(
            msg.sender == payee,
            "Only payee can call this."
        );
        _;
    }

    constructor(uint256 amount) {
        lumpSumAmount = amount;
        payee = msg.sender;
    }

    function fund() payable public {
        require(payor == address(0), "Already funded");
        require(address(this).balance == 0, "Already funded");
        require(lumpSumAmount == msg.value, "Incorrect amount");
        payor = msg.sender;
    }

    function pay() public {
        require(payee == msg.sender, "Not Payee address");

        uint256 developerShare = calculateShare(address(this).balance, DEVELOPER_BPS_SHARE);
        disburse(payee, developerShare);
    }

    function withdraw() public {
        require(payor == msg.sender, "Not Payor address");

        uint256 developerShare = calculateShare(address(this).balance, DEVELOPER_BPS_SHARE + PAYOR_WITHDRAWAL_BPS_SHARE);
        disburse(payor, developerShare);
    }
}

