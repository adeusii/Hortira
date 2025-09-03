# Hortira Smart Contract

A decentralized collective funding system for community gardening projects built on the Stacks blockchain using Clarity smart contracts.

## Overview

Hortira enables communities to collectively pool resources (STX tokens) and democratically fund local gardening projects. Members can propose projects, vote on funding proposals, and ensure transparent distribution of community resources.

## Features

- **Collective Funding**: Pool STX tokens into a shared treasury
- **Democratic Governance**: Members vote to approve or reject funding proposals  
- **Project Management**: Track project lifecycle from proposal to completion
- **Membership System**: Controlled access with head gardener administration
- **Time-bounded Voting**: Projects have review deadlines to ensure timely decisions
- **Emergency Controls**: Head gardener can rescue funds if needed

## Contract Architecture

### Key Roles

- **Head Gardener**: Contract deployer with administrative privileges
  - Add/remove members
  - Emergency fund rescue
  - Update approval thresholds
  
- **Garden Members**: Verified participants who can:
  - Donate to the treasury
  - Propose funding projects
  - Vote on project proposals
  - Harvest approved project funds

### Core Data Structures

- **Garden Treasury**: Total pooled STX funds available for projects
- **Member Registry**: Approved participants in the funding system
- **Project Proposals**: Funding requests with voting mechanism
- **Donation Tracking**: Individual member contribution history

## Getting Started

### Prerequisites

- Stacks wallet (Leather, Xverse, etc.)
- STX tokens for donations and gas fees
- Access to a Stacks blockchain node or web interface

### Initial Setup

1. **Deploy Contract**: The head gardener deploys and initializes the contract
```clarity
(contract-call? .garden-fund plant-garden)
```

2. **Add Members**: Head gardener welcomes new participants
```clarity
(contract-call? .garden-fund welcome-gardener 'SP1234567890ABCDEF)
```

3. **Fund Treasury**: Members donate STX to build the funding pool
```clarity
(contract-call? .garden-fund donate-seeds u1000000) ;; 1 STX in micro-STX
```

## Core Functions

### For All Members

#### Donate to Treasury
```clarity
(donate-seeds (seed-amount uint))
```
- Contributes STX tokens to the collective fund
- Tracks individual donation history
- Must be greater than 0

#### Propose Project
```clarity
(propose-project (beneficiary principal) (funding-amount uint) (project-details (string-ascii 256)))
```
- Submit funding proposal for community review
- Specify recipient, amount, and project description
- Creates 144-block voting period (~24 hours)
- Amount cannot exceed current treasury

#### Vote on Projects
```clarity
(review-project (project-id uint) (support bool))
```
- Cast support (true) or opposition (false) vote
- Each member can vote once per project
- Must vote within the review deadline
- Voting closes after harvest-deadline blocks

#### Claim Approved Funds
```clarity
(harvest-project (project-id uint))
```
- Distribute funds for approved projects
- Requires minimum approval threshold (default: 3 votes)
- Support votes must exceed opposition votes
- Transfers STX directly to project beneficiary

### For Head Gardener Only

#### Manage Membership
```clarity
(welcome-gardener (new-member principal))
(remove-gardener (member principal))
```
- Add trusted community members
- Remove inactive or problematic members
- Cannot remove the head gardener

#### Emergency Controls
```clarity
(emergency-rescue (rescue-amount uint) (rescue-recipient principal))
```
- Withdraw funds in emergency situations
- Bypasses normal approval process
- Use responsibly for contract security

#### Configure Settings
```clarity
(update-approval-threshold (new-threshold uint))
```
- Adjust minimum votes required for project approval
- Adapt to changing community size

## Read-Only Functions

### Treasury Information
```clarity
(get-garden-treasury) ;; Returns total available funds
(get-member-donations 'SP123...) ;; Individual contribution history
```

### Project Data
```clarity
(get-project-info u1) ;; Full project details
(get-project-sequence) ;; Current project counter
(get-review-status u1 'SP123...) ;; Check if member voted
```

### Membership Verification
```clarity
(is-verified-gardener 'SP123...) ;; Check member status
(get-approval-threshold) ;; Current vote requirement
```

## Project Lifecycle

1. **Proposal Phase**
   - Member submits project with funding request
   - System assigns unique project ID
   - 144-block review period begins

2. **Voting Phase**  
   - Members cast support/opposition votes
   - Each member votes once per project
   - Votes are recorded immutably

3. **Decision Phase**
   - Review period expires
   - Project approved if:
     - Support votes ≥ required threshold
     - Support votes > opposition votes

4. **Funding Phase**
   - Approved projects can claim funds
   - STX transferred directly to beneficiary
   - Project marked as completed

## Error Codes

| Code | Error | Description |
|------|-------|-------------|
| 200 | ERR-GARDENER-ONLY | Function restricted to head gardener |
| 201 | ERR-NOT-MEMBER | User not registered as garden member |
| 202 | ERR-INSUFFICIENT-SEEDS | Not enough funds in treasury |
| 203 | ERR-INVALID-DONATION | Donation amount must be > 0 |
| 204 | ERR-PROJECT-NOT-FOUND | Project ID does not exist |
| 205 | ERR-PROJECT-COMPLETED | Project already funded |
| 206 | ERR-REVIEW-PERIOD-CLOSED | Voting deadline passed |
| 207 | ERR-ALREADY-REVIEWED | Member already voted |
| 208 | ERR-PROJECT-NOT-APPROVED | Insufficient approval votes |

## Security Considerations

### Trust Model
- **Head Gardener**: Has significant control including emergency fund access
- **Member Consensus**: Democratic approval prevents single-member fund control
- **Time Limits**: Voting deadlines prevent indefinite proposal delays

### Best Practices
- Verify member authenticity before adding to registry
- Set appropriate approval thresholds for community size
- Use emergency rescue only for genuine security needs
- Monitor treasury levels before proposing large projects

### Known Limitations
- No proposal amendment mechanism (must create new proposal)
- Fixed voting period (144 blocks) for all projects
- Binary voting system (no abstention option)
- No fund recovery for failed/incomplete projects

## Example Usage

### Complete Project Flow

```clarity
;; 1. Head gardener adds member
(contract-call? .garden-fund welcome-gardener 'SP1A2B3C4D5E6F)

;; 2. Member donates 5 STX
(contract-call? .garden-fund donate-seeds u5000000)

;; 3. Member proposes community tool purchase
(contract-call? .garden-fund propose-project 
  'SP7G8H9I0J1K2L 
  u2000000 
  "Purchase shovels and watering cans for neighborhood garden")

;; 4. Members vote on proposal #1
(contract-call? .garden-fund review-project u1 true)  ;; Support
(contract-call? .garden-fund review-project u1 false) ;; Oppose (different member)

;; 5. After voting period, claim approved funds
(contract-call? .garden-fund harvest-project u1)
```

## Contributing

This smart contract is designed for community governance. Consider these improvements:

- **Enhanced Voting**: Weighted votes, quorum requirements, abstention
- **Project Categories**: Different approval rules for project types  
- **Fund Recovery**: Mechanisms for incomplete/failed project refunds
- **Proposal Amendments**: Allow modifications during review period
- **Member Rewards**: Incentives for active participation