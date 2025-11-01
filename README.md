# Gym Membership Usage Reality Check Ledger

A blockchain-based system for tracking the true ROI of gym memberships by comparing monthly optimism with biannual attendance reality.

## Overview

The Gym Membership Usage Reality Check Ledger is a Clarity smart contract system built on the Stacks blockchain that helps gym members understand the real cost of their fitness commitments. By tracking attendance, equipment depreciation, and resolution adherence, this system provides transparent insights into the actual value extracted from gym memberships.

## Problem Statement

Many gym-goers experience the disconnect between:
- **Monthly Optimism**: The enthusiastic commitment made when signing up or renewing
- **Biannual Attendance**: The actual frequency of visits over time
- **Hidden Costs**: Laundry procrastination, unused activewear, and abandoned resolutions

This system quantifies these metrics on an immutable ledger, providing accountability and data-driven insights.

## Smart Contracts

### 1. Leggings Per Visit Depreciation Model

Calculates the true cost-per-squat by factoring in:
- Equipment purchase costs (leggings, shoes, water bottles)
- Actual visit frequency
- Laundry procrastination delays affecting equipment lifecycle
- Depreciation curves for activewear

**Key Features:**
- Track equipment purchases and their costs
- Record actual gym visits
- Calculate cost-per-visit metrics
- Monitor equipment depreciation over time
- Account for laundry-induced wear and tear

### 2. New Year Resolution Attrition Curve

Forecasts gym attendance drop-off patterns with:
- Week-by-week attendance tracking
- Confounding variable analysis (brunch invitations, weather, Netflix releases)
- Resolution sustainability scoring
- Predictive modeling for long-term commitment

**Key Features:**
- Monitor resolution start dates and initial commitments
- Track weekly attendance patterns
- Identify drop-off inflection points
- Calculate resolution half-life
- Analyze external factors affecting adherence

## Architecture

```
┌─────────────────────────────────────────────────┐
│  Gym Membership Usage Reality Check Ledger      │
├─────────────────────────────────────────────────┤
│                                                  │
│  ┌────────────────────────────────────────┐    │
│  │  Leggings Per Visit Depreciation      │    │
│  │  - Equipment tracking                  │    │
│  │  - Visit logging                       │    │
│  │  - Cost analysis                       │    │
│  │  - Depreciation calculation            │    │
│  └────────────────────────────────────────┘    │
│                                                  │
│  ┌────────────────────────────────────────┐    │
│  │  New Year Resolution Attrition Curve   │    │
│  │  - Resolution tracking                 │    │
│  │  - Weekly attendance monitoring        │    │
│  │  - Drop-off prediction                 │    │
│  │  - External factor analysis            │    │
│  └────────────────────────────────────────┘    │
│                                                  │
└─────────────────────────────────────────────────┘
```

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Testing Framework**: Vitest
- **Version Control**: Git/GitHub

## Use Cases

1. **Personal Accountability**: Track your own gym usage and equipment costs
2. **Gym Analytics**: Aggregate data for membership retention insights
3. **Financial Planning**: Understand true fitness costs for budgeting
4. **Social Motivation**: Share commitment scores with workout partners
5. **Equipment Lifecycle Management**: Optimize activewear replacement timing

## Getting Started

### Prerequisites

- Clarinet installed ([Installation Guide](https://docs.hiro.so/clarinet))
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/kadnikovvs3zahaaas-oss/Gym-Membership-Usage-Reality-Check-Ledger.git

# Navigate to project directory
cd Gym-Membership-Usage-Reality-Check-Ledger

# Install dependencies
npm install
```

### Running Tests

```bash
# Check contract syntax
clarinet check

# Run test suite
npm test
```

### Deployment

```bash
# Deploy to Devnet
clarinet integrate

# Deploy to Testnet (requires configuration)
clarinet deploy --testnet
```

## Contract Interactions

### Recording Equipment Purchase

```clarity
(contract-call? .leggings-per-visit-depreciation-model 
  add-equipment 
  "Premium Leggings" 
  u8500 
  u365)
```

### Logging Gym Visit

```clarity
(contract-call? .leggings-per-visit-depreciation-model 
  log-visit 
  u45)
```

### Starting Resolution Tracking

```clarity
(contract-call? .new-year-resolution-attrition-curve 
  start-resolution 
  "5x weekly workouts" 
  u5)
```

### Recording Weekly Attendance

```clarity
(contract-call? .new-year-resolution-attrition-curve 
  record-week 
  u3 
  (list "brunch" "rain"))
```

## Data Models

### Equipment Entry
- ID (uint)
- Name (string)
- Purchase Cost (uint)
- Purchase Date (uint)
- Expected Lifespan (uint)
- Laundry Delay Factor (uint)

### Visit Record
- Visit ID (uint)
- Timestamp (uint)
- Duration (minutes)
- Equipment Used (list)

### Resolution Entry
- Resolution ID (uint)
- Start Date (uint)
- Target Frequency (uint)
- Current Week (uint)
- Attendance History (list)
- Confounding Factors (list)

## Metrics Calculated

1. **Cost Per Visit**: Total equipment cost / actual visits
2. **Cost Per Squat**: Equipment depreciation / exercise volume
3. **Resolution Sustainability Score**: Adherence rate over time
4. **Attrition Velocity**: Rate of attendance decline
5. **Laundry Procrastination Impact**: Depreciation acceleration factor

## Roadmap

- [ ] Integration with fitness trackers
- [ ] NFT badges for milestone achievements
- [ ] Community comparison features
- [ ] Advanced predictive analytics
- [ ] Mobile app interface
- [ ] DeFi integration for membership financing

## Contributing

Contributions welcome! Please read our contributing guidelines and submit pull requests for any enhancements.

## License

MIT License - see LICENSE file for details

## Support

For questions, issues, or feature requests, please open an issue on GitHub.

## Acknowledgments

Built with Clarity and caffeinated determination by developers who understand the gym struggle is real.

---

*Remember: The blockchain never forgets your New Year's resolutions, even when you do.*
