// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;
interface IERC20 {
  function transferFrom(address from, address to, uint256 amount) external returns (bool);
  function transfer(address to, uint256 amount) external returns (bool);
}
contract EscrowShop {
  address payable public arbiter;
  uint256 public feeBps;
  address public eurc;
  enum Token { USDC, EURC }
  enum State { AWAITING_DELIVERY, COMPLETE, DISPUTED, REFUNDED, EXPIRED }
  struct Order {
    address payable buyer;
    address payable seller;
    uint256 amount;
    uint256 deadline;
    Token token;
    State state;
  }
  mapping(uint256 => Order) public orders;
  uint256 public orderCount;
  event OrderCreated(uint256 id, address buyer, address seller, uint256 amount, uint256 deadline, Token token);
  event OrderConfirmed(uint256 id);
  event OrderExpired(uint256 id);
  event DisputeRaised(uint256 id);
  event DisputeResolved(uint256 id, address winner);
  constructor(uint256 _feeBps, address _eurc) {
    arbiter = payable(msg.sender);
    feeBps = _feeBps;
    eurc = _eurc;
  }
  function _fee(uint256 amount) internal view returns (uint256) {
    return (amount * feeBps) / 10000;
  }
  function createOrderUSDC(address payable seller, uint256 durationSeconds) external payable returns (uint256) {
    require(msg.value > 0, "Send USDC");
    uint256 deadline = block.timestamp + durationSeconds;
    orders[orderCount] = Order(payable(msg.sender), seller, msg.value, deadline, Token.USDC, State.AWAITING_DELIVERY);
    emit OrderCreated(orderCount, msg.sender, seller, msg.value, deadline, Token.USDC);
    return orderCount++;
  }
  function createOrderEURC(address payable seller, uint256 amount, uint256 durationSeconds) external returns (uint256) {
    require(IERC20(eurc).transferFrom(msg.sender, address(this), amount), "Transfer failed");
    uint256 deadline = block.timestamp + durationSeconds;
    orders[orderCount] = Order(payable(msg.sender), seller, amount, deadline, Token.EURC, State.AWAITING_DELIVERY);
    emit OrderCreated(orderCount, msg.sender, seller, amount, deadline, Token.EURC);
    return orderCount++;
  }
  function confirmDelivery(uint256 id) external {
    Order storage o = orders[id];
    require(msg.sender == o.buyer, "Not buyer");
    require(o.state == State.AWAITING_DELIVERY, "Wrong state");
    require(block.timestamp <= o.deadline, "Order expired");
    o.state = State.COMPLETE;
    uint256 fee = _fee(o.amount);
    if(o.token == Token.USDC) {
      arbiter.transfer(fee);
      o.seller.transfer(o.amount - fee);
    } else {
      IERC20(eurc).transfer(arbiter, fee);
      IERC20(eurc).transfer(o.seller, o.amount - fee);
    }
    emit OrderConfirmed(id);
  }
  function claimExpired(uint256 id) external {
    Order storage o = orders[id];
    require(msg.sender == o.buyer, "Not buyer");
    require(o.state == State.AWAITING_DELIVERY, "Wrong state");
    require(block.timestamp > o.deadline, "Not expired");
    o.state = State.EXPIRED;
    if(o.token == Token.USDC) {
      o.buyer.transfer(o.amount);
    } else {
      IERC20(eurc).transfer(o.buyer, o.amount);
    }
    emit OrderExpired(id);
  }
  function raiseDispute(uint256 id) external {
    Order storage o = orders[id];
    require(msg.sender == o.buyer || msg.sender == o.seller, "Not party");
    require(o.state == State.AWAITING_DELIVERY, "Wrong state");
    o.state = State.DISPUTED;
    emit DisputeRaised(id);
  }
  function resolveDispute(uint256 id, bool favorBuyer) external {
    require(msg.sender == arbiter, "Not arbiter");
    Order storage o = orders[id];
    require(o.state == State.DISPUTED, "Not disputed");
    address payable winner = favorBuyer ? o.buyer : o.seller;
    o.state = favorBuyer ? State.REFUNDED : State.COMPLETE;
    uint256 fee = _fee(o.amount);
    if(o.token == Token.USDC) {
      arbiter.transfer(fee);
      winner.transfer(o.amount - fee);
    } else {
      IERC20(eurc).transfer(arbiter, fee);
      IERC20(eurc).transfer(winner, o.amount - fee);
    }
    emit DisputeResolved(id, winner);
  }
  function updateFee(uint256 _feeBps) external {
    require(msg.sender == arbiter, "Not arbiter");
    require(_feeBps <= 1000, "Max 10%");
    feeBps = _feeBps;
  }
}