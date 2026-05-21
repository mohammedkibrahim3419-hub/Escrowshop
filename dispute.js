require("dotenv").config();
const {ethers} = require("ethers");
const compiled = require("./compiled.json");
const CONTRACT = "0x4Af6502eee3220Bb1B263eBc523B2DE2aBc7F3d1";
async function main(){
  const p = new ethers.JsonRpcProvider(process.env.RPC_URL);
  const w = new ethers.Wallet(process.env.PRIVATE_KEY, p);
  console.log("Wallet:", w.address);
  const shop = new ethers.Contract(CONTRACT, compiled.abi, w);
  const amount = ethers.parseUnits("1", 6);
  console.log("Creating order...");
  const tx1 = await shop.createOrder(w.address, {value: amount});
  const r1 = await tx1.wait();
  console.log("Order created! TX:", r1.hash);
  const orderId = 1;
  console.log("Raising dispute on order", orderId, "...");
  const tx2 = await shop.raiseDispute(orderId);
  const r2 = await tx2.wait();
  console.log("Dispute raised! TX:", r2.hash);
  console.log("Resolving dispute in favor of buyer...");
  const tx3 = await shop.resolveDispute(orderId, true);
  const r3 = await tx3.wait();
  console.log("Dispute resolved! Buyer refunded. TX:", r3.hash);
  console.log("Full dispute cycle done!");
}
main().catch(console.error);