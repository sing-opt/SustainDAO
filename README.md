# SustainDAO

Environmental responsibility voting contract for green practice adoption and sustainability initiatives featuring community benchmarking and reward token distribution.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

SustainDAO is a decentralized autonomous organization (DAO) built on the Stacks blockchain using Clarity smart contracts. It enables communities to collaboratively vote on sustainability initiatives, track environmental benchmarks, and reward members for their contributions to green practices.

The contract implements a token-weighted voting system where members earn SUSTAIN tokens through participation, creating an incentive mechanism that encourages active engagement in environmental governance.

## Features

### Membership System
- Open membership with automatic token allocation
- Member profiles tracking reputation, proposals created, votes cast, and benchmarks achieved
- Reputation system that grows with participation

### Proposal Management
- Create sustainability initiative proposals with title, description, and category
- Token-weighted voting mechanism
- Configurable voting duration (approximately 2 weeks by default)
- Automatic proposal execution after voting period ends
- Tracking of passed initiatives

### Community Benchmarking
- Admin-created environmental benchmarks with targets
- Member contributions toward benchmark goals
- Progress tracking with percentage calculations
- Achievement rewards when benchmarks are met

### Token Economics
- Native SUSTAIN fungible token
- Token rewards for:
  - Joining the DAO: 100 tokens
  - Creating proposals: 50 tokens
  - Voting on proposals: 10 tokens
  - Achieving benchmarks: 100 tokens
- Token transfers between members
- Token-weighted voting power

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Smart Contract Language | Clarity |
| Contract Version | 1.0.0 |
| Token Standard | SIP-010 Fungible Token |
| Proposal Duration | 2016 blocks (~2 weeks) |
| Minimum Tokens for Proposal | 100 SUSTAIN |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-ALREADY-VOTED | Member has already voted on this proposal |
| u103 | ERR-PROPOSAL-EXPIRED | Voting period has ended |
| u104 | ERR-PROPOSAL-ACTIVE | Proposal voting is still active |
| u105 | ERR-INSUFFICIENT-TOKENS | Not enough tokens for action |
| u106 | ERR-INVALID-PROPOSAL | Invalid proposal parameters or state |
| u107 | ERR-MEMBER-NOT-FOUND | Address is not a DAO member |
| u108 | ERR-ALREADY-MEMBER | Address is already a member |
| u109 | ERR-BENCHMARK-NOT-FOUND | Benchmark ID does not exist |
| u110 | ERR-ZERO-AMOUNT | Amount must be greater than zero |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/references/stacks-cli) (optional, for deployment)
- Node.js 16+ (for testing tools)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/SustainDAO.git
cd SustainDAO
```

2. Install dependencies:
```bash
cd SustainDAO_contract
clarinet check
```

3. Run tests:
```bash
clarinet test
```

4. Launch the development console:
```bash
clarinet console
```

## Usage

### Joining the DAO

New members can join the DAO and receive initial tokens:

```clarity
(contract-call? .SustainDAO join-dao)
```

### Creating a Proposal

Members with at least 100 tokens can create sustainability proposals:

```clarity
(contract-call? .SustainDAO create-proposal
    "Solar Panel Initiative"
    "Install solar panels on community buildings to reduce carbon footprint by 30%"
    "renewable-energy"
)
```

### Voting on Proposals

Members vote on active proposals with their token weight:

```clarity
;; Vote in favor
(contract-call? .SustainDAO vote u1 true)

