# EnergySource

A comprehensive supply chain tracking smart contract for renewable energy certificate (REC) management built on the Stacks blockchain using Clarity.

## Description

EnergySource is a decentralized renewable energy certificate tracking system that enables transparent, immutable recording of renewable energy generation, ownership transfers, and certificate retirement. The smart contract provides a complete lifecycle management solution for renewable energy certificates, ensuring accountability and preventing double-counting in the renewable energy market.

## Features

- **Certificate Creation**: Issue new renewable energy certificates with detailed metadata
- **Ownership Tracking**: Complete ownership history with transfer records
- **Certificate Transfer**: Secure transfer of certificates between parties
- **Certificate Retirement**: Permanent retirement of certificates to prevent reuse
- **Comprehensive Auditing**: Full transaction history and ownership chain
- **Access Control**: Owner-only administrative functions
- **Contract Management**: Pause/unpause functionality for emergency situations

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Testing Framework**: Vitest with Clarinet SDK
- **Contract Version**: 1.0.0

### Data Structures

The contract manages several key data structures:

- **Certificates**: Core certificate data including energy source, type, amount, and metadata
- **Ownership History**: Complete transfer chain with timestamps and optional pricing
- **Transfer Counts**: Number of transfers per certificate
- **Owner Certificates**: Mapping of owners to their certificates
- **Retired Certificates**: Records of permanently retired certificates

### Certificate States

- **Active (1)**: Newly created, transferable certificates
- **Transferred (2)**: Certificates that have been transferred to new owners
- **Retired (3)**: Permanently retired certificates, no longer transferable

## Installation

### Prerequisites

- Node.js (v16 or higher)
- Clarinet CLI
- Stacks CLI (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EnergySource
```

2. Navigate to the contract directory:
```bash
cd EnergySource_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests:
```bash
npm test
```

### Development Commands

```bash
# Run tests with coverage
npm run test:report

# Watch tests during development
npm run test:watch

# Check contract syntax
clarinet check
```

## Usage Examples

### Creating a Certificate

```clarity
;; Create a solar energy certificate
(contract-call? .EnergySource create-certificate
  "Solar Farm Alpha"        ;; energy-source
  "Solar"                   ;; energy-type
  u1000                     ;; mwh-amount (1000 MWh)
  u1640995200              ;; generation-date (Unix timestamp)
  "California, USA"         ;; location
  u2023                     ;; vintage-year
)
```

### Transferring a Certificate

```clarity
;; Transfer certificate ID 1 to a new owner
(contract-call? .EnergySource transfer-certificate
  u1                           ;; certificate-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; new-owner
  (some u50000)                ;; optional transfer-price in microSTX
)
```

### Retiring a Certificate

```clarity
;; Retire a certificate permanently
(contract-call? .EnergySource retire-certificate
  u1                           ;; certificate-id
  "Corporate sustainability commitment"  ;; retirement-reason
)
```

### Querying Certificate Information

```clarity
;; Get certificate details
(contract-call? .EnergySource get-certificate u1)

;; Check ownership
(contract-call? .EnergySource owns-certificate
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 u1)

;; Get transfer history
(contract-call? .EnergySource get-ownership-history u1 u0)
```

## Contract Functions Documentation

### Public Functions

#### `create-certificate`
Creates a new renewable energy certificate.

**Parameters:**
- `energy-source` (string-ascii 50): Name/identifier of the energy source
- `energy-type` (string-ascii 30): Type of renewable energy (Solar, Wind, etc.)
- `mwh-amount` (uint): Amount of energy in MWh
- `generation-date` (uint): Unix timestamp of energy generation
- `location` (string-ascii 100): Geographic location of generation
- `vintage-year` (uint): Year of energy generation

**Returns:** `(response uint uint)` - Certificate ID on success

#### `transfer-certificate`
Transfers ownership of a certificate to a new owner.

**Parameters:**
- `certificate-id` (uint): ID of the certificate to transfer
- `new-owner` (principal): Address of the new owner
- `transfer-price` (optional uint): Optional price in microSTX

**Returns:** `(response bool uint)` - Success confirmation

#### `retire-certificate`
Permanently removes a certificate from circulation.

**Parameters:**
- `certificate-id` (uint): ID of the certificate to retire
- `retirement-reason` (string-ascii 100): Reason for retirement

**Returns:** `(response bool uint)` - Success confirmation

#### `set-contract-paused`
Admin function to pause/unpause the contract (owner only).

**Parameters:**
- `paused` (bool): True to pause, false to unpause

**Returns:** `(response bool uint)` - Success confirmation

### Read-Only Functions

- `get-certificate` - Retrieve certificate details
- `get-ownership-history` - Get transfer history for a certificate
- `get-transfer-count` - Number of transfers for a certificate
- `owns-certificate` - Check if an address owns a certificate
- `get-retirement-details` - Get retirement information
- `get-next-certificate-id` - Next available certificate ID
- `is-contract-paused` - Check if contract is paused
- `get-contract-owner` - Get contract owner address

## Deployment Guide

### Local Development (Clarinet)

1. Start local development environment:
```bash
clarinet integrate
```

2. Deploy to local testnet:
```bash
clarinet deploy --network devnet
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --network testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Deploy to mainnet:
```bash
clarinet deploy --network mainnet
```

## Security Notes

### Access Controls
- **Contract Owner**: Only the deployer can pause/unpause the contract
- **Certificate Owners**: Only current owners can transfer or retire their certificates
- **Immutable Records**: All certificate data and history is permanently recorded

### Security Considerations

1. **Validation**: All inputs are validated before processing
2. **State Checks**: Certificate status is verified before operations
3. **Ownership Verification**: Strict ownership checks prevent unauthorized transfers
4. **Double-Spending Prevention**: Retired certificates cannot be transferred
5. **Emergency Controls**: Contract can be paused in emergency situations

### Error Codes

- `u100` - ERR-OWNER-ONLY: Only contract owner can perform this action
- `u101` - ERR-NOT-FOUND: Certificate not found
- `u102` - ERR-ALREADY-EXISTS: Certificate already exists
- `u103` - ERR-INVALID-STATUS: Invalid certificate status for operation
- `u104` - ERR-NOT-AUTHORIZED: Not authorized to perform action
- `u105` - ERR-ALREADY-RETIRED: Certificate already retired
- `u106` - ERR-INVALID-AMOUNT: Invalid MWh amount (must be > 0)
- `u107` - Cannot transfer to same owner
- `u999` - Contract is paused

### Best Practices

1. **Always verify certificate ownership** before attempting transfers
2. **Check certificate status** before operations
3. **Use meaningful retirement reasons** for audit trails
4. **Keep detailed records** of off-chain energy generation data
5. **Regularly backup** important certificate IDs and transaction data

## Testing

The project includes comprehensive unit tests using Vitest and the Clarinet SDK. Tests cover:

- Certificate creation and validation
- Ownership transfers and history tracking
- Certificate retirement functionality
- Access control and error handling
- Contract pause/unpause functionality

Run the test suite with:
```bash
npm test
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is licensed under the ISC License.