# PoliSynth

Synthetic regulatory exposure protocol tokenizing government policy impact through oracle feeds on legislative changes and compliance environment shifts.

## Overview

PoliSynth is a decentralized finance (DeFi) protocol built on the Stacks blockchain that enables users to gain synthetic exposure to regulatory and legislative policy changes. The protocol creates a novel asset class that tracks the impact of government policies across various sectors, allowing users to hedge against or speculate on regulatory environment shifts.

The protocol leverages authorized oracle feeds to monitor legislative changes and compliance environments, translating real-world policy impacts into quantifiable on-chain metrics that drive synthetic token valuations.

## Features

### Core Protocol Features

- **Synthetic Regulatory Exposure**: Create positions that track the impact of specific government policies and regulatory changes
- **Oracle-Driven Policy Tracking**: Authorized oracles provide real-time updates on policy impact scores and compliance indices
- **Collateralized Position Management**: Open, manage, and close positions backed by STX collateral
- **SIP-010 Compatible Token**: Native PSYNTH token follows the Stacks fungible token standard
- **Long/Short Positioning**: Take directional bets on policy impact changes
- **Automated Liquidation System**: Undercollateralized positions can be liquidated by any user with incentive bonuses

### Risk Management

- **Minimum Collateralization Ratio**: 150% required to open positions
- **Liquidation Threshold**: Positions below 120% collateral ratio become liquidatable
- **Protocol Fee System**: 0.5% (50 basis points) fee on collateral deposits
- **Global Compliance Index**: Protocol-wide metric tracking overall regulatory environment

### Administrative Controls

- **Oracle Authorization System**: Multi-oracle support with owner-controlled authorization
- **Protocol Pause Mechanism**: Emergency pause capability for owner
- **Policy Lifecycle Management**: Ability to register, update, and deactivate policies

## Technical Specifications

| Parameter | Value |
|-----------|-------|
| Blockchain | Stacks |
| Smart Contract Language | Clarity 3 |
| Token Standard | SIP-010 |
| Token Symbol | PSYNTH |
| Token Decimals | 6 |
| Minimum Collateral Ratio | 150% |
| Liquidation Threshold | 120% |
| Protocol Fee | 0.5% (50 bps) |
| Maximum Policy Impact | 10,000 (basis points) |
| Cooldown Period | 144 blocks (~24 hours) |

### Error Codes

