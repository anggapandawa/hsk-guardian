// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {AgentVault} from "../src/AgentVault.sol";

interface IWHSK {
    function deposit() external payable;
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address a) external view returns (uint256);
}

interface IMockUSDT {
    function mint(address to, uint256 amount) external;
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address a) external view returns (uint256);
}

/// @notice Fork test against HSK testnet (chain 133) with the REAL HSKSwap
///  contracts. Run only after the deployer is funded:
///  forge test --match-contract AgentVaultForkTest \
///    --fork-url https://testnet.hsk.xyz -vv
///  Skipped unless RUN_FORK_TESTS=1.
contract AgentVaultForkTest is Test {
    address constant FACTORY = 0x2dC2c21D1049F786C535bF9d45F999dB5474f3A0;
    address constant WHSK = 0xCA8aAceEC5Db1e91B9Ed3a344bA026c4a2B3ebF6;
    address constant MOCK_USDT = 0x721E7Fa9fB2446bE07AB4a708254f4adcB70e4cf;
    address constant POOL = 0xe0f494ef52eacebB42cDb11A03a2e9e43FBfDfAf;

    AgentVault public vault;

    function setUp() public {
        if (!vm.envOr("RUN_FORK_TESTS", false)) vm.skip(true);
        vm.createSelectFork("https://testnet.hsk.xyz");
        vault = new AgentVault(FACTORY, WHSK, MOCK_USDT, 3000, address(this));
        assertEq(address(vault.pool()), POOL);
        // Mirror the live vault: 5% slippage band (see test_forkLiveTrade).
        vault.setMaxSlippageBps(500);
    }

    function test_forkLiveTrade() public {
        // Fund: wrap 0.1 native HSK -> WHSK, mint 1000 MockUSDT.
        // (Fork-test funding is larger than the live vault; the TRADE mirrors
        // production sizing: live vault holds 0.01 WHSK + 150 USDT, max trade
        // 10% = 0.001 WHSK. The pool is ~$0.01 deep, so a 0.005 WHSK trade
        // (6% of pool) exhausts in-range liquidity and reverts in the router.
        // Slippage band is 5% on the live vault for the same reason: at a
        // ~15-unit quote, a 1% band is narrower than one USDT unit.)
        vm.deal(address(this), 1 ether);
        IWHSK(WHSK).deposit{value: 0.1 ether}();
        IMockUSDT(MOCK_USDT).mint(address(this), 1000e6);

        // Deposit to the vault: 0.01 WHSK + 150 MockUSDT (production sizing).
        IWHSK(WHSK).approve(address(vault), 0.01 ether);
        IMockUSDT(MOCK_USDT).approve(address(vault), 150e6);
        vault.deposit(WHSK, 0.01 ether);
        vault.deposit(MOCK_USDT, 150e6);

        uint256 usdtBefore = IMockUSDT(MOCK_USDT).balanceOf(address(vault));
        uint256 amountIn = 0.001 ether; // 10% of WHSK balance (max allowed)
        uint256 twapOut = vault.twapQuote(amountIn, WHSK, MOCK_USDT);
        console.log("TWAP quote for 0.001 WHSK (USDT):", twapOut);
        require(twapOut > 0, "empty TWAP quote");

        // minOut = ceil(95% of TWAP): the vault requires minOut >= 95% of
        // TWAP exactly, so a floored 95% (73 for a 77 quote) reverts.
        uint256 out = vault.executeTrade(WHSK, MOCK_USDT, amountIn, (twapOut * 95 + 99) / 100);
        assertGt(out, 0);
        assertGt(IMockUSDT(MOCK_USDT).balanceOf(address(vault)), usdtBefore);
        console.log("Live trade executed, USDT received:", out);
    }

    function test_forkOversizedTradeReverts() public {
        vm.deal(address(this), 1 ether);
        IWHSK(WHSK).deposit{value: 0.1 ether}();
        IWHSK(WHSK).approve(address(vault), 0.1 ether);
        vault.deposit(WHSK, 0.1 ether);
        vm.expectRevert(AgentVault.TradeTooLarge.selector);
        vault.executeTrade(WHSK, MOCK_USDT, 0.02 ether, 0);
    }
}
