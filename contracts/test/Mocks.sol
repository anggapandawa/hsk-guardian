// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/// @notice Mintable mock ERC20 for unit tests.
contract MockERC20 is ERC20 {
    uint8 private _decimals;

    constructor(string memory name_, string memory symbol_, uint8 decimals_) ERC20(name_, symbol_) {
        _decimals = decimals_;
    }

    function decimals() public view override returns (uint8) {
        return _decimals;
    }

    function mint(address to, uint256 amount) external {
        _mint(to, amount);
    }
}

/// @notice Mock Uniswap V3 pool: fixed tick 0 (price 1:1), TWAP always 0.
contract MockPool {
    address public immutable token0_;
    address public immutable token1_;
    uint24 public immutable fee_;

    constructor(address token0, address token1, uint24 fee_) {
        token0_ = token0;
        token1_ = token1;
        fee_ = fee_;
    }

    function token0() external view returns (address) {
        return token0_;
    }

    function token1() external view returns (address) {
        return token1_;
    }

    function fee() external view returns (uint24) {
        return fee_;
    }

    function slot0()
        external
        pure
        returns (
            uint160 sqrtPriceX96,
            int24 tick,
            uint16 observationIndex,
            uint16 observationCardinality,
            uint16 observationCardinalityNext,
            uint8 feeProtocol,
            bool unlocked
        )
    {
        return (uint160(1) << 96, 0, 0, 1, 1, 0, true);
    }

    function observe(uint32[] calldata)
        external
        pure
        returns (int56[] memory tickCumulatives, uint160[] memory secondsPerLiquidityCumulativeX128s)
    {
        tickCumulatives = new int56[](2);
        secondsPerLiquidityCumulativeX128s = new uint160[](2);
        tickCumulatives[0] = 0;
        tickCumulatives[1] = 0;
        secondsPerLiquidityCumulativeX128s[0] = 0;
        secondsPerLiquidityCumulativeX128s[1] = 0;
    }

    function liquidity() external pure returns (uint128) {
        return 1e18;
    }

    /// @notice Mock pool.swap: 1:1, via the standard V3 callback pattern.
    ///  Calls back the caller (the vault) to collect tokenIn, then pays
    ///  tokenOut 1:1 from the pool's own balance.
    function swap(address recipient, bool zeroForOne, int256 amountSpecified, uint160, bytes calldata data)
        external
        returns (int256 amount0, int256 amount1)
    {
        address tokenIn = zeroForOne ? token0_ : token1_;
        address tokenOut = zeroForOne ? token1_ : token0_;
        uint256 amountIn = uint256(amountSpecified);
        IUniswapV3SwapCallback(msg.sender).uniswapV3SwapCallback(
            zeroForOne ? int256(amountIn) : int256(0),
            zeroForOne ? int256(0) : int256(amountIn),
            data
        );
        IERC20(tokenOut).transfer(recipient, amountIn);
        amount0 = zeroForOne ? int256(amountIn) : -int256(amountIn);
        amount1 = zeroForOne ? -int256(amountIn) : int256(amountIn);
    }
}

/// @notice Mock V3 factory: always returns the mock pool.
contract MockFactory {
    address public immutable pool;

    constructor(address pool_) {
        pool = pool_;
    }

    function getPool(address, address, uint24) external view returns (address) {
        return pool;
    }
}

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IUniswapV3SwapCallback} from "@uniswap/v3-core/contracts/interfaces/callback/IUniswapV3SwapCallback.sol";
