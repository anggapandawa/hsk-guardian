// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {Pausable} from "@openzeppelin/contracts/utils/Pausable.sol";
import {AgentVault} from "../src/AgentVault.sol";
import {MockERC20, MockPool, MockFactory} from "./Mocks.sol";

/// @notice Unit tests for AgentVault guardrails (mocked pool at 1:1,
///  both mock tokens 18 decimals so TWAP math is exactly 1:1).
contract AgentVaultTest is Test {
    AgentVault public vault;
    MockERC20 public mWhsk;
    MockERC20 public mUsdt;
    MockPool public pool;
    MockFactory public factory;

    address public owner = address(0xA11CE);
    address public keeper = address(0xBEEF);
    address public stranger = address(0xDEAD);

    uint256 constant VAULT_WHSK = 100 ether;
    uint256 constant VAULT_USDT = 10_000 ether;

    function setUp() public {
        vm.startPrank(owner);
        mWhsk = new MockERC20("Mock WHSK", "mWHSK", 18);
        mUsdt = new MockERC20("Mock USDT", "mUSDT", 18);
        pool = new MockPool(address(mWhsk), address(mUsdt), 3000);
        factory = new MockFactory(address(pool));

        // Fund the mock pool so it can pay out swaps.
        mWhsk.mint(address(pool), 1_000_000 ether);
        mUsdt.mint(address(pool), 1_000_000 ether);

        vault = new AgentVault(
            address(factory),
            address(mWhsk),
            address(mUsdt),
            3000,
            keeper
        );

        // Fund the vault: 100 mWHSK + 10,000 mUSDT.
        mWhsk.mint(owner, VAULT_WHSK);
        mUsdt.mint(owner, VAULT_USDT);
        mWhsk.approve(address(vault), VAULT_WHSK);
        mUsdt.approve(address(vault), VAULT_USDT);
        vault.deposit(address(mWhsk), VAULT_WHSK);
        vault.deposit(address(mUsdt), VAULT_USDT);
        vm.stopPrank();
    }

    function _tradeAsKeeper(uint256 amountIn, uint256 minOut) internal returns (uint256) {
        vm.prank(keeper);
        return vault.executeTrade(address(mWhsk), address(mUsdt), amountIn, minOut);
    }

    function test_nonKeeperCannotTrade() public {
        vm.prank(stranger);
        vm.expectRevert(AgentVault.NotKeeper.selector);
        vault.executeTrade(address(mWhsk), address(mUsdt), 1 ether, 0.99 ether);
    }

    function test_oversizedTradeReverts() public {
        // 11 mWHSK > 10% of the 100 mWHSK vault balance.
        vm.prank(keeper);
        vm.expectRevert(AgentVault.TradeTooLarge.selector);
        vault.executeTrade(address(mWhsk), address(mUsdt), 11 ether, 10.89 ether);
    }

    function test_maxSizeTradeSucceeds() public {
        uint256 out = _tradeAsKeeper(10 ether, 9.9 ether);
        assertEq(out, 10 ether);
        assertEq(mUsdt.balanceOf(address(vault)), VAULT_USDT + 10 ether);
        assertEq(mWhsk.balanceOf(address(vault)), VAULT_WHSK - 10 ether);
    }

    function test_cooldownBlocksSecondTrade() public {
        _tradeAsKeeper(1 ether, 0.99 ether);
        vm.prank(keeper);
        vm.expectRevert(AgentVault.CooldownActive.selector);
        vault.executeTrade(address(mWhsk), address(mUsdt), 1 ether, 0.99 ether);
    }

    function test_tradeAfterCooldownSucceeds() public {
        _tradeAsKeeper(1 ether, 0.99 ether);
        vm.warp(block.timestamp + 301);
        uint256 out = _tradeAsKeeper(1 ether, 0.99 ether);
        assertEq(out, 1 ether);
    }

    function test_badMinOutReverts() public {
        // TWAP expects 1:1, so 0.98 ether min on a 1 ether trade is below
        // the 99% TWAP floor -> SlippageTooHigh.
        vm.prank(keeper);
        vm.expectRevert(AgentVault.SlippageTooHigh.selector);
        vault.executeTrade(address(mWhsk), address(mUsdt), 1 ether, 0.98 ether);
    }

    function test_pauseBlocksTrade() public {
        vm.prank(owner);
        vault.pause();
        vm.prank(keeper);
        vm.expectRevert(Pausable.EnforcedPause.selector);
        vault.executeTrade(address(mWhsk), address(mUsdt), 1 ether, 0.99 ether);
    }

    function test_dailyLossBlocksAfterDrawdown() public {
        // First trade sets dayStartValue = 10,100 (10,000 USDT + 100 WHSK at 1:1).
        _tradeAsKeeper(1 ether, 0.99 ether);
        // Owner withdraws 600 USDT -> vault value drops ~5.9% below day start.
        vm.prank(owner);
        vault.withdraw(address(mUsdt), 600 ether, owner);
        // Next trade must revert: quoted post-trade value < 98% of day start.
        vm.warp(block.timestamp + 301);
        vm.prank(keeper);
        vm.expectRevert(AgentVault.DailyLossLimit.selector);
        vault.executeTrade(address(mWhsk), address(mUsdt), 1 ether, 0.99 ether);
    }

    function test_dailyLossResetsNextDay() public {
        _tradeAsKeeper(1 ether, 0.99 ether);
        vm.prank(owner);
        vault.withdraw(address(mUsdt), 600 ether, owner);
        // Next day: dayStartValue resets to the (lower) current value.
        vm.warp(block.timestamp + 1 days + 301);
        uint256 out = _tradeAsKeeper(1 ether, 0.99 ether);
        assertEq(out, 1 ether);
    }

    function test_depositWithdrawAccess() public {
        // Non-owner cannot withdraw.
        vm.prank(stranger);
        vm.expectRevert();
        vault.withdraw(address(mUsdt), 1 ether, stranger);
        // Owner withdraw works.
        vm.prank(owner);
        vault.withdraw(address(mUsdt), 100 ether, owner);
        assertEq(mUsdt.balanceOf(owner), 100 ether);
    }

    function test_setKeeper() public {
        vm.prank(owner);
        vault.setKeeper(stranger);
        assertEq(vault.keeper(), stranger);
        vm.prank(keeper);
        vm.expectRevert(AgentVault.NotKeeper.selector);
        vault.executeTrade(address(mWhsk), address(mUsdt), 1 ether, 0.99 ether);
        vm.prank(stranger);
        vault.executeTrade(address(mWhsk), address(mUsdt), 1 ether, 0.99 ether);
    }

    function test_vaultValue() public view {
        // 10,000 USDT + 100 WHSK at 1:1 TWAP = 10,100.
        assertEq(vault.vaultValue(), 10_100 ether);
    }

    function test_tradeEmitsEvent() public {
        vm.expectEmit(true, true, true, true, address(vault));
        emit AgentVault.TradeExecuted(keeper, address(mWhsk), address(mUsdt), 1 ether, 1 ether);
        _tradeAsKeeper(1 ether, 0.99 ether);
    }
}
