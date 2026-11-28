// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {Pausable} from "@openzeppelin/contracts/utils/Pausable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IUniswapV3Factory} from "@uniswap/v3-core/contracts/interfaces/IUniswapV3Factory.sol";
import {IUniswapV3Pool} from "@uniswap/v3-core/contracts/interfaces/IUniswapV3Pool.sol";
import {IUniswapV3SwapCallback} from "@uniswap/v3-core/contracts/interfaces/callback/IUniswapV3SwapCallback.sol";
import {TickMath} from "./libraries/TickMath.sol";
import {FullMath} from "./libraries/FullMath.sol";

/// @title HSK Guardian — AgentVault
/// @notice A savings/trading vault on HSK Chain testnet whose keeper (an off-chain
///  agent) may trade on HSKSwap, but only inside hard on-chain guardrails:
///  allowlisted tokens + pool, max 10% of vault per trade, max 1% slippage vs the
///  5-minute TWAP, max 2% daily loss vs the day-start value, 5-minute cooldown,
///  and an owner circuit breaker (pause).
/// @dev Price reference is the pool TWAP (OracleLibrary.consult, 5 min), with a
///  fallback to the current spot tick if TWAP observation is unavailable
///  (e.g. pool observation cardinality too low). The keeper quotes off-chain
///  via QuoterV2 and passes amountOutMinimum; the vault verifies that minimum
///  against the TWAP and verifies the actual received amount after the swap.
///  No Quoter call is made on-chain (Quoter is an off-chain quoting tool).
/// @dev Swaps go DIRECTLY to the pool (pool.swap + uniswapV3SwapCallback).
///  HSKSwap's SwapRouter02 on testnet does NOT expose the V3 swap entry
///  points (exactInputSingle/exactInput selectors are absent from its
///  deployed bytecode — verified 27 Nov 2026), so the router is unusable.
///  Direct pool swaps are the canonical V3 pattern and remove the dependency.
contract AgentVault is Ownable, Pausable, ReentrancyGuard, IUniswapV3SwapCallback {
    using SafeERC20 for IERC20;

    IUniswapV3Factory public immutable factory;
    IUniswapV3Pool public immutable pool;
    address public immutable token0; // lower address of the pair
    address public immutable token1;
    address public immutable whsk; // wrapped native HSK (18 dec)
    address public immutable usdt; // MockUSDT test token (6 dec)
    uint24 public immutable fee; // 3000 = 0.3%

    address public keeper;

    uint256 public maxTradeBps = 1000; // 10% of vault balance of input token
    uint256 public maxSlippageBps = 100; // 1% vs TWAP
    uint256 public maxDailyLossBps = 200; // 2% vs day-start value
    uint256 public cooldownSeconds = 300; // 5 minutes
    uint32 public twapSeconds = 300; // 5-minute TWAP

    uint256 public lastTradeAt;
    uint256 public dayIndex; // block.timestamp / 1 days
    uint256 public dayStartValue; // vault value in USDT (6 dec) at first trade of the day

    event TradeExecuted(
        address indexed keeper,
        address indexed tokenIn,
        address indexed tokenOut,
        uint256 amountIn,
        uint256 amountOut
    );
    event Deposit(address indexed from, address indexed token, uint256 amount);
    event Withdraw(address indexed to, address indexed token, uint256 amount);
    event KeeperUpdated(address indexed keeper);
    event ParamsUpdated(string param, uint256 value);

    error NotKeeper();
    error NotPool();
    error TokenNotAllowlisted();
    error PoolNotFound();
    error TradeTooLarge();
    error CooldownActive();
    error SlippageTooHigh();
    error DailyLossLimit();
    error InsufficientOutput();

    modifier onlyKeeper() {
        if (msg.sender != keeper) revert NotKeeper();
        _;
    }

    constructor(
        address factory_,
        address whsk_,
        address usdt_,
        uint24 fee_,
        address keeper_
    ) Ownable(msg.sender) {
        factory = IUniswapV3Factory(factory_);
        whsk = whsk_;
        usdt = usdt_;
        fee = fee_;
        address pool_ = factory_.code.length == 0
            ? address(0)
            : IUniswapV3Factory(factory_).getPool(whsk_, usdt_, fee_);
        if (pool_ == address(0)) revert PoolNotFound();
        pool = IUniswapV3Pool(pool_);
        token0 = IUniswapV3Pool(pool_).token0();
        token1 = IUniswapV3Pool(pool_).token1();
        keeper = keeper_;
        // Sentinel so the first trade always records the day-start value
        // (day 0 on a fresh chain would otherwise collide with the default 0).
        dayIndex = type(uint256).max;
    }

    // ---- funding ----

    function deposit(address token, uint256 amount) external {
        if (token != whsk && token != usdt) revert TokenNotAllowlisted();
        IERC20(token).safeTransferFrom(msg.sender, address(this), amount);
        emit Deposit(msg.sender, token, amount);
    }

    function withdraw(address token, uint256 amount, address to) external onlyOwner {
        IERC20(token).safeTransfer(to, amount);
        emit Withdraw(to, token, amount);
    }

    // ---- admin ----

    function setKeeper(address keeper_) external onlyOwner {
        keeper = keeper_;
        emit KeeperUpdated(keeper_);
    }

    function setMaxTradeBps(uint256 v) external onlyOwner {
        require(v > 0 && v <= 5000, "bps range");
        maxTradeBps = v;
        emit ParamsUpdated("maxTradeBps", v);
    }

    function setMaxSlippageBps(uint256 v) external onlyOwner {
        require(v <= 1000, "bps range");
        maxSlippageBps = v;
        emit ParamsUpdated("maxSlippageBps", v);
    }

    function setMaxDailyLossBps(uint256 v) external onlyOwner {
        require(v <= 1000, "bps range");
        maxDailyLossBps = v;
        emit ParamsUpdated("maxDailyLossBps", v);
    }

    function setCooldown(uint256 v) external onlyOwner {
        cooldownSeconds = v;
        emit ParamsUpdated("cooldownSeconds", v);
    }

    function pause() external onlyOwner {
        _pause();
    }

    function unpause() external onlyOwner {
        _unpause();
    }

    // ---- pricing (TWAP, spot fallback) ----

    /// @notice 5-minute TWAP tick, falling back to the current spot tick when
    ///  the pool cannot serve the observation (low observation cardinality).
    function meanTick() public view returns (int24) {
        try IUniswapV3Pool(pool).observe(_secondsAgos()) returns (
            int56[] memory tickCumulatives,
            uint160[] memory
        ) {
            int56 delta = tickCumulatives[1] - tickCumulatives[0];
            int24 tick = int24(delta / int56(uint56(twapSeconds)));
            if (delta < 0 && (delta % int56(uint56(twapSeconds)) != 0)) tick--;
            return tick;
        } catch {
            (, int24 tick, , , , , ) = IUniswapV3Pool(pool).slot0();
            return tick;
        }
    }

    function _secondsAgos() internal view returns (uint32[] memory s) {
        s = new uint32[](2);
        s[0] = twapSeconds;
        s[1] = 0;
    }

    /// @notice Expected output of `amountIn` of `tokenIn` for `tokenOut` at the TWAP price.
    function twapQuote(uint256 amountIn, address tokenIn, address tokenOut)
        public
        view
        returns (uint256)
    {
        return _getQuoteAtTick(meanTick(), uint128(amountIn), tokenIn, tokenOut);
    }

    /// @notice Same math as Uniswap's OracleLibrary.getQuoteAtTick, vendored
    ///  here because the periphery library targets solc <0.8.
    function _getQuoteAtTick(int24 tick, uint128 baseAmount, address baseToken, address quoteToken)
        internal
        pure
        returns (uint256 quoteAmount)
    {
        uint160 sqrtRatioX96 = TickMath.getSqrtRatioAtTick(tick);
        if (sqrtRatioX96 <= type(uint128).max) {
            uint256 ratioX192 = uint256(sqrtRatioX96) * sqrtRatioX96;
            quoteAmount = baseToken < quoteToken
                ? FullMath.mulDiv(ratioX192, baseAmount, 1 << 192)
                : FullMath.mulDiv(1 << 192, baseAmount, ratioX192);
        } else {
            uint256 ratioX128 = FullMath.mulDiv(sqrtRatioX96, sqrtRatioX96, 1 << 64);
            quoteAmount = baseToken < quoteToken
                ? FullMath.mulDiv(ratioX128, baseAmount, 1 << 128)
                : FullMath.mulDiv(1 << 128, baseAmount, ratioX128);
        }
    }

    /// @notice Total vault value in USDT terms (6 decimals) at the TWAP price.
    function vaultValue() public view returns (uint256) {
        uint256 usdtBal = IERC20(usdt).balanceOf(address(this));
        uint256 whskBal = IERC20(whsk).balanceOf(address(this));
        if (whskBal == 0) return usdtBal;
        return usdtBal + twapQuote(whskBal, whsk, usdt);
    }

    // ---- trading ----

    /// @notice Execute one guardrailed swap directly against the pool.
    /// @param tokenIn Token to sell (WHSK or MockUSDT).
    /// @param tokenOut Token to buy (the other one).
    /// @param amountIn Amount of tokenIn to sell.
    /// @param amountOutMinimum Minimum acceptable output, quoted off-chain by
    ///  the keeper via QuoterV2. The vault additionally requires it to be
    ///  within maxSlippageBps of the TWAP-expected output.
    function executeTrade(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 amountOutMinimum
    ) external onlyKeeper whenNotPaused nonReentrant returns (uint256 amountOut) {
        _checkTrade(tokenIn, tokenOut, amountIn);
        uint256 twapExpected = _checkSlippageAndDailyLoss(tokenIn, tokenOut, amountIn, amountOutMinimum);

        // Execute the swap directly on the pool; the vault itself is the
        // recipient and pays the input tokens via uniswapV3SwapCallback.
        uint256 balanceBefore = IERC20(tokenOut).balanceOf(address(this));
        amountOut = _swap(tokenIn, amountIn);
        uint256 received = IERC20(tokenOut).balanceOf(address(this)) - balanceBefore;
        if (received < amountOutMinimum) revert InsufficientOutput();

        lastTradeAt = block.timestamp;
        emit TradeExecuted(msg.sender, tokenIn, tokenOut, amountIn, received);
    }

    /// @notice Single-hop exact-input swap against the pool.
    function _swap(address tokenIn, uint256 amountIn) internal returns (uint256 amountOut) {
        bool zeroForOne = tokenIn == token0;
        // The pool requires a real price limit (0 is rejected with SPL);
        // use the widest allowed limit, as the periphery router does.
        (int256 amount0Delta, int256 amount1Delta) = pool.swap(
            address(this),
            zeroForOne,
            int256(amountIn),
            zeroForOne ? TickMath.MIN_SQRT_RATIO + 1 : TickMath.MAX_SQRT_RATIO - 1,
            abi.encode(tokenIn)
        );
        // The output delta is negative; the received amount is its absolute value.
        amountOut = uint256(-(zeroForOne ? amount1Delta : amount0Delta));
    }

    /// @notice V3 swap callback: the pool calls this to collect the input
    ///  tokens. Only the pool may call it; it pays exactly the positive
    ///  delta of the token being sold.
    function uniswapV3SwapCallback(int256 amount0Delta, int256 amount1Delta, bytes calldata data)
        external
        override
    {
        if (msg.sender != address(pool)) revert NotPool();
        address tokenIn = abi.decode(data, (address));
        int256 amountToPay = tokenIn == token0 ? amount0Delta : amount1Delta;
        if (amountToPay > 0) IERC20(tokenIn).safeTransfer(address(pool), uint256(amountToPay));
    }

    function _checkTrade(address tokenIn, address tokenOut, uint256 amountIn) internal view {
        if ((tokenIn != whsk && tokenIn != usdt) || (tokenOut != whsk && tokenOut != usdt) || tokenIn == tokenOut)
            revert TokenNotAllowlisted();
        if (amountIn == 0) revert TradeTooLarge();
        uint256 balanceIn = IERC20(tokenIn).balanceOf(address(this));
        if (amountIn * 10_000 > balanceIn * maxTradeBps) revert TradeTooLarge();
        if (lastTradeAt != 0 && block.timestamp < lastTradeAt + cooldownSeconds) revert CooldownActive();
    }

    /// @notice TWAP slippage check + daily-loss check. Returns the TWAP-expected output.
    function _checkSlippageAndDailyLoss(
        address tokenIn,
        address tokenOut,
        uint256 amountIn,
        uint256 amountOutMinimum
    ) internal returns (uint256 twapExpected) {
        // 1% slippage vs TWAP: the keeper's minimum must be at least 99% of
        // the TWAP-expected output (mean-reversion trades satisfy this, because
        // they execute at a spot price better than the TWAP).
        twapExpected = twapQuote(amountIn, tokenIn, tokenOut);
        if (amountOutMinimum * 10_000 < twapExpected * (10_000 - maxSlippageBps))
            revert SlippageTooHigh();

        // Daily loss: the quoted post-trade value must stay within
        // maxDailyLossBps of the day-start value.
        uint256 day = block.timestamp / 1 days;
        if (day != dayIndex) {
            dayIndex = day;
            dayStartValue = vaultValue();
        }
        uint256 valueBefore = vaultValue();
        uint256 valueIn = tokenIn == usdt ? amountIn : twapQuote(amountIn, whsk, usdt);
        uint256 expectedOutUsdt = tokenOut == usdt
            ? twapExpected
            : twapQuote(twapExpected, whsk, usdt);
        uint256 expectedAfter = valueBefore - valueIn + expectedOutUsdt;
        if (expectedAfter * 10_000 < dayStartValue * (10_000 - maxDailyLossBps))
            revert DailyLossLimit();
    }
}
