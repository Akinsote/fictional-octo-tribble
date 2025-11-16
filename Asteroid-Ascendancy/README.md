# StellarForge Protocol

## Overview

StellarForge is a space-themed DeFi protocol built on the Stacks blockchain using Clarity smart contracts. The protocol combines gaming elements with decentralized finance, featuring a cosmic mining and exploration system with governance capabilities.

## Core Features

### 1. Stellar Credits (Fungible Token)
- Native fungible token for the protocol
- Used for mining operations and governance participation
- Can be minted, transferred, and burned
- 8 decimal precision

### 2. Expedition Badges (NFT)
- Non-fungible tokens awarded for mining deployments
- Represent participation milestones
- Transferable between pilots
- Tracked per user with full history

### 3. Mining Operations
- Deploy stellar credits to earn passive stardust rewards
- Minimum deployment: 1,000,000 micro-credits (1 credit with 6 decimals)
- Stardust accumulation rate: 1% (100 basis points)
- Rewards calculated based on time elapsed and amount deployed

### 4. Governance System
- Mission-based voting mechanism
- Vote weight determined by mining deployment amount
- Minimum mission duration: 1,440 blocks (approximately 1 day)
- Quorum configurable by authorized commanders

### 5. Multi-Commander Authorization
- Fleet Commander has ultimate authority
- Additional commanders can be authorized for specific operations
- Hierarchical permission system

## Contract Constants

```clarity
FLEET-COMMANDER: tx-sender (deployer)
STELLAR-DECIMALS: u8
MIN-MISSION-TIME: u1440 blocks
STARDUST-RATE: u100 (1%)
MIN-MINING-DEPLOY: u1000000 micro-credits
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-ACCESS-DENIED | Unauthorized access attempt |
| u101 | ERR-RESOURCE-EXISTS | Resource already exists |
| u102 | ERR-RESOURCE-MISSING | Resource not found |
| u103 | ERR-INVALID-QUANTITY | Invalid amount specified |
| u104 | ERR-DEPLETED-RESERVES | Insufficient reserves |
| u105 | ERR-INVALID-COORDINATES | Invalid principal address |
| u106 | ERR-SYSTEM-OFFLINE | System is offline |
| u107 | ERR-INVALID-MISSION | Invalid mission |
| u108 | ERR-MISSION-EXPIRED | Mission deadline passed |
| u109 | ERR-MISSION-LOGGED | Already voted on mission |
| u110 | ERR-MIN-MISSION-TIME | Mission duration too short |
| u111 | ERR-NOT-AUTHORIZED | Commander not authorized |

## Public Functions

### Admin Functions

#### `set-system-offline`
```clarity
(set-system-offline (offline bool))
```
Enables or disables the system. Only callable by Fleet Commander.

#### `authorize-commander`
```clarity
(authorize-commander (commander principal))
```
Grants commander privileges to a principal. Only callable by Fleet Commander.

#### `revoke-commander`
```clarity
(revoke-commander (commander principal))
```
Revokes commander privileges. Only callable by Fleet Commander.

#### `update-council-quorum`
```clarity
(update-council-quorum (new-quorum uint))
```
Updates governance quorum threshold (1000-10000 basis points). Callable by Fleet Commander or authorized commanders.

### Token Functions

#### `forge-stellar-credits`
```clarity
(forge-stellar-credits (recipient principal) (amount uint))
```
Mints new stellar credits. Only callable by Fleet Commander or authorized commanders.

#### `transfer-stellar-credits`
```clarity
(transfer-stellar-credits (amount uint) (recipient principal))
```
Transfers stellar credits between users. System must be online.

#### `consume-stellar-credits`
```clarity
(consume-stellar-credits (amount uint))
```
Burns stellar credits from sender's balance.

### Mining Functions

#### `deploy-mining-operation`
```clarity
(deploy-mining-operation (amount uint))
```
Deploys stellar credits for mining. Returns expedition badge ID.
- Transfers credits to contract
- Creates or updates mining deployment
- Mints expedition badge NFT
- Minimum: 1,000,000 micro-credits

#### `recall-mining-operation`
```clarity
(recall-mining-operation (amount uint))
```
Withdraws deployed mining credits back to pilot.
- Can partially or fully recall deployment
- Returns credits to sender

#### `collect-stardust`
```clarity
(collect-stardust)
```
Claims accumulated stardust rewards.
- Calculates rewards based on time and amount deployed
- Mints new stellar credits as rewards
- Updates last claim timestamp

### Governance Functions

#### `launch-mission`
```clarity
(launch-mission 
  (title (string-ascii 50))
  (description (string-ascii 500))
  (mission-duration uint)
  (target-contract principal)
  (target-function (string-ascii 50)))
