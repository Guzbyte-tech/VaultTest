//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;


import "forge-std/Test.sol";
import "forge-std/console.sol";
import "../src/Vault.sol";
import "@openzeppelin/token/ERC20/ERC20.sol";

contract MockERC20 is ERC20 {
    constructor(string memory name, string memory symbol) ERC20(name, symbol){}

    function mint(address _to, uint256 amount) external {
        _mint(_to, amount);
    }

    function burn(address _from, uint256 amount) external {
        _burn(_from, amount);
    }
}


contract VaultTest is Test {

    // ================ State Variable ================
    Vault public vault;
    MockERC20 public token;


    address public owner = address(0x1);
    address public jvc = address(0x2);
    address public ife = address(0x3);
    address public susan = address(0x4);

    uint256 public constant INITIAL_BALANCE = 1000e18;
    uint256 public constant INITIAL_FEE = 100; //1%

    event Deposit(address indexed user, uint256 assets, uint256 shares);
    event Withdraw(address indexed user, uint256 assets, uint256 shares);
    event FeesWithdrawn(address indexed owner, uint256 amount);
    event FeeRateUpdated(uint256 oldRate, uint256 newRate);
    event EmergencyWithdraw(address indexed user, uint256 assets);
    event EmergencyModeOn(bool on);

    function setUp() public {
        // Deploy Token
        token = new MockERC20("Vault Token", "MOCK");

        //Deploy Vault
        vault = new Vault(address(token), INITIAL_FEE, owner);

        //MInt initail Balance
        token.mint(jvc, INITIAL_BALANCE);
        token.mint(ife, INITIAL_BALANCE);
        token.mint(susan, INITIAL_BALANCE);

        // Set Approval
        vm.prank(jvc);
        token.approve(address(vault), type(uint256).max);

        vm.prank(ife);
        token.approve(address(vault), type(uint256).max);

        vm.prank(susan);
        token.approve(address(vault), type(uint256).max);

    }

    function test_Constructor() public {
        assertEq(vault.owner(), owner);
        assertEq(vault.feeRate(), INITIAL_FEE);
        assertEq(address(vault.asset()), address(token));
        assertEq(vault.totalSupply(), 0);
        assertEq(vault.totalAssets(), 0);
    }

    function test_ConvertToShares() public {
        //1:1 ratio
        assertEq(vault.convertToShares(100e18), 100e18);
        assertEq(vault.convertToShares(50e18), 50e18);
    }

    function test_previewDeposit() public {
        uint256 assets = 100e18;
        uint256 expectedShare = vault.previewDeposit(assets);
        assertEq(vault.previewDeposit(assets), expectedShare);
    }

    //============DEPOSIT TESTS =============
    function test_Deposit() public {
        uint256 depositAmount = 100e18;

        vm.expectEmit(true, true, false, true);
        emit Deposit(jvc, depositAmount, depositAmount);

        //Perform call
        vm.prank(jvc);
        uint256 shares = vault.deposit(depositAmount, jvc);

        assertEq(shares, depositAmount);
        assertEq(vault.balanceOf(jvc), depositAmount);
        assertEq(vault.totalSupply(), depositAmount);
        assertEq(vault.totalAssets(), depositAmount);
        assertEq(token.balanceOf(jvc), INITIAL_BALANCE - depositAmount);
        assertEq(token.balanceOf(address(vault)), depositAmount);
    }

    function testFuzz_Deposit(uint256 amount) public {
        amount = bound(amount, 1000, INITIAL_BALANCE);

        vm.prank(ife);
        uint256 shares = vault.deposit(amount, ife);

        assertEq(vault.balanceOf(ife), shares);
        assertEq(vault.totalSupply(), shares);
        assertEq(vault.totalAssets(), amount);
    }

    function test_Pause() public {

        uint256 depositAmount = 100e18;
        vm.startPrank(owner); //msg.sender
        vault.pause();
        vm.expectRevert(Vault.ZeroAmount.selector);
        vault.withdrawFees();
        vm.stopPrank();

        vm.prank(susan);
        vm.expectRevert();
        vault.deposit(depositAmount, susan);

        assertEq(vault.paused(), true);
    }


}


