A blockchain-based platform that connects athletes with investors through tokenized funding. Athletes receive upfront capital for training, equipment, and competition expenses, while token holders earn proportional returns from the athlete's future prize winnings and earnings.

## Overview

The Sports Development Fund creates a decentralized marketplace where promising athletes can raise funds by issuing tokens representing shares in their future earnings. Token holders become stakeholders in the athlete's career, receiving distributions when the athlete wins competitions or generates income.

## Core Features

### Athlete Campaign Management
- Athletes create funding campaigns with target amounts and token allocations
- Set funding periods with minimum and maximum contribution limits
- Define distribution percentages for future earnings
- Track campaign status and funding progress

### Token Holder Investment
- Purchase athlete tokens during active campaigns
- Proportional ownership based on token holdings
- View portfolio of supported athletes
- Track expected and received returns

### Winnings Distribution
- Athletes report competition winnings and earnings
- Automatic calculation of token holder distributions
- Transparent distribution history
- Claim mechanism for accumulated earnings

### Campaign Lifecycle
- Funding phase with contribution tracking
- Success/failure determination based on targets
- Refund mechanism for unsuccessful campaigns
- Active earning phase for funded athletes

## Technical Architecture

### Data Structures
- **Campaign Records**: Athlete details, funding targets, token allocation, status
- **Token Holdings**: Investor balances per campaign
- **Contribution Tracking**: Individual investment amounts and timestamps
- **Distribution Records**: Winnings reported and amounts distributed
- **Claim Tracking**: Token holder withdrawals and pending balances

### Smart Contract Functions
- Campaign creation and management
- Token purchase and contribution processing
- Winnings reporting and distribution calculation
- Earnings claim and withdrawal
- Campaign status queries and analytics

## Use Cases

### For Athletes
- Raise capital without traditional loans or sponsorships
- Maintain independence while accessing funding
- Build community of invested supporters
- Focus on training and competition

### For Investors
- Support emerging athletic talent
- Diversify investment portfolio
- Participate in athlete success stories
- Transparent and automated returns

## Security Features

- Campaign validation and status checks
- Ownership verification for sensitive operations
- Distribution calculation safeguards
- Balance integrity maintenance
- Time-based campaign controls

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for testing

### Installation
```bash
clarinet check
clarinet test
```

### Usage
1. Athletes create campaigns with funding goals
2. Investors browse and purchase athlete tokens
3. Athletes report winnings after competitions
4. Token holders claim their proportional earnings
5. Track performance and manage investments

## Development

Built with Clarity smart contracts on the Stacks blockchain, ensuring transparency, security, and decentralization for sports funding.