```
Creates a new governance mission.
- Requires minimum mining deployment
- Mission duration must exceed MIN-MISSION-TIME
- Returns mission ID

#### `log-mission-vote`
```clarity
(log-mission-vote (mission-id uint) (affirmative bool))
```
Casts vote on an active mission.
- Vote weight based on deployed mining amount
- One vote per mission per pilot
- Must vote before deadline

### NFT Functions

#### `transfer-expedition-badge`
```clarity
(transfer-expedition-badge (badge-id uint) (recipient principal))
```
Transfers expedition badge to another pilot.

## Read-Only Functions

### `get-system-status`
Returns current system information including online status, total mining deployed, and council quorum.

### `get-pilot-deployment`
```clarity
(get-pilot-deployment (pilot principal))
```
Returns mining deployment information for a pilot.

### `get-credit-balance`
```clarity
(get-credit-balance (pilot principal))
```
Returns stellar credit balance for a pilot.

### `get-total-credits`
Returns total supply of stellar credits.

### `get-mission`
```clarity
(get-mission (mission-id uint))
```
Returns mission details including votes and status.

### `get-mission-log`
```clarity
(get-mission-log (mission-id uint) (pilot principal))
```
Returns voting record for a specific pilot on a mission.

### `calculate-pilot-stardust`
```clarity
(calculate-pilot-stardust (pilot principal))
```
Calculates pending stardust rewards for a pilot.

### `get-pilot-badges`
```clarity
(get-pilot-badges (pilot principal))
```
Returns list of expedition badge IDs owned by pilot.

### `get-expedition-info`
```clarity
(get-expedition-info (badge-id uint))
```
Returns expedition data for a specific badge.

## Data Structures

### Mining Deployment
```clarity
{
  amount: uint,
  deployed-at: uint,
  last-stardust-claim: uint
}
```

### Mission
```clarity
{
  commander: principal,
  title: (string-ascii 50),
  description: (string-ascii 500),
  affirmative: uint,
  negative: uint,
  launch-block: uint,
  deadline-block: uint,
  completed: bool,
  target-contract: principal,
  target-function: (string-ascii 50)
}
```

### Mission Vote Log
```clarity
{
  vote: bool,
  power: uint
}
```

### Expedition Data
```clarity
{
  pilot: principal,
  mining-deployed: uint,
  expedition-start: uint
}
```

## Stardust Calculation

Stardust rewards are calculated using the formula:

```
stardust = (mining_amount * time_elapsed * STARDUST_RATE) / 10000
```

Where:
- `mining_amount`: Amount of credits deployed
- `time_elapsed`: Blocks since last claim
- `STARDUST_RATE`: 100 (representing 1%)

## Deployment

1. Deploy the contract to Stacks blockchain
2. The deployer becomes the FLEET-COMMANDER
3. Initial supply of 1,000,000,000 micro-credits (1,000 credits) minted to FLEET-COMMANDER
4. FLEET-COMMANDER automatically added to authorized commanders

## Security Considerations

- All external inputs are validated
- Principal addresses checked using `is-standard`
- Minimum deployment amounts enforced
- Time-based restrictions on governance actions
- Authorization checks on privileged functions
- Prevention of double-voting in governance
- System offline switch for emergency situations

## Usage Example

### Deploy Mining Operation
```clarity
;; Deploy 10 stellar credits for mining
(contract-call? .stellar-forge deploy-mining-operation u10000000)
```

### Collect Rewards
```clarity
;; Claim accumulated stardust
(contract-call? .stellar-forge collect-stardust)
```

### Create Governance Proposal
```clarity
;; Launch a mission with 7-day duration
(contract-call? .stellar-forge launch-mission
  "Update Protocol Parameters"
  "Proposal to increase minimum mining deployment"
  u10080
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
  "execute-proposal")
```

### Vote on Mission
```clarity
;; Vote yes on mission #1
(contract-call? .stellar-forge log-mission-vote u1 true)
```