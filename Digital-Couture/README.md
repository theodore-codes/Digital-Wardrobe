# Digital Fashion NFT Smart Contract

A comprehensive Clarity smart contract for creating, managing, and trading digital fashion items as NFTs on the Stacks blockchain. This contract provides advanced features for fashion designers, collectors, and marketplace operations.

## Overview

The Digital Fashion NFT contract enables the creation and management of digital fashion items with detailed metadata, designer profiles, marketplace functionality, and royalty management. It supports various fashion categories and rarity levels while providing comprehensive tracking and analytics features.

## Features

### Core NFT Functionality
- Mint digital fashion items with detailed metadata
- Transfer ownership between users
- Approve token transfers and operators
- Token metadata storage and retrieval

### Fashion-Specific Features
- Five fashion categories: Clothing, Accessories, Footwear, Jewelry, Bags
- Five rarity levels: Common, Uncommon, Rare, Epic, Legendary
- Designer profile management with verification system
- Limited edition support with edition tracking
- Detailed item attributes and descriptions

### Marketplace Integration
- Built-in marketplace for listing and purchasing items
- Fixed price and auction support
- Automatic royalty distribution to designers
- Revenue tracking for designers
- Listing management (create, remove, purchase)

### Analytics and Tracking
- Fashion trend tracking by category and time period
- User collection management
- Designer statistics and revenue reports
- Popularity scoring based on rarity and activity

## Contract Constants

### Error Codes
- `ERR-NOT-AUTHORIZED` (401): Unauthorized operation
- `ERR-NOT-FOUND` (404): Resource not found
- `ERR-ALREADY-EXISTS` (409): Resource already exists
- `ERR-INVALID-INPUT` (400): Invalid input parameters
- `ERR-NOT-OWNER` (403): Not the owner of the resource
- `ERR-TRANSFER-FAILED` (500): Transfer operation failed
- `ERR-INSUFFICIENT-FUNDS` (402): Insufficient funds for operation
- `ERR-MARKETPLACE-NOT-ENABLED` (405): Marketplace is disabled
- `ERR-ITEM-NOT-FOR-SALE` (406): Item is not listed for sale
- `ERR-INVALID-PRICE` (407): Invalid price specified
- `ERR-ROYALTY-TOO-HIGH` (408): Royalty percentage exceeds maximum
- `ERR-INVALID-PRINCIPAL` (409): Invalid principal address
- `ERR-EMPTY-STRING` (410): Empty string not allowed

### Fashion Categories
- `CATEGORY-CLOTHING` (1): Clothing items
- `CATEGORY-ACCESSORIES` (2): Fashion accessories
- `CATEGORY-FOOTWEAR` (3): Shoes and footwear
- `CATEGORY-JEWELRY` (4): Jewelry items
- `CATEGORY-BAGS` (5): Bags and purses

### Rarity Levels
- `RARITY-COMMON` (1): Common items
- `RARITY-UNCOMMON` (2): Uncommon items
- `RARITY-RARE` (3): Rare items
- `RARITY-EPIC` (4): Epic items
- `RARITY-LEGENDARY` (5): Legendary items

## Data Structures

### Fashion Item Metadata
```clarity
{
  name: (string-utf8 64),
  description: (string-utf8 256),
  image-uri: (string-ascii 256),
  category: uint,
  rarity: uint,
  designer: principal,
  creation-timestamp: uint,
  attributes: (string-utf8 512),
  edition-number: uint,
  max-editions: uint,
  is-limited-edition: bool
}
```

### Designer Profile
```clarity
{
  name: (string-utf8 64),
  bio: (string-utf8 256),
  verified: bool,
  royalty-percentage: uint,
  total-items-created: uint
}
```

### Marketplace Listing
```clarity
{
  seller: principal,
  price: uint,
  listed-at: uint,
  is-auction: bool,
  auction-end: uint,
  highest-bidder: (optional principal),
  highest-bid: uint
}
```

## Public Functions

### Designer Management

#### `register-designer`
Registers a new designer profile with custom royalty settings.
```clarity
(register-designer (name (string-utf8 64)) (bio (string-utf8 256)) (royalty-percentage uint))
```

#### `verify-designer` (Contract Owner Only)
Verifies a designer profile, marking them as authenticated.
```clarity
(verify-designer (designer principal))
```

### NFT Operations

#### `mint-fashion-item`
Mints a new digital fashion item with comprehensive metadata.
```clarity
(mint-fashion-item 
  (recipient principal)
  (name (string-utf8 64))
  (description (string-utf8 256))
  (image-uri (string-ascii 256))
  (category uint)
  (rarity uint)
  (attributes (string-utf8 512))
  (max-editions uint)
  (is-limited-edition bool))
```

#### `transfer`
Transfers ownership of a fashion item between users.
```clarity
(transfer (token-id uint) (sender principal) (recipient principal))
```

#### `approve`
Approves another address to transfer a specific token.
```clarity
(approve (token-id uint) (spender principal))
```

#### `set-approval-for-all`
Sets or unsets approval for an operator to manage all tokens.
```clarity
(set-approval-for-all (operator principal) (approved bool))
```

### Marketplace Operations

#### `list-on-marketplace`
Lists a fashion item for sale on the marketplace.
```clarity
(list-on-marketplace 
  (token-id uint)
  (price uint)
  (is-auction bool)
  (auction-duration uint))
```

#### `purchase-from-marketplace`
Purchases a listed fashion item, handling payment and royalty distribution.
```clarity
(purchase-from-marketplace (token-id uint))
```

#### `remove-from-marketplace`
Removes a listing from the marketplace.
```clarity
(remove-from-marketplace (token-id uint))
```

### Administrative Functions

#### `set-marketplace-enabled` (Contract Owner Only)
Enables or disables marketplace functionality.
```clarity
(set-marketplace-enabled (enabled bool))
```

## Read-Only Functions

### Item Information
- `get-fashion-item`: Retrieve complete item metadata
- `get-token-uri`: Get the image URI for a token
- `get-owner`: Get the current owner of a token

### User Data
- `get-user-collection`: Get all tokens owned by a user
- `get-designer-profile`: Get designer profile information
- `get-revenue-data`: Get designer revenue statistics

### Marketplace Data
- `get-marketplace-listing`: Get listing details for a token
- `get-approved`: Get approved address for a token
- `is-approved-for-all`: Check operator approval status

### Analytics
- `get-trend-data`: Get trend information for categories by time period
- `get-contract-info`: Get general contract information and statistics

## Configuration

### Default Settings
- Base royalty percentage: 2.5% (250 basis points)
- Maximum royalty percentage: 10% (1000 basis points)
- Marketplace enabled by default
- Maximum user collection size: 1000 tokens

### Royalty System
The contract implements an automatic royalty system where designers receive a percentage of each sale. Royalties are:
- Set per designer (default 2.5%, maximum 10%)
- Automatically distributed during marketplace purchases
- Tracked for analytics and reporting
- Only paid if designer differs from seller

## Security Considerations

- All functions include comprehensive input validation
- Principal validation prevents zero-address operations
- Token existence checks prevent operations on non-existent tokens
- Owner verification ensures only authorized operations
- Marketplace can be disabled by contract owner if needed
- Royalty percentages are capped to prevent excessive fees