require("dotenv").config();
const {ethers} = require("ethers");
const compiled = require("./compiled.json");
const CONTRACT = "0x4Af6502eee3220Bb1B263eBc523B2DE2aBc7F3d1";
async function main(){
  const p = new ethers.JsonRpcProvider(process.env.RPC_URL);
  const w = new ethers.Wallet(process.env.PRIVATE_KEY, p);
  console.log("Wallet:", w.address);
  const bal = await p.getBalance(w.address);
  console.log("Balance:", ethers.formatUnits(bal, 6), "USDC");
  const shop = new ethers.Contract(CONTRACT, compiled.abi, w);
  const amount = ethers.parseUnits("1", 6);
  console.log("Creating order with 1 USDC...");
  const tx = await shop.createOrder(w.address, {value: amount});
  const receipt = await tx.wait();
  console.log("Order created! TX:", receipt.hash);
  console.log("Confirming delivery...");
  const tx2 = await shop.confirmDelivery(0);
  await tx2.wait();
  console.log("Order complete! Full cycle done.");
}
main().catch(console.error);