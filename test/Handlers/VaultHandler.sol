// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Vault} from "../../src/Vault.sol";
import "forge-std/Test.sol";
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

contract VaultHandler is Test {
    Vault public vault;
    MockERC20 public token;

    address[] public users;
    address public owner;

    mapping(address => uint256) public userBalances;
    mapping(address => uint256) public withdrawn;

    constructor(Vault _vault, MockERC20 _token, address[] memory _users) {
        vault = _vault;
        token = _token;

        users = _users;

        owner = vault.owner();

        for (uint256 i = 0; i < users.length; i++) {
            vm.prank(users[i]);
            token.approve(address(vault), type(uint256).max);
        }

    }

    // Random deposits;
    function deposit(uint256 amount, uint256 userIndex) external {
        address user = users[userIndex % users.length];
        amount = bound(amount, 1e18, 100e18);

        if (token.balanceOf(user) >= amount) {
            vm.prank(user);
            vault.deposit(amount, user);

            userBalances[user] += amount;
        }
    }

    function withdraw(uint256 amount, uint256 userIndex) external {
        address user = users[userIndex % users.length];
        uint256 shares = vault.balanceOf(user);
        amount = bound(amount, 1e18, shares);

        if (shares == 0) return;

        vm.startPrank(user);
        try vault.withdraw(amount, user, user) {
            userBalances[user] -= amount;
            withdrawn[user] += amount; // Keep track of total withdrawn
        } catch {
            
        }
        vm.stopPrank();
    
    }

    function redeem(uint256 amount, uint256 userIndex) external {
        address user = users[userIndex % users.length];
        uint256 shares = vault.balanceOf(user);
        amount = bound(amount, 1e18, shares);

        if (shares == 0) return;

        vm.startPrank(user);
        try vault.redeem(amount, user, user) {
            uint256 assets = vault.convertToAssets(amount);
            userBalances[user] -= assets;
            withdrawn[user] += assets; // Keep track of total withdrawn
        } catch {
            
        }
        vm.stopPrank();
    }




}

