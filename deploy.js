const { ethers } = require("ethers");

async function deployContract() {
    const provider = new ethers.providers.JsonRpcProvider("http://localhost:8545");
    const privateKey = "0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80"; // Anvil default
    const wallet = new ethers.Wallet(privateKey, provider);
    
    const contractArtifact = require("./artifacts/src/RooyC2.sol/RooyC2.json");
    const factory = new ethers.ContractFactory(contractArtifact.abi, contractArtifact.bytecode, wallet);
    
    console.log("Deploying contract...");
    const contract = await factory.deploy("http://localhost:8000");
    await contract.deployed();
    
    console.log("✅ Contract deployed to:", contract.address);
    return contract.address;
}

deployContract().catch(console.error);
