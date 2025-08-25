# Sustainable Transportation Incentive Program

A comprehensive blockchain-based system for managing sustainable transportation incentives, built on the Stacks blockchain using Clarity smart contracts.

## Overview

This system provides a decentralized platform for tracking, rewarding, and optimizing sustainable transportation behaviors including public transit usage, carpooling, electric vehicle adoption, and carbon footprint reduction.

## System Architecture

The platform consists of five interconnected smart contracts:

### 1. User Management Contract (`user-management.clar`)
- User registration and profile management
- Reputation scoring system
- User verification and authentication
- Profile updates and preferences

### 2. Transit Tracking Contract (`transit-tracking.clar`)
- Public transit usage tracking
- Route verification and validation
- Reward calculation and distribution
- Integration with transit authorities

### 3. Carpooling Coordination Contract (`carpooling.clar`)
- Ride matching and coordination
- Driver and passenger management
- Trip verification and completion
- Shared ride incentive distribution

### 4. EV Charging Network Contract (`ev-charging.clar`)
- Charging station registration and management
- Usage tracking and billing
- Network optimization
- Green energy source verification

### 5. Carbon Footprint Contract (`carbon-footprint.clar`)
- Carbon emission calculation
- Offset credit management
- Environmental impact tracking
- Sustainability goal monitoring

## Key Features

- **Decentralized Incentive Distribution**: Automated reward distribution based on verified sustainable transportation activities
- **Multi-Modal Integration**: Support for various transportation modes with unified tracking
- **Carbon Impact Measurement**: Real-time carbon footprint calculation and offset coordination
- **Behavioral Analytics**: Data-driven insights for optimizing incentive programs
- **Community Governance**: Stakeholder participation in program parameters and improvements

## Token Economics

The system uses a native utility token for:
- Reward distribution to users
- Payment for premium features
- Governance voting rights
- Staking for network security

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js 18+ for testing
- Stacks wallet for interaction

### Installation

\`\`\`bash
# Clone the repository
git clone <repository-url>
cd sustainable-transport-contracts

# Install dependencies
npm install

# Run tests
npm test

# Deploy contracts (testnet)
clarinet deploy --testnet
\`\`\`

### Contract Deployment Order

1. `user-management.clar` - Core user system
2. `transit-tracking.clar` - Transit functionality
3. `carpooling.clar` - Ride sharing features
4. `ev-charging.clar` - EV infrastructure
5. `carbon-footprint.clar` - Environmental tracking

## Usage Examples

### Register a New User
```clarity
(contract-call? .user-management register-user "alice" "alice@example.com")
