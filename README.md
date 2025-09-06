# Real Estate Crowdfunding Governance Platform

A blockchain-based real estate crowdfunding platform built on Stacks with decentralized governance mechanisms. This platform enables collective investment in real estate properties through smart contracts with transparent governance and automated fund management.

## 🏗️ Architecture Overview

The platform consists of two main smart contracts:

### Investment Pool Contract (`investment-pool.clar`)
- **Property Investment Management**: Create and manage real estate investment pools
- **Investor Registration**: Track individual investors and their contributions
- **Fund Collection**: Handle STX deposits from investors with minimum/maximum limits
- **Share Distribution**: Calculate and track ownership shares based on contributions
- **Property Acquisition**: Withdraw funds for property purchases once funding goals are met
- **Return Distribution**: Distribute rental income and capital gains to investors proportionally

### Governance Contract (`governance.clar`)
- **Proposal System**: Create and manage governance proposals for property decisions
- **Voting Mechanism**: Token-weighted voting with customizable quorum requirements
- **Role Management**: Define admin roles and investor permissions
- **Decision Execution**: Automated execution of approved proposals
- **Transparency**: Full audit trail of all governance decisions

## 💰 Fund Flow Model

```
1. Property Listing → Investment Pool Creation
2. Investor Deposits → Share Calculation & Recording
3. Funding Goal Reached → Property Purchase Authorization
4. Property Acquisition → Ownership Transfer
5. Rental Income Collection → Return Distribution
6. Major Decisions → Governance Proposal & Voting
```

## 🗳️ Governance Model

### Voting Power
- **Proportional to Investment**: Voting weight based on share ownership
- **One Token, One Vote**: Fair representation based on financial commitment
- **Quorum Requirements**: Minimum participation needed for valid decisions

### Proposal Types
- **Property Management**: Maintenance, renovations, tenant policies
- **Financial Decisions**: Refinancing, sale authorization, dividend policy  
- **Strategic Changes**: Investment criteria, management team selection
- **Emergency Actions**: Urgent repairs, legal responses

### Voting Process
1. **Proposal Submission**: Any investor with minimum threshold can propose
2. **Discussion Period**: 7-day review and amendment phase
3. **Voting Period**: 14-day voting window for all investors
4. **Execution**: Automatic execution if proposal passes quorum and threshold

## 🛠️ Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) 2.8.0+
- [Node.js](https://nodejs.org/) 18.0+
- [Git](https://git-scm.com/)
- [GitHub CLI](https://cli.github.com/)

### Installation

```bash
# Clone the repository
git clone https://github.com/adamufatiha81/realty-crowdfund-governance
cd realty-crowdfund-governance

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Contract Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet (configure settings/Testnet.toml first)
clarinet deploy --testnet

# Deploy to mainnet (configure settings/Mainnet.toml first)  
clarinet deploy --mainnet
```

## 📋 Smart Contract Features

### Investment Pool Contract
- ✅ Property pool creation with metadata
- ✅ Investor registration and verification  
- ✅ STX deposit handling with limits
- ✅ Share calculation and tracking
- ✅ Funding goal monitoring
- ✅ Property purchase authorization
- ✅ Return distribution mechanisms
- ✅ Emergency withdrawal procedures

### Governance Contract  
- ✅ Proposal creation and management
- ✅ Voting system with weighted votes
- ✅ Quorum and threshold validation
- ✅ Proposal execution automation
- ✅ Role-based access control
- ✅ Event logging and transparency

## 🔒 Security Considerations

- **Fund Safety**: Multi-signature requirements for large transactions
- **Access Control**: Role-based permissions for critical functions
- **Validation**: Comprehensive input validation and error handling
- **Transparency**: All transactions and decisions recorded on-chain
- **Emergency Procedures**: Fail-safe mechanisms for unexpected situations

## 📄 License

MIT License - see [LICENSE](LICENSE) file for details.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📞 Support

For questions and support:
- Create an [Issue](https://github.com/adamufatiha81/realty-crowdfund-governance/issues)
- Join our community discussions
- Review the documentation in `/docs`

---

**Disclaimer**: This is experimental software for educational purposes. Always conduct thorough testing and auditing before using with real funds.