| Code | Name | Description |
|------|------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-INVALID-AMOUNT | Invalid amount provided |
| u102 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| u103 | ERR-ORACLE-NOT-AUTHORIZED | Oracle not authorized to update data |
| u104 | ERR-POLICY-NOT-FOUND | Referenced policy does not exist |
| u105 | ERR-POSITION-NOT-FOUND | Referenced position does not exist |
| u106 | ERR-INVALID-POLICY-ID | Invalid policy identifier |
| u107 | ERR-POLICY-INACTIVE | Policy has been deactivated |
| u108 | ERR-INSUFFICIENT-COLLATERAL | Position does not meet collateral requirements |
| u109 | ERR-POSITION-ALREADY-EXISTS | User already has position for this policy |
| u110 | ERR-INVALID-ORACLE-DATA | Oracle provided invalid data |
| u111 | ERR-COOLDOWN-ACTIVE | Position update cooldown is active |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v2.0.0 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/stacks-cli) (optional, for deployment)
- Node.js 18+ (for testing and development tools)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/PoliSynth.git
cd PoliSynth
```

2. Navigate to the contract directory:
```bash
cd PoliSynth_contract
```

3. Install dependencies and verify setup:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialize the Protocol

The contract owner must initialize the protocol before use:

```clarity
(contract-call? .PoliSynth initialize)
```

### Register a New Policy (Oracle Only)

Authorized oracles can register policies to track:

```clarity
(contract-call? .PoliSynth register-policy
    "Carbon Tax Regulation"   ;; name
    "Energy"                  ;; sector
    u5000                     ;; initial impact (50%)
    u200                      ;; volatility factor
    u1000                     ;; compliance weight
)
```

### Open a Position

Users can open synthetic positions against tracked policies:

```clarity
;; Open a LONG position on policy #1 with 1000 STX collateral
(contract-call? .PoliSynth open-position
    u1                        ;; policy-id
    u1000000000               ;; collateral amount (1000 STX in microSTX)
    "LONG"                    ;; position type
)
```

### Add Collateral to Position

Increase collateral to improve position health:

```clarity
(contract-call? .PoliSynth add-collateral
    u1                        ;; policy-id
    u500000000                ;; additional collateral (500 STX)
)
```

### Close a Position

Close position and retrieve collateral:

```clarity
(contract-call? .PoliSynth close-position u1)
```

### Check Position Health

Query the collateral ratio of a position:

```clarity
(contract-call? .PoliSynth get-position-health
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; user principal
    u1                                             ;; policy-id
)
```

### Transfer PSYNTH Tokens

Transfer synthetic tokens between accounts:

```clarity
(contract-call? .PoliSynth transfer
    u100000000                ;; amount
    tx-sender                 ;; sender
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
    none                      ;; memo (optional)
)
```

## Contract Functions Documentation

### Administrative Functions

| Function | Access | Description |
|----------|--------|-------------|
| `initialize` | Owner | Initialize protocol and set owner as first oracle |
| `add-oracle` | Owner | Authorize a new oracle address |
| `remove-oracle` | Owner | Revoke oracle authorization |
| `set-protocol-paused` | Owner | Pause or unpause all protocol operations |
| `deactivate-policy` | Owner | Deactivate a policy (prevents new positions) |

### Oracle Functions

| Function | Access | Description |
|----------|--------|-------------|
| `register-policy` | Oracle | Register a new policy to track |
| `update-policy-impact` | Oracle | Update the impact score of a policy |
| `update-compliance-index` | Oracle | Update the global compliance index |

### User Functions

| Function | Access | Description |
|----------|--------|-------------|
| `open-position` | Public | Open a new synthetic position |
| `add-collateral` | Public | Add collateral to existing position |
| `close-position` | Public | Close position and withdraw collateral |
| `liquidate-position` | Public | Liquidate an undercollateralized position |
| `transfer` | Public | Transfer PSYNTH tokens (SIP-010) |

### Read-Only Functions

| Function | Returns | Description |
|----------|---------|-------------|
| `get-name` | string | Token name ("PoliSynth Regulatory Token") |
| `get-symbol` | string | Token symbol ("PSYNTH") |
| `get-decimals` | uint | Token decimals (6) |
| `get-balance` | uint | Token balance for an account |
| `get-total-supply` | uint | Total PSYNTH supply |
| `get-token-uri` | string | Token metadata URI |
| `get-policy` | tuple | Policy details by ID |
| `get-user-position` | tuple | User position for a policy |
| `get-user-collateral` | uint | Total collateral locked by user |
| `get-protocol-stats` | tuple | Protocol-wide statistics |
| `is-oracle-authorized` | bool | Check if address is authorized oracle |
| `get-position-health` | uint | Collateral ratio for a position |
| `calculate-position-pnl` | uint | Calculate profit/loss for position |
| `get-policy-impact-history` | tuple | Historical impact at checkpoint |
| `get-compliance-index` | uint | Current global compliance index |
| `is-position-liquidatable` | bool | Check if position can be liquidated |

## Deployment Guide

### Testnet Deployment

1. Configure your Clarinet.toml for testnet:
```toml
[network]
name = "testnet"
deployment_fee_rate = 10
```

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Initialize the contract:
```bash
stx call_contract_func <contract-address> PoliSynth initialize --testnet
```

### Mainnet Deployment

1. Ensure thorough testing has been completed on testnet
2. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully
4. Apply deployment:
```bash
clarinet deployments apply --mainnet
```

5. Verify deployment on explorer:
   - Visit [Stacks Explorer](https://explorer.stacks.co)
   - Search for your contract address

### Post-Deployment Setup

1. **Initialize Protocol**: Call `initialize` function
2. **Add Oracles**: Authorize trusted oracle addresses using `add-oracle`
3. **Register Policies**: Have oracles register initial policies to track
4. **Set Compliance Index**: Initialize the global compliance index

## Security Notes

### Audit Status

This contract has not been audited. Use at your own risk.

### Known Considerations

1. **Oracle Trust**: The protocol relies heavily on authorized oracles for accurate policy data. Oracle compromise could lead to manipulation of position values.

2. **Collateralization**: While the protocol enforces minimum collateralization ratios, rapid market movements could result in positions becoming undercollateralized before liquidation can occur.

3. **Owner Privileges**: The contract owner has significant control including:
   - Pausing the entire protocol
   - Adding/removing oracle authorization
   - Deactivating policies

4. **Liquidation Risk**: Positions that fall below the 120% liquidation threshold can be liquidated by any user. Monitor position health regularly.

5. **Smart Contract Risk**: As with all smart contracts, there is inherent risk of bugs or vulnerabilities. The contract has not undergone formal verification.

### Best Practices for Users

- Maintain collateral ratios well above the minimum 150% threshold
- Monitor policy impact score changes regularly
- Understand the specific policies you are gaining exposure to
- Never deposit more than you can afford to lose
- Consider the ~24 hour cooldown period when planning position updates

### Best Practices for Operators

- Use multi-signature wallets for owner operations
- Implement off-chain monitoring for oracle health
- Establish clear oracle data validation procedures
- Maintain incident response procedures for protocol pause scenarios

## Project Structure

```
PoliSynth/
├── README.md
└── PoliSynth_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── PoliSynth.clar
    └── tests/
        └── (test files)
```

## Data Structures

### Policy

```clarity
{
    name: (string-ascii 64),
    sector: (string-ascii 32),
    impact-score: uint,           ;; 0-10000 basis points
    volatility: uint,
    last-updated: uint,           ;; Block height
    active: bool,
    compliance-weight: uint
}
```

### User Position

```clarity
{
    collateral-amount: uint,      ;; STX locked
    synthetic-amount: uint,       ;; PSYNTH minted
    entry-impact-score: uint,     ;; Impact at entry
    position-type: (string-ascii 5), ;; "LONG" or "SHORT"
    created-at: uint,
    last-updated: uint
}
```

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contributing

Contributions are welcome. Please open an issue to discuss proposed changes before submitting a pull request.

## Support

For questions and support, please open an issue in the repository.
