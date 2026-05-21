require("dotenv").config();
const {ethers,ContractFactory} = require("ethers");
const compiled = require("./compiled.json");
const EURC = "0x89B50855Aa3bE2F677cD6303Cec089B5F319D72a";
async function main(){
const p = new ethers.JsonRpcProvider(process.env.RPC_URL);
const w = new ethers.Wallet(process.env.PRIVATE_KEY, p);
console.log("From:", w.address);
const f = new ContractFactory(compiled.abi, compiled.bytecode, w);
console.log("Deploying...");
const c = await f.deploy(250, EURC);
console.log("TX:", c.deploymentTransaction().hash);
await c.waitForDeployment();
console.log("Deployed at:", await c.getAddress());
}
main().catch(console.error);