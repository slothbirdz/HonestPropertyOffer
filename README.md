# Honest Property Offer

**Private sealed-bid real estate auctions powered by Fully Homomorphic Encryption**

A decentralized property bidding system built on Zama's FHEVM where buyers submit encrypted bids, and the seller only sees the winning offer. All bids remain completely private on-chain until the seller chooses to decrypt the best one.

## 🎯 Description

Honest Property Offer revolutionizes real estate auctions by leveraging Fully Homomorphic Encryption (FHE) to create a truly fair and private bidding process.

**How it works:**
1. **Buyers** encrypt their bid amounts locally using ZAMA's FHE SDK
2. **Smart contract** compares encrypted bids homomorphically without decryption
3. **Seller** can only decrypt and view the highest bid (not all bids)
4. **Winner** is revealed when seller decrypts the best offer

**Key Features:**
- ✅ **Complete Privacy**: All bids remain encrypted on-chain
- ✅ **Fair Competition**: Contract automatically tracks the best offer without revealing others
- ✅ **Seller Control**: Only the seller (contract owner) can decrypt the winning bid
- ✅ **Transparent Process**: Encrypted handles are publicly verifiable
- ✅ **No Intermediaries**: Fully decentralized sealed-bid auction

## 📍 Contract Address

**Sepolia Testnet:**
```
0x58b844149DF6E5e72fb25E5eb6d8FE0fd9bfBcFD
```

