# AltProtein

A Stacks blockchain smart contract for tracking and managing alternative protein sources including insect farms, cricket flour producers, and novel protein adoption metrics.

## Overview

AltProtein is a decentralized platform built on the Stacks blockchain that enables transparent tracking of alternative protein production from insect farming and other novel protein sources. The contract facilitates producer registration, production batch recording, quality verification, and consumer adoption metrics, creating a comprehensive index for the alternative protein industry.

## Features

- **Producer Registration**: Register insect farms and alternative protein producers with detailed information
- **Production Tracking**: Record and manage production batches with quantity and quality metrics
- **Multi-Protein Support**: Track six different protein types (cricket, mealworm, black soldier fly, other insects, algae, fungi)
- **Quality Verification**: Contract owner verification system for production batch certification
- **Consumer Adoption Tracking**: Monitor consumer purchases and preferences
- **Industry Metrics**: Track adoption rates, pricing, and volume across the alternative protein market
- **Certification Levels**: Support for producer certification levels (0-5)
- **Producer Management**: Update producer information and toggle active status
- **Statistical Analytics**: Aggregate statistics by protein type including production volumes and quality scores

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0

### Supported Protein Types
1. Cricket (Type 1)
2. Mealworm (Type 2)
3. Black Soldier Fly (Type 3)
4. Other Insect (Type 4)
5. Algae (Type 5)
6. Fungi (Type 6)

### Data Structures

#### Producer Registry
- Producer ID (unique identifier)
- Owner address (principal)
- Name and location
- Protein type specialization
- Certification level (0-5)
- Total production volume (kg)
- Active status
- Registration block height

#### Production Batches
- Batch ID (unique identifier)
- Producer ID
- Protein type
- Quantity (kg)
- Production date (block height)
- Quality score (0-100)
- Optional certification hash
- Verification status

#### Consumer Adoption
- Consumer address
- First purchase block
- Total purchased quantity (kg)
- Favorite protein type
- Active status

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/docs/cli) - Command line interface for Stacks
- Node.js and npm (for development tools)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd AltProtein
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Other platforms - see https://github.com/hirosystems/clarinet
```

3. Verify the installation:
```bash
clarinet --version
```

4. Check the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register as a Producer

```clarity
;; Register a cricket flour producer with certification level 3
(contract-call? .AltProtein register-producer
  "Cricket Farm Co"
  "Austin, Texas"
  u1  ;; PROTEIN-TYPE-CRICKET
  u3  ;; Certification level
)
```

### Record a Production Batch

```clarity
;; Record 500kg of cricket flour with quality score 85
(contract-call? .AltProtein record-production-batch
  u500        ;; quantity in kg
  u85         ;; quality score (0-100)
  (some 0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)  ;; certification hash
)
```

### Record Consumer Purchase

```clarity
;; Record a consumer purchasing 5kg of cricket protein
(contract-call? .AltProtein record-consumer-purchase
  u5   ;; quantity in kg
  u1   ;; PROTEIN-TYPE-CRICKET
)
```

### Query Producer Information

```clarity
;; Get producer by ID
(contract-call? .AltProtein get-producer u1)

