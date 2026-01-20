# LoopEcon

Resource regeneration protocol creating tradeable derivatives from materials recovery systems, renewable conversion infrastructure, and closed-loop industrial ecosystem maturity.

## Overview

LoopEcon is a Clarity smart contract deployed on the Stacks blockchain that tokenizes resource recovery operations into tradeable financial derivatives. The protocol enables materials recovery facilities to register their operations, report recovered resources, and mint derivative NFTs that can be redeemed for LOOP tokens upon maturity.

The system creates economic incentives for circular economy participation by rewarding facilities based on their ecosystem maturity level and recovery performance.

## Features

### Token System
- **LOOP Token**: Fungible token (SIP-010 compatible) representing regeneration credits earned through resource recovery
- **Resource Derivative NFT**: Non-fungible tokens representing tokenized recovery streams with yield rates and maturity dates

### Facility Management
- Registration system for materials recovery facilities
- Support for five resource types: Metals, Plastics, Organics, Electronics, and Textiles
- Capacity tracking and recovery rate monitoring
- Five-tier maturity progression: Nascent, Developing, Established, Optimized, and Regenerative

### Derivative Lifecycle
- Facilities report resource recovery to mint derivative NFTs
- Derivatives mature over 30-day cycles (4,320 blocks)
- Yield rates scale with facility maturity level
- Mature derivatives can be redeemed for LOOP tokens

### Staking Mechanism
- Stake LOOP tokens to earn additional rewards
- Time-based reward calculation (blocks elapsed)
- Minimum stake requirement: 1,000,000 micro-LOOP (1 LOOP)
- Claim accumulated rewards at any time

### Ecosystem Scoring
- Regional/sector-based maturity assessments
- Track facility counts and total capacity by region
- Historical assessment tracking

## Technical Specifications

| Parameter | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity 3 |
| Epoch | Latest |
| Derivative Maturity | 30 cycles (~30 days) |
| Blocks per Cycle | 144 (~1 day) |
| Base Yield | 100 |
| Maturity Multiplier | 20 |
| Minimum Stake | 1,000,000 (6 decimals) |

### Resource Types
| ID | Type |
|----|------|
| 1 | Metals |
| 2 | Plastics |
| 3 | Organics |
| 4 | Electronics |
| 5 | Textiles |

### Maturity Levels
| Level | Name |
|-------|------|
| 1 | Nascent |
| 2 | Developing |
| 3 | Established |
| 4 | Optimized |
| 5 | Regenerative |