🔍 **View on Etherscan:** [https://sepolia.etherscan.io/address/0x58b844149DF6E5e72fb25E5eb6d8FE0fd9bfBcFD](https://sepolia.etherscan.io/address/0x58b844149DF6E5e72fb25E5eb6d8FE0fd9bfBcFD)

## 📋 Prerequisites

- **Node.js** v20+
- **npm** v7.0.0+
- **MetaMask** or any Web3 wallet
- **Sepolia ETH** (get from [faucet](https://sepoliafaucet.com/))

## 🚀 Installation

```bash
# Clone the repository
git clone https://github.com/OlehK25/honest-property-offer.git
cd honest-property-offer

# Install dependencies
npm install

# Set up environment variables (for deployment)
npx hardhat vars set MNEMONIC          # Your 12-word seed phrase
npx hardhat vars set PRIVATE_KEY       # Your MetaMask Private Key
npx hardhat vars set INFURA_API_KEY    # For Sepolia network access
```

## 🏗️ How to Launch

### Backend (Smart Contract)

#### 1. Compile the Contract

```bash
npx hardhat compile
```

Expected output:
```
Compiled 1 Solidity file successfully
```

#### 2. Run Tests (Optional)

```bash
npm run test
```

#### 3. Deploy to Sepolia Testnet

```bash
npx hardhat deploy --network sepolia
```

Expected output:
```
Deploying HonestPropertyOffer...
Deployed at: 0x...
```

⚠️ **Important:** After deployment, update the contract address in `frontend/public/index.html` (line 956)

### Frontend (Web UI)

#### Method 1: Using Python

```bash
# Navigate to frontend directory
cd frontend/public

# Start local server
python3 -m http.server 8080

# Open browser
# http://localhost:8080
```

#### Method 2: Using Node.js http-server

```bash
# Install http-server globally (first time only)
npm install -g http-server

# Serve frontend
npx http-server frontend/public -p 8080

# Open browser
# http://localhost:8080
```

## 🔨 How to Deploy the Contract

### Quick Deployment Guide

```bash
# 1. Clean previous builds
npx hardhat clean

# 2. Compile contracts
npx hardhat compile

# 3. Deploy to Sepolia
npx hardhat deploy --network sepolia

# 4. Copy the deployed address from output
# Example: "Deployed at: 0x58b844149DF6E5e72fb25E5eb6d8FE0fd9bfBcFD"

# 5. Update frontend config
# Edit frontend/public/index.html
# Find line 956: CONTRACT_ADDRESS: "0x58b844149DF6E5e72fb25E5eb6d8FE0fd9bfBcFD"
# Replace with your new address
```

### Verify Contract on Etherscan (Optional)

```bash
npx hardhat verify --network sepolia 0x58b844149DF6E5e72fb25E5eb6d8FE0fd9bfBcFD
```

## 💡 Example Commands & Usage

### 🛒 As a Buyer (Place a Bid)

**Via Web UI:**

1. **Connect Wallet**
   - Click "Connect Wallet"
   - Approve MetaMask connection
   - Ensure you're on Sepolia network

2. **Encrypt Your Bid**
   - Navigate to "Buyer — Place Bid" tab
   - Enter bid amount (e.g., `1000000` wei)
   - Click "🔒 Encrypt Bid Locally"
   - Wait for encrypted handle to appear

3. **Submit Encrypted Bid**
   - Click "📤 Place Bid On-Chain"
   - Confirm transaction in MetaMask
   - Wait for confirmation

4. **View Your Bid Handle**
   - Click "📋 Get My Bid Handle"
   - Your encrypted bid handle will be displayed

**Example Flow:**
```
1. Bid Amount: 1000000
2. Encrypt → Handle: 0x7b3f4e2a9c8d1f6e...
3. Submit → Tx: 0x9a8b7c6d5e4f3a2b...
4. Confirmed → Block: 5234567
```

### 🔑 As a Seller (View Best Offer)

**Via Web UI:**

1. **Connect as Owner**
   - Connect wallet (must be contract deployer)
   - Switch to "Seller — View Best Offer" tab

2. **Fetch Best Offer Handles**
   - Click "📊 Get Best Offer Handles"
   - Both amount and bidder handles will appear

3. **Decrypt Best Offer (Private)**
   - Click "🔓 User Decrypt (EIP-712)"
   - Sign EIP-712 message in MetaMask
   - View decrypted amount and winning bidder address

4. **Publish or Share (Optional)**
   - Click "🌐 Make Publicly Decryptable" to make result public
   - OR enter address and click "🔑 Grant Decryption Access" to share with specific user

**Example Flow:**
```
1. Fetch Handles →
   - Amount: 0x3e5f7a9b2c4d8e1f...
   - Bidder: 0x8d4c2a1f9e7b5d3c...

2. Decrypt →
   - Best Bid: 1000000
   - Winning Bidder: 0x742d35Cc6634C0532925a3b844Bc9e7595f0bEb

3. Publish → Tx confirmed
```


## 📊 Contract Functions

### 👤 Buyer Functions (Anyone)

| Function | Description | Parameters |
|----------|-------------|------------|
| `placeBid(externalEuint32, bytes)` | Submit encrypted bid | `encryptedBid`, `attestation` |
| `getMyBidHandle()` | Get your encrypted bid handle | None |

### 🔑 Seller Functions (Owner Only)

| Function | Description | Parameters |
|----------|-------------|------------|
| `getBestHandles()` | Get best offer handles | None |
| `publishBestOffer()` | Make best offer publicly decryptable | None |
| `grantAccessToBest(address)` | Grant decryption access to address | `to` |

### 📖 View Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `owner()` | Get contract owner address | `address` |
| `getBestHandles()` | Get best amount & bidder handles | `(bytes32, bytes32)` |
| `getMyBidHandle()` | Get caller's bid handle | `bytes32` |

## 🎨 UI Screenshots

### Buyer Flow — Encrypt & Submit Bid
*Buyers encrypt their bids locally and submit them to the contract*

<img width="1920" height="919" alt="image" src="https://github.com/user-attachments/assets/40b1788f-f6d0-405c-80cc-4082b781cc47" />

### Seller Flow — Decrypt Best Offer
*Seller views and decrypts the winning bid privately using EIP-712*

<img width="1920" height="919" alt="image" src="https://github.com/user-attachments/assets/7bd995ab-4b25-4dcf-a040-677d98364f38" />


## 🛠️ Technology Stack

| Component | Technology |
|-----------|-----------|
| **Smart Contracts** | Solidity 0.8.24+ |
| **FHE Framework** | Zama FHEVM |
| **Development** | Hardhat, TypeScript |
| **Frontend** | Vanilla JavaScript, Ethers.js v6 |
| **Encryption** | Zama Relayer SDK v0.2.0 |
| **Network** | Ethereum Sepolia Testnet |
| **Styling** | Custom CSS (Glassmorphism) |

## 🏗️ Project Structure

```
honest-property-offer/
├── contracts/
│   └── HonestPropertyOffer.sol    # Main FHE sealed-bid contract
├── deploy/
│   └── 00_deploy.ts                # Deployment script
├── frontend/
│   └── public/
│       └── index.html              # Single-page dApp
├── test/
│   └── HonestPropertyOffer.test.ts # Contract tests
├── hardhat.config.ts               # Hardhat configuration
├── package.json                    # Dependencies
└── README.md                       # This file
```

## 🔐 Security Considerations

- ✅ **FHE Operations**: All bid comparisons happen homomorphically without decryption
- ✅ **Access Control**: Only contract owner can decrypt best offer
- ✅ **EIP-712 Signatures**: Secure user decryption with typed data signing
- ✅ **ACL Management**: Proper permission handling via `FHE.allow()` and `FHE.allowThis()`

## 📚 Resources

- **FHEVM Documentation**: [https://docs.zama.ai/fhevm](https://docs.zama.ai/fhevm)
- **Zama Protocol Guides**: [https://docs.zama.ai/protocol](https://docs.zama.ai/protocol)
- **Relayer SDK Docs**: [https://docs.zama.ai/protocol/solidity-guides/development-guide/relayer-sdk](https://docs.zama.ai/protocol/solidity-guides/development-guide/relayer-sdk)
- **Hardhat Documentation**: [https://hardhat.org/getting-started/](https://hardhat.org/getting-started/)
- **Sepolia Faucet**: [https://sepoliafaucet.com/](https://sepoliafaucet.com/)
- **Ethers.js v6 Docs**: [https://docs.ethers.org/v6/](https://docs.ethers.org/v6/)

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## 📄 License

BSD-3-Clause-Clear License

---

**Built with ❤️ using Zama FHEVM — Privacy-Preserving Sealed-Bid Auctions on Ethereum**

🔒 **Private** • ⚡ **Fast** • 🌐 **Decentralized**