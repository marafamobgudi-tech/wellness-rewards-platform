A blockchain-based health and wellness incentive system that rewards users with redeemable tokens for maintaining healthy lifestyle habits and achieving wellness milestones.

## Overview

The Wellness Rewards Platform is a decentralized application built on the Stacks blockchain using Clarity smart contracts. It enables individuals to earn wellness tokens by logging verified health activities, tracking progress toward personal goals, and exchanging earned rewards for products or services from participating vendors.

## Core Features

### Activity Tracking & Rewards
- Users can log daily wellness activities (exercise, meditation, nutrition, sleep, hydration)
- Each activity type has a configurable reward value in wellness tokens
- Activity submissions require validation before rewards are issued
- Daily activity limits prevent gaming the system

### Wellness Token Economy
- Fixed token supply managed by platform administrators
- Tokens earned through verified activities
- Tokens can be redeemed for goods/services from registered merchants
- Transfer functionality between users
- Balance tracking and transaction history

### Milestone & Achievement System
- Users can set personal wellness goals with target values
- Milestone completion rewards bonus tokens
- Achievement badges for consistent participation
- Streak tracking for consecutive activity days

### Merchant & Redemption Network
- Merchants register to accept wellness tokens
- Product/service catalog with token pricing
- Redemption processing and fulfillment tracking
- Merchant settlement system

### Platform Administration
- Contract owner controls core parameters
- Activity reward rates configuration
- Merchant approval and management
- Emergency pause functionality
- Platform fee collection for sustainability

## Technical Architecture

### Smart Contract: wellness-token.clar

The core contract implements:
- SIP-010 fungible token standard compliance
- Role-based access control (admin, validator, merchant)
- Data structures for users, activities, goals, and merchants
- Public functions for activity logging, redemption, and administration
- Read-only functions for querying system state

### Data Models

**User Profile**: Principal address, token balance, total activities, active streak, registration date

**Activity Log**: Activity type, timestamp, value/duration, validation status, tokens earned

**Wellness Goal**: Goal type, target value, current progress, completion status, reward amount

**Merchant Profile**: Business name, status, total redemptions, settlement balance

**Product Offering**: Merchant, description, token price, availability status

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd wellness-rewards-platform

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Local Development

```bash
# Start Clarinet console
clarinet console

# Deploy to testnet
clarinet deploy --testnet
```

## Usage Examples

### For Users
1. Register by calling the platform for the first time
2. Log wellness activities daily
3. Set personal wellness goals
4. Earn tokens through verified activities
5. Redeem tokens for products/services

### For Merchants
1. Apply for merchant status
2. List products/services with token prices
3. Process redemption requests
4. Settle balances with platform

### For Administrators
1. Configure activity reward rates
2. Approve new merchants
3. Validate high-value activities
4. Monitor platform health metrics

## Security Considerations

- All administrative functions restricted to contract owner
- Activity validation prevents fraudulent reward claims
- Merchant vetting ensures quality redemption options
- Daily activity limits prevent exploitation
- Immutable audit trail of all transactions

## Roadmap

- Integration with fitness tracking APIs
- Mobile application for activity logging
- Expanded merchant network
- Community governance features
- Cross-chain redemption capabilities

## License

MIT License - See LICENSE file for details

## Contributing

Contributions welcome! Please submit issues and pull requests following the contribution guidelines.

## Contact

For questions, partnerships, or support, please contact the platform administrators.