### Error Codes
| Code | Description |
|------|-------------|
| u100 | Not authorized |
| u101 | Invalid amount |
| u102 | Insufficient balance |
| u103 | Derivative not found |
| u104 | Derivative expired or not mature |
| u105 | Facility not found |
| u106 | Facility not active |
| u107 | Invalid maturity level |
| u108 | Facility already registered |
| u109 | Transfer failed |
| u110 | Invalid resource type |

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/cli/) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/LoopEcon.git
cd LoopEcon/LoopEcon_contract
```

2. Install dependencies and verify setup:
```bash
clarinet check
```

3. Run the test suite:
```bash
clarinet test
```

4. Launch the local development console:
```bash
clarinet console
```

## Usage Examples

### Register a Recovery Facility

```clarity
;; Register a metals recovery facility with 10,000 unit capacity
(contract-call? .LoopEcon register-facility "MetalRecovery Inc" u1 u10000)
```

### Report Resource Recovery

```clarity
;; Report 500 units of recovered resources (mints derivative NFT)
(contract-call? .LoopEcon report-recovery u500)
```

### Redeem Mature Derivative

```clarity
;; Redeem derivative #1 for LOOP tokens (must be past maturity block)
(contract-call? .LoopEcon redeem-derivative u1)
```

### Stake LOOP Tokens

```clarity
;; Stake 5,000,000 micro-LOOP (5 LOOP tokens)
(contract-call? .LoopEcon stake-tokens u5000000)
```

### Claim Staking Rewards

```clarity
;; Claim accumulated staking rewards
(contract-call? .LoopEcon claim-rewards)
```

### Unstake Tokens

```clarity
;; Unstake 2,000,000 micro-LOOP
(contract-call? .LoopEcon unstake-tokens u2000000)
```

### Transfer Derivative

```clarity
;; Transfer derivative #1 to another address
(contract-call? .LoopEcon transfer-derivative u1 'ST1RECIPIENT...)
```

### Query Functions

```clarity
;; Get facility details
(contract-call? .LoopEcon get-facility 'ST1FACILITY...)

;; Get derivative information
(contract-call? .LoopEcon get-derivative u1)

;; Check if derivative is mature
(contract-call? .LoopEcon is-derivative-mature u1)

;; Get user stake information
(contract-call? .LoopEcon get-stake 'ST1USER...)

;; Get pending rewards
(contract-call? .LoopEcon get-pending-rewards 'ST1USER...)

;; Get protocol statistics
(contract-call? .LoopEcon get-protocol-stats)

;; Get LOOP token balance
(contract-call? .LoopEcon get-balance 'ST1USER...)

;; Get total LOOP supply
(contract-call? .LoopEcon get-total-supply)
```

## Contract Functions

### Public Functions

| Function | Description | Access |
|----------|-------------|--------|
| `register-facility` | Register a new materials recovery facility | Anyone |
| `report-recovery` | Report recovered resources and mint derivative NFT | Registered facilities |
| `redeem-derivative` | Redeem mature derivative for LOOP tokens | Derivative owner |
| `stake-tokens` | Stake LOOP tokens in the protocol | Token holders |
| `unstake-tokens` | Withdraw staked LOOP tokens | Stakers |
| `claim-rewards` | Claim accumulated staking rewards | Stakers |
| `transfer-derivative` | Transfer derivative NFT to another address | Derivative owner |
| `update-facility-maturity` | Update facility maturity level | Admin only |
| `update-ecosystem-score` | Update regional ecosystem scores | Admin only |
| `set-protocol-paused` | Pause/unpause protocol operations | Admin only |
| `transfer-ownership` | Transfer contract admin rights | Admin only |

### Read-Only Functions

| Function | Description |
|----------|-------------|
| `get-facility` | Get facility details by owner address |
| `get-derivative` | Get derivative details by ID |
| `get-derivative-owner` | Get current owner of derivative NFT |
| `get-stake` | Get user staking information |
| `get-ecosystem-score` | Get ecosystem score by region |
| `get-protocol-stats` | Get protocol-wide statistics |
| `get-balance` | Get LOOP token balance for account |
| `get-total-supply` | Get total LOOP token supply |
| `get-pending-rewards` | Calculate pending rewards for user |
| `is-derivative-mature` | Check if derivative has reached maturity |
| `get-contract-owner` | Get current contract administrator |

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet in the Clarinet settings

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Review contract for security considerations

3. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the generated deployment plan in `deployments/`

5. Apply deployment:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment

1. Verify contract deployment on explorer
2. Test all functions with small amounts
3. Configure initial ecosystem scores if needed
4. Consider multi-sig setup for admin functions

## Security Notes

### Access Control
- Administrative functions are restricted to the contract owner
- Protocol can be paused in emergency situations via `set-protocol-paused`
- Ownership can be transferred using `transfer-ownership`

### Validation
- All resource types are validated against allowed constants
- Maturity levels are bounded between 1-5
- Amount validations prevent zero-value operations
- Facility capacity limits are enforced on recovery reports

### Token Security
- Derivatives can only be redeemed by their current owner
- Derivatives can only be redeemed once (tracked via `is-redeemed` flag)
- Derivatives must reach maturity block before redemption
- Staking operations validate sufficient balances

### Recommendations
- Conduct independent security audit before mainnet deployment
- Implement time-locks for administrative functions in production
- Consider multi-signature wallet for contract ownership
- Monitor protocol statistics for anomalous behavior
- Keep private keys secure and use hardware wallets for admin operations

### Known Limitations
- Single owner model (consider multi-sig governance upgrade)
- No derivative burning mechanism (redeemed derivatives remain as NFTs)
- Fixed maturity period (30 cycles) for all derivatives
- Linear reward calculation may need adjustment based on tokenomics

## License

This project is licensed under the MIT License.

## Contributing

Contributions are welcome. Please submit issues and pull requests to the project repository.

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Submit a pull request with detailed description
