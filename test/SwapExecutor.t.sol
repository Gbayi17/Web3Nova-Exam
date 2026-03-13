// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/SwapExecutor.sol";

contract MockUSDC {
    mapping(address => uint256) public balanceOf;

    function mint(address to, uint256 amount) external {
        balanceOf[to] += amount;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}

contract MockRouter {
    address private _weth = address(0x1);
    MockUSDC private _usdc;

    constructor(address usdc_) { _usdc = MockUSDC(usdc_); }

    function WETH() external view returns (address) { return _weth; }

    function swapExactETHForTokens(
        uint256 amountOutMin, address[] calldata, address to, uint256
    ) external payable returns (uint256[] memory amounts) {
        _usdc.mint(to, 2000e6);
        amounts = new uint256[](2);
    }
}

contract SwapExecutorTest is Test {
    SwapExecutor executor;
    MockUSDC usdc;
    MockRouter router;
    address alice = makeAddr("alice");

    function setUp() public {
        usdc = new MockUSDC();
        router = new MockRouter(address(usdc));
        executor = new SwapExecutor(address(router), address(usdc));
        vm.deal(alice, 10 ether);
    }

    function test_CreateAndExecuteSwap() public {
        vm.startPrank(alice);
        uint256 id = executor.createSwapRequest(1 ether, 1900e6);
        executor.executeSwap{value: 1 ether}(id);
        vm.stopPrank();

        assertEq(usdc.balanceOf(alice), 2000e6);
    }
}