;; Get producer by owner address
(contract-call? .AltProtein get-producer-by-owner 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Query Production Statistics

```clarity
;; Get total production across all producers
(contract-call? .AltProtein get-total-production)

;; Get statistics for cricket protein (type 1)
(contract-call? .AltProtein get-protein-type-stats u1)

;; Get specific batch information
(contract-call? .AltProtein get-batch u1)
```

### Update Producer Information

```clarity
;; Update producer details
(contract-call? .AltProtein update-producer-info
  "Cricket Farm Co - Premium"
  "Austin, Texas USA"
  u4  ;; Updated certification level
)
```

## Contract Functions Documentation

### Public Functions

#### register-producer
Registers a new alternative protein producer.

**Parameters:**
- `name` (string-ascii 100): Producer name
- `location` (string-ascii 100): Producer location
- `protein-type` (uint): Type of protein produced (1-6)
- `certification-level` (uint): Certification level (0-5)

**Returns:** Producer ID

**Errors:**
- `ERR-ALREADY-EXISTS` (u102): Producer already registered
- `ERR-INVALID-PARAMS` (u103): Invalid protein type or certification level

#### record-production-batch
Records a new production batch for the calling producer.

**Parameters:**
- `quantity-kg` (uint): Production quantity in kilograms
- `quality-score` (uint): Quality score (0-100)
- `certification-hash` (optional buff 32): Optional certification hash

**Returns:** Batch ID

**Errors:**
- `ERR-UNAUTHORIZED` (u104): Caller is not a registered producer or producer is inactive
- `ERR-INVALID-PARAMS` (u103): Invalid quality score or quantity

#### verify-batch
Verifies a production batch (owner only).

**Parameters:**
- `batch-id` (uint): ID of batch to verify

**Returns:** true

**Errors:**
- `ERR-OWNER-ONLY` (u100): Caller is not contract owner
- `ERR-NOT-FOUND` (u101): Batch does not exist

#### record-consumer-purchase
Records a consumer purchase for adoption tracking.

**Parameters:**
- `quantity-kg` (uint): Quantity purchased in kilograms
- `protein-type` (uint): Type of protein purchased (1-6)

**Returns:** true

**Errors:**
- `ERR-INVALID-PARAMS` (u103): Invalid quantity or protein type

#### update-adoption-metrics
Updates industry-wide adoption metrics (owner only).

**Parameters:**
- `period` (uint): Metric period identifier
- `total-consumers` (uint): Total number of consumers
- `total-retailers` (uint): Total number of retailers
- `total-volume-kg` (uint): Total volume in kilograms
- `average-price` (uint): Average price per kilogram

**Returns:** true

**Errors:**
- `ERR-OWNER-ONLY` (u100): Caller is not contract owner

#### update-producer-info
Updates producer information for the calling producer.

**Parameters:**
- `name` (string-ascii 100): Updated name
- `location` (string-ascii 100): Updated location
- `certification-level` (uint): Updated certification level (0-5)

**Returns:** true

**Errors:**
- `ERR-UNAUTHORIZED` (u104): Caller is not a registered producer
- `ERR-INVALID-PARAMS` (u103): Invalid certification level

#### toggle-producer-status
Toggles producer active status (producer owner or contract owner only).

**Parameters:**
- `producer-id` (uint): Producer ID to toggle

**Returns:** true

**Errors:**
- `ERR-NOT-FOUND` (u101): Producer does not exist
- `ERR-UNAUTHORIZED` (u104): Caller is not producer owner or contract owner

#### set-contract-paused
Pauses or unpauses the contract (owner only).

**Parameters:**
- `paused` (bool): Pause state

**Returns:** true

**Errors:**
- `ERR-OWNER-ONLY` (u100): Caller is not contract owner

### Read-Only Functions

#### get-producer
Retrieves producer information by ID.

**Parameters:**
- `producer-id` (uint): Producer ID

**Returns:** Optional producer data

#### get-producer-by-owner
Retrieves producer information by owner address.

**Parameters:**
- `owner` (principal): Producer owner address

**Returns:** Optional producer data

#### get-batch
Retrieves production batch information.

**Parameters:**
- `batch-id` (uint): Batch ID

**Returns:** Optional batch data

#### get-consumer-adoption
Retrieves consumer adoption data.

**Parameters:**
- `consumer` (principal): Consumer address

**Returns:** Optional consumer adoption data

#### get-adoption-metrics
Retrieves adoption metrics for a specific period.

**Parameters:**
- `period` (uint): Metric period identifier

**Returns:** Optional adoption metrics

#### get-protein-type-stats
Retrieves statistics for a specific protein type.

**Parameters:**
- `protein-type` (uint): Protein type (1-6)

**Returns:** Optional protein type statistics

#### get-total-production
Retrieves total production across all producers.

**Returns:** Total production in kilograms

#### get-next-producer-id
Retrieves the next producer ID to be assigned.

**Returns:** Next producer ID

#### get-next-batch-id
Retrieves the next batch ID to be assigned.

**Returns:** Next batch ID

#### is-contract-paused
Checks if the contract is paused.

**Returns:** Pause status (bool)

#### get-contract-owner
Retrieves the contract owner address.

**Returns:** Contract owner principal

## Deployment Guide

### Testnet Deployment

1. Configure Clarinet for testnet:
```bash
clarinet integrate
```

2. Update `Clarinet.toml` with your testnet configuration.

3. Deploy the contract:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Prepare for mainnet deployment:
```bash
clarinet deployments generate --mainnet
```

2. Review the deployment plan carefully.

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify deployment:
```bash
# Use Stacks Explorer to verify contract deployment
# https://explorer.stacks.co/
```

### Post-Deployment Steps

1. Document the deployed contract address
2. Verify contract owner is correctly set
3. Test basic functions (register producer, record batch)
4. Set up monitoring for contract events
5. Establish verification procedures for production batches

## Security Notes

### Access Control

- **Contract Owner Privileges**: Only the contract owner can verify batches, update adoption metrics, and pause the contract
- **Producer Restrictions**: Only registered producers can record production batches
- **Producer Management**: Producers can only update their own information; contract owner can toggle any producer status

### Input Validation

- All protein types are validated to be within range (1-6)
- Certification levels are capped at 0-5
- Quality scores are limited to 0-100
- Quantities must be greater than zero
- Name and location fields are limited to 100 ASCII characters

### Best Practices

1. **Producer Registration**: Verify producer credentials off-chain before registration
2. **Batch Verification**: Implement a thorough verification process before calling verify-batch
3. **Certification Hashes**: Store certification documents off-chain and use content hashes for on-chain verification
4. **Quality Scores**: Establish standardized quality assessment criteria
5. **Regular Audits**: Periodically review production data and adoption metrics for anomalies
6. **Key Management**: Secure the contract owner private key using hardware wallets or multi-signature schemes
7. **Contract Pausing**: Use the pause function only in emergency situations

### Known Limitations

- No built-in dispute resolution mechanism
- Quality scores rely on self-reporting by producers until verified
- Statistics calculations use simple averaging (may not reflect weighted importance)
- No automated certification renewal tracking
- Producer registration is permanent (cannot be fully deleted)

### Audit Recommendations

Before production use, consider:
- Third-party security audit of the smart contract
- Load testing for high-volume scenarios
- Review of economic incentives and potential attack vectors
- Establishment of governance procedures for contract owner actions

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with detailed description

## License

This project is licensed under the MIT License.

## Contact

For questions or support regarding the AltProtein smart contract, please open an issue in the repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language.
