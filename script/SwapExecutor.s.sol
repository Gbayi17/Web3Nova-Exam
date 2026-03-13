// 
// 0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/SwapExecutor.sol";

contract DeploySwapExecutor is Script {
    address constant UNISWAP_V2_ROUTER = 0xeE567Fe1712Faf6149d80dA1E6934E354124CfE3;
    address constant USDC_SEPOLIA = 0x1c7D4B196Cb0C7B01d743Fbc6116a902379C7238;

    function run() external {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerKey);
        new SwapExecutor(UNISWAP_V2_ROUTER, USDC_SEPOLIA);
        vm.stopBroadcast();
    }
}