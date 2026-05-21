// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;
contract EscrowShop {
  address public arbiter;
  enum State { AWAITING_DELIVERY, COMPLETE, DISPUTED, REFUNDED }
  struct Order {
    address payable buyer;
    address payable seller;
    uint256 amount;
    State state;
  }
  mapping(uint256 => Order) public orders;
  uint256 public orderCount;
  event OrderCreated(uint256 id, address buyer, address seller, uint256 amount);
  event OrderConfirmed(uint256 id);
  event DisputeRaised(uint256 id);
  event DisputeResolved(uint256 id, address winner);
  constructor() { arbiter = msg.sender; }
  function createOrder(address payable seller) external payable returns (uint256) {
    require(msg.value > 0, "Send USDC");
    orders[orderCount] = Order(payable(msg.sender), seller, msg.value, State.AWAITING_DELIVERY);
    emit OrderCreated(orderCount, msg.sender, seller, msg.value);
    return orderCount++;
  }
  function confirmDelivery(uint256 id) external {
    Order storage o = orders[id];
    require(msg.sender == o.buyer, "Not buyer");
    require(o.state == State.AWAITING_DELIVERY, "Wrong state");
    o.state = State.COMPLETE;
    o.seller.transfer(o.amount);
    emit OrderConfirmed(id);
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
    winner.transfer(o.amount);
    emit DisputeResolved(id, winner);
  }
}