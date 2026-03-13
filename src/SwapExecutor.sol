// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IUniswapV2Router02 {
    function swapExactETHForTokens(
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline
    ) external payable returns (uint256[] memory amounts);

    function WETH() external pure returns (address);
}

interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
}

contract SwapExecutor {

    IUniswapV2Router02 public immutable uniswapRouter;
    address public immutable usdcToken;
    address public immutable owner;
    uint256 public requestCount;

    struct SwapRequest {
        uint256 id;
        address requester;
        uint256 ethAmount;
        uint256 minUsdc;
        uint256 usdcReceived;
        uint256 createdAt;
        uint256 executedAt;
        bool executed;
    }

    mapping(uint256 => SwapRequest) public swapRequests;
    mapping(address => uint256[]) public userRequests;

    event SwapRequested(uint256 indexed requestId, address indexed requester, uint256 ethAmount, uint256 minUsdc, uint256 timestamp);
    event SwapExecuted(uint256 indexed requestId, address indexed requester, uint256 ethAmount, uint256 usdcReceived, uint256 timestamp);

    error ZeroEthAmount();
    error ZeroMinUsdc();
    error RequestNotFound(uint256 requestId);
    error AlreadyExecuted(uint256 requestId);
    error NotRequester(uint256 requestId, address caller);
    error InsufficientEthSent(uint256 required, uint256 sent);
    error SwapFailed();

    constructor(address _uniswapRouter, address _usdcToken) {
        require(_uniswapRouter != address(0), "Invalid router");
        require(_usdcToken != address(0), "Invalid USDC");
        uniswapRouter = IUniswapV2Router02(_uniswapRouter);
        usdcToken = _usdcToken;
        owner = msg.sender;
    }

    function createSwapRequest(uint256 ethAmount, uint256 minUsdc) external returns (uint256 requestId) {
        if (ethAmount == 0) revert ZeroEthAmount();
        if (minUsdc == 0) revert ZeroMinUsdc();

        requestId = ++requestCount;

        swapRequests[requestId] = SwapRequest({
            id: requestId,
            requester: msg.sender,
            ethAmount: ethAmount,
            minUsdc: minUsdc,
            usdcReceived: 0,
            createdAt: block.timestamp,
            executedAt: 0,
            executed: false
        });

        userRequests[msg.sender].push(requestId);

        emit SwapRequested(requestId, msg.sender, ethAmount, minUsdc, block.timestamp);
    }

    function executeSwap(uint256 requestId) external payable {
        SwapRequest storage req = swapRequests[requestId];

        if (req.id == 0) revert RequestNotFound(requestId);
        if (req.executed) revert AlreadyExecuted(requestId);
        if (req.requester != msg.sender) revert NotRequester(requestId, msg.sender);
        if (msg.value != req.ethAmount) revert InsufficientEthSent(req.ethAmount, msg.value);

        address[] memory path = new address[](2);
        path[0] = uniswapRouter.WETH();
        path[1] = usdcToken;

        uint256 usdcBefore = IERC20(usdcToken).balanceOf(address(this));

        uniswapRouter.swapExactETHForTokens{value: msg.value}(
            req.minUsdc,
            path,
            address(this),
            block.timestamp + 300
        );

        uint256 usdcReceived = IERC20(usdcToken).balanceOf(address(this)) - usdcBefore;
        if (usdcReceived == 0) revert SwapFailed();

        req.executed = true;
        req.executedAt = block.timestamp;
        req.usdcReceived = usdcReceived;

        IERC20(usdcToken).transfer(req.requester, usdcReceived);

        emit SwapExecuted(requestId, req.requester, req.ethAmount, usdcReceived, block.timestamp);
    }

    function getSwapRequest(uint256 requestId) external view returns (SwapRequest memory) {
        if (swapRequests[requestId].id == 0) revert RequestNotFound(requestId);
        return swapRequests[requestId];
    }

    function getUserRequestIds(address user) external view returns (uint256[] memory) {
        return userRequests[user];
    }

    function getUserSwapHistory(address user) external view returns (SwapRequest[] memory history) {
        uint256[] memory ids = userRequests[user];
        history = new SwapRequest[](ids.length);
        for (uint256 i = 0; i < ids.length; i++) {
            history[i] = swapRequests[ids[i]];
        }
    }

    receive() external payable {}
}