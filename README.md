# 🚚 Crowdsourced Delivery Fleet Governance

A decentralized autonomous organization (DAO) for managing a crowdsourced delivery network on the Stacks blockchain. Delivery agents govern network rules, pricing, and collectively share profits.

## ✨ Features

- 🎯 **Agent Registration**: Delivery agents can register and build reputation
- 🗳️ **DAO Governance**: Vote on proposals for network rules and pricing
- 💰 **Profit Distribution**: Proportional profit sharing based on completed deliveries
- 📊 **Reputation System**: Track delivery performance and voting power
- ⚡ **Proposal Execution**: Automated execution of passed proposals
- 🔐 **Decentralized Control**: No single authority controls the network

## 🏗️ Contract Architecture

### Core Components

**Agent Management**
- Register as a delivery agent
- Complete deliveries to earn reputation
- Build voting power through activity

**Governance System**
- Create proposals for delivery pricing or platform fees
- Vote on proposals with reputation-weighted power
- Execute passed proposals after voting period

**Profit Sharing**
- Deposit profits to the collective pool
- Claim proportional profits based on deliveries completed
- Time-based profit distribution mechanism

## 📋 Contract Functions

### Public Functions

**`register-agent`**
Register as a new delivery agent in the network.

**`complete-delivery`**
Mark a delivery as completed, increasing reputation and voting power.

**`create-proposal (proposal-type new-value description)`**
Create a governance proposal to change network parameters.
- `proposal-type`: "delivery-price" or "platform-fee"
- `new-value`: New value in micro-STX
- `description`: Description of the proposal

**`vote-on-proposal (proposal-id vote-for)`**
Vote on an active proposal with your reputation-weighted voting power.
- `proposal-id`: ID of the proposal
- `vote-for`: true for yes, false for no

**`execute-proposal (proposal-id)`**
Execute a passed proposal after the voting period ends.

**`deposit-profits`**
Deposit STX to the profit pool for distribution to agents.

**`claim-profits`**
Claim your proportional share of the profit pool based on completed deliveries.

### Read-Only Functions

**`get-agent-info (agent)`**
Retrieve registration details and stats for an agent.

**`get-proposal (proposal-id)`**
Get details of a specific proposal.

**`has-voted (proposal-id voter)`**
Check if an agent has voted on a proposal.

**`get-delivery-price`**
Get the current base delivery price.

**`get-platform-fee`**
Get the current platform fee percentage.

**`get-profit-pool`**
Get the total amount in the profit pool.

**`get-total-agents`**
Get the total number of registered agents.

**`get-agent-voting-power (agent)`**
Calculate voting power for an agent.

**`get-proposal-status (proposal-id)`**
Get the current status of a proposal (active, passed, executed).

## 🚀 Usage Example

### Register as an Agent
```clarity
(contract-call? .Crowdsourced-Delivery-Fleet-Governance register-agent)
```

### Complete a Delivery
```clarity
(contract-call? .Crowdsourced-Delivery-Fleet-Governance complete-delivery)
```

### Create a Proposal
```clarity
(contract-call? .Crowdsourced-Delivery-Fleet-Governance 
  create-proposal 
  "delivery-price" 
  u1500000 
  "Increase base delivery price to 1.5 STX")
```

### Vote on Proposal
```clarity
(contract-call? .Crowdsourced-Delivery-Fleet-Governance 
  vote-on-proposal 
  u0 
  true)
```

### Execute Proposal
```clarity
(contract-call? .Crowdsourced-Delivery-Fleet-Governance execute-proposal u0)
```

### Claim Profits
```clarity
(contract-call? .Crowdsourced-Delivery-Fleet-Governance claim-profits)
```

## 🔧 Configuration

- **Voting Period**: 1440 blocks (~10 days)
- **Proposal Threshold**: 50% of votes needed to pass
- **Initial Delivery Price**: 1 STX (1,000,000 micro-STX)
- **Initial Platform Fee**: 10%
- **Voting Power Formula**: 1 + (deliveries completed / 10)

## 📦 Testing

Run Clarinet tests:
```bash
npm install
npm test
```

Check contract syntax:
```bash
clarinet check
```

## 🛠️ Development

### Prerequisites
- Clarinet
- Node.js
- Stacks wallet

### Local Development
```bash
clarinet integrate
```

## 📜 License

MIT

## 🤝 Contributing

Contributions welcome! Submit proposals through the DAO governance system once deployed.

## 🔗 Resources

- [Clarity Language](https://docs.stacks.co/clarity)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [Stacks Blockchain](https://www.stacks.co)
