# 🐄 Livestock Ownership NFTs

A Clarity smart contract for tokenizing livestock ownership with comprehensive metadata tracking and co-investment capabilities.

## 🚀 Features

- **🏷️ NFT Minting**: Create unique tokens for individual livestock
- **📊 Rich Metadata**: Track breed, age, health score, weight, location, and vaccination records
- **💰 Marketplace**: List and sell livestock tokens
- **🤝 Co-Investment**: Allow multiple investors to own shares in livestock
- **🔄 Dynamic Updates**: Update health scores, weight, and vaccination dates
- **🔍 Transparency**: Full ownership and investment tracking

## 📋 Contract Functions

### Core NFT Functions

#### `mint-livestock`
```clarity
(mint-livestock breed age health-score weight location vaccination-date recipient)
```
Mint a new livestock NFT with complete metadata.

**Parameters:**
- `breed`: Animal breed (string, max 50 chars)
- `age`: Age in months
- `health-score`: Health rating (0-100)
- `weight`: Weight in kg
- `location`: Farm/location (string, max 100 chars)
- `vaccination-date`: Last vaccination block height
- `recipient`: Token recipient address

#### `transfer`
```clarity
(transfer token-id sender recipient)
```
Transfer ownership of a livestock token.

### 🛒 Marketplace Functions

#### `list-for-sale`
```clarity
(list-for-sale token-id price)
```
List livestock for sale at specified price in microSTX.

#### `buy-livestock`
```clarity
(buy-livestock token-id)
```
Purchase listed livestock, transferring STX and ownership.

#### `remove-listing`
```clarity
(remove-listing token-id)
```
Remove livestock from marketplace.

### 💹 Investment Functions

#### `invest-in-livestock`
```clarity
(invest-in-livestock token-id percentage)
```
Invest in livestock by purchasing a percentage share (1-50%).

### 📝 Update Functions

#### `update-health-score`
```clarity
(update-health-score token-id new-health-score)
```
Update the health score of livestock (owner only).

#### `update-weight`
```clarity
(update-weight token-id new-weight)
```
Update the weight of livestock (owner only).

#### `update-vaccination-date`
```clarity
(update-vaccination-date token-id new-vaccination-date)
```
Update vaccination records (owner only).

### 🔍 Read-Only Functions

#### `get-livestock-metadata`
```clarity
(get-livestock-metadata token-id)
```
Retrieve complete metadata for a livestock token.

#### `get-livestock-owner`
```clarity
(get-livestock-owner token-id)
```
Get the current owner of a livestock token.

#### `get-listing-details`
```clarity
(get-listing-details token-id)
```
Get marketplace listing information.

#### `get-co-investment`
```clarity
(get-co-investment token-id investor)
```
Get investment details for a specific investor.

#### `get-investment-totals`
```clarity
(get-investment-totals token-id)
```
Get total investment statistics for a livestock token.

## 🛠️ Usage Examples

### Minting a New Livestock Token
```clarity
(contract-call? .livestock-ownership-nfts mint-livestock 
  "Holstein Friesian" 
  u24 
  u85 
  u650 
  "Green Valley Farm, Texas" 
  u1000 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Investing in Livestock
```clarity
(contract-call? .livestock-ownership-nfts invest-in-livestock u1 u25)
```

### Listing for Sale
```clarity
(contract-call? .livestock-ownership-nfts list-for-sale u1 u5000000)
```

### Updating Health Records
```clarity
(contract-call? .livestock-ownership-nfts update-health-score u1 u90)
```

## 🧪 Testing

Run the test suite:
```bash
clarinet test
```

## 🚀 Deployment

Deploy to testnet:
```bash
clarinet deploy --testnet
```

Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

## 📊 Data Structure

### Livestock Metadata
```clarity
{
  breed: (string-ascii 50),
  age: uint,
  health-score: uint,
  weight: uint,
  location: (string-ascii 100),
  vaccination-date: uint,
  created-at: uint
}
```

### Co-Investment Record
```clarity
{
  percentage: uint,
  invested-amount: uint
}
```

## 🔒 Security Features

- **Ownership Verification**: All functions verify proper ownership before execution
- **Investment Limits**: Co-investment capped at 50% to prevent hostile takeovers
- **Duplicate Protection**: Prevents duplicate investments from same investor
- **Safe Transfers**: Uses Clarity's built-in NFT transfer mechanisms

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Submit a pull request

## 📄 License

MIT License - see LICENSE file for details.

---

Built with ❤️ for the future of livestock ownership and agricultural finance.
