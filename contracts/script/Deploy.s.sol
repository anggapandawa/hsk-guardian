// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {AgentVault} from "../src/AgentVault.sol";

/// @notice Deploy AgentVault to HSK Chain testnet (chain 133).
/// @dev Run: forge script script/Deploy.s.sol:Deploy \
///        --rpc-url https://testnet.hsk.xyz --broadcast \
///        --private-key $DEPLOYER_PRIVATE_KEY
//  Addresses verified on-chain 27 Nov 2026 (see BUILD_LOG.md):
//  HSKSwap V3 Factory from @hskswap/sdk-core. The vault swaps DIRECTLY
//  with the pool (pool.swap) — the testnet SwapRouter02 does not expose
//  the V3 swap entry points, so no router is used.
contract Deploy is Script {
    address constant FACTORY = 0x2dC2c21D1049F786C535bF9d45F999dB5474f3A0;
    address constant WHSK = 0xCA8aAceEC5Db1e91B9Ed3a344bA026c4a2B3ebF6;
    address constant MOCK_USDT = 0x721E7Fa9fB2446bE07AB4a708254f4adcB70e4cf;
    uint24 constant FEE = 3000;

    function run() external {
        uint256 deployerKey = vm.envUint("DEPLOYER_PRIVATE_KEY");
        address keeper = vm.addr(deployerKey);
        vm.startBroadcast(deployerKey);
        AgentVault vault = new AgentVault(FACTORY, WHSK, MOCK_USDT, FEE, keeper);
        vm.stopBroadcast();
        console.log("AgentVault deployed at:", address(vault));
        console.log("Pool:", address(vault.pool()));
        console.log("Keeper:", vault.keeper());
        console.log("Dashboard: https://testnet-explorer.hskchain.net/address/%s", address(vault));
    }
}