;; Vote against
(contract-call? .SustainDAO vote u1 false)
```

### Executing Proposals

After the voting period ends, anyone can execute the proposal:

```clarity
(contract-call? .SustainDAO execute-proposal u1)
```

### Working with Benchmarks

Contract owner creates benchmarks:

```clarity
(contract-call? .SustainDAO create-benchmark
    "Community Tree Planting"
    u1000
    "trees"
)
```

Members contribute to benchmarks:

```clarity
(contract-call? .SustainDAO contribute-to-benchmark u1 u50)
```

### Token Transfers

Transfer tokens between members:

```clarity
(contract-call? .SustainDAO transfer-tokens u100 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `join-dao` | None | Join the DAO as a new member, receive 100 initial tokens |
| `create-proposal` | `title`, `description`, `category` | Create a new sustainability proposal |
| `vote` | `proposal-id`, `vote-for` | Cast a token-weighted vote on a proposal |
| `execute-proposal` | `proposal-id` | Execute a proposal after voting ends |
| `create-benchmark` | `name`, `target-value`, `unit` | Create a community benchmark (owner only) |
| `contribute-to-benchmark` | `benchmark-id`, `contribution` | Contribute progress toward a benchmark |
| `transfer-tokens` | `amount`, `recipient` | Transfer tokens to another member |
| `mint-rewards` | `recipient`, `amount` | Mint reward tokens (owner only) |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-proposal` | `proposal-id` | Proposal details or none |
| `get-member` | `member-principal` | Member information or none |
| `get-vote` | `proposal-id`, `voter` | Vote details or none |
| `get-benchmark` | `benchmark-id` | Benchmark details or none |
| `get-benchmark-contribution` | `benchmark-id`, `contributor` | Contribution amount or none |
| `get-proposal-count` | None | Total number of proposals |
| `get-member-count` | None | Total number of members |
| `get-total-initiatives-passed` | None | Count of passed proposals |
| `get-benchmark-count` | None | Total number of benchmarks |
| `get-token-balance` | `account` | Token balance for address |
| `is-proposal-active` | `proposal-id` | Boolean indicating active status |
| `get-proposal-status` | `proposal-id` | Status string: "active", "pending-execution", "passed", "rejected", "not-found" |
| `is-member` | `account` | Boolean indicating membership |
| `get-benchmark-progress` | `benchmark-id` | Progress percentage (0-100) |

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks testnet wallet in `Clarinet.toml`:
```toml
[accounts.deployer]
mnemonic = "your testnet mnemonic phrase"
```

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Ensure thorough testing on testnet
2. Configure mainnet deployment settings:
```toml
[accounts.deployer]
mnemonic = "your mainnet mnemonic phrase"
```

3. Generate and apply mainnet deployment:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

1. The deployer address becomes the `CONTRACT-OWNER`
2. Create initial benchmarks for the community:
```clarity
(contract-call? .SustainDAO create-benchmark "Carbon Offset Goal" u10000 "kg-co2")
```

3. Invite initial members to join and begin governance

## Security Notes

### Access Control

- **Contract Owner**: Only the deploying address can create benchmarks and mint reward tokens directly
- **Members Only**: Proposal creation, voting, and benchmark contributions require DAO membership
- **Token Requirements**: Creating proposals requires a minimum of 100 SUSTAIN tokens

### Considerations

1. **Vote Finality**: Votes cannot be changed once cast. Members should carefully consider their position before voting.

2. **Proposal Execution**: Anyone can execute a proposal after its voting period ends. This is by design to ensure proposals are not blocked.

3. **Token Minting**: The contract owner has unlimited minting capability. In a production environment, consider implementing:
   - Minting caps or schedules
   - Multi-signature requirements
   - Time-locked minting

4. **Benchmark Contributions**: Contributions are self-reported. For real-world applications, consider integrating oracle verification for environmental data.

5. **Upgrade Path**: This contract is not upgradeable once deployed. Plan for potential future versions by implementing migration strategies.

### Best Practices

- Always verify contract addresses before interacting
- Test all interactions on testnet before mainnet
- Monitor proposal activity and voting patterns
- Establish community guidelines for proposal categories and benchmark targets

## Data Structures

### Member

```clarity
{
    joined-at: uint,           ;; Block height when member joined
    reputation: uint,          ;; Accumulated reputation points
    proposals-created: uint,   ;; Number of proposals created
    votes-cast: uint,          ;; Number of votes cast
    benchmarks-achieved: uint  ;; Number of benchmarks completed
}
```

### Proposal

```clarity
{
    creator: principal,              ;; Address that created the proposal
    title: (string-ascii 100),       ;; Proposal title
    description: (string-ascii 500), ;; Detailed description
    category: (string-ascii 50),     ;; Category classification
    votes-for: uint,                 ;; Token-weighted votes in favor
    votes-against: uint,             ;; Token-weighted votes against
    start-block: uint,               ;; Block when voting started
    end-block: uint,                 ;; Block when voting ends
    executed: bool,                  ;; Whether proposal has been executed
    passed: bool                     ;; Whether proposal passed
}
```

### Benchmark

```clarity
{
    name: (string-ascii 100),    ;; Benchmark name
    target-value: uint,          ;; Target value to achieve
    current-value: uint,         ;; Current progress value
    unit: (string-ascii 20),     ;; Unit of measurement
    achieved: bool,              ;; Whether target was reached
    created-at: uint             ;; Block when benchmark was created
}
```

## License

This project is open source. See the LICENSE file for details.

---

Built with Clarity on Stacks for a sustainable future.
