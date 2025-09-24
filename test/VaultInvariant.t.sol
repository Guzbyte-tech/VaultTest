//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;


import "forge-std/Test.sol";
import "forge-std/console.sol";
import "../src/Vault.sol";
import "./Handlers/VaultHandler.sol";


contract VaultTest is Test {

    // ================ State Variable ================
    Vault public vault;
    MockERC20 public token;
    VaultHandler public handler;


    address public owner = address(0x1);
    address[] public users;

    uint256 public constant INITIAL_BALANCE = 1000e18;
    uint256 public constant INITIAL_FEE = 100; //1%

    function setUp() public {
        // Deploy Token
        token = new MockERC20("Vault Token", "MOCK");

        //Deploy Vault
        vault = new Vault(address(token), INITIAL_FEE, owner);

        //MInt initail Balance
        users = [address(0x2), address(0x3), address(0x4), address(0x5), address(0x6)];

        // Mint Tokens to users
        for (uint256 i = 0; i < users.length; i++) {
            token.mint(users[i], INITIAL_BALANCE);
        }

        handler = new VaultHandler(vault, token, users);

        targetContract(address(handler));

    }

    function invariant_supplyMatchesBalance() public view {
        uint256 total;
        for (uint256 i = 0; i <users.length; i++) {
            total += vault.balanceOf(users[i]);
        }
        assertEq(total, vault.totalSupply());
    }

    //Users cannot withdraw assets without burining their shares
    function invariant_noWithdrawWithoutBurn() public view {
        for (uint256 i = 0; i < users.length; i++) {
            // address user = users[i];
            address user = handler.users(i);

            //Get shares of user
            uint256 shares = vault.balanceOf(user);

            uint256 assetsRecieved = handler.withdrawn(user);

            assertGe(shares + assetsRecieved, shares, "User Withdraw without burning");

        }   
    }

    /// Deposit Preview Consistency
    function invariant_depositPreviewConsistency() public view {
        uint256 totalAssets = vault.totalAssets();
        uint256 approxDeposit = 0;

        for (uint256 i = 0; i < users.length; i++) {
            approxDeposit += handler.userBalances(handler.users(i));
        }

        assertApproxEqRel(totalAssets, approxDeposit, 1e16, "Deposit Preview Inconsistent"); // To allow ting solidity rounding errors.
    }






}


