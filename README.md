# Passive-Aggressive-CI-CD

A sarcastic and judgemental CI/CD pipeline system built on Stacks blockchain using Clarity smart contracts. This project implements a pipeline that doesn't just run your deployments—it judges them with passive-aggressive commentary, guilt trips, and dramatic flair.

## Overview

Passive-Aggressive-CI-CD is a blockchain-based CI/CD system that tracks deployments, code reviews, and rollbacks while providing sardonic feedback on your development practices. The system consists of two main smart contracts that work together to create an unforgettable (and slightly uncomfortable) deployment experience.

## Features

### Sarcasm Linter
- Leaves condescending code review comments on your commits
- Tracks review statistics and snark levels
- Issues sarcastic badges for code quality milestones
- Implements a reputation system based on code review findings

### Guilt-Trip Notifier
- Reminds you about unmerged branches from months ago
- Tracks abandoned work and forgotten pull requests
- Calculates guilt scores based on neglected code
- Sends passive-aggressive notifications about your technical debt

## Smart Contracts

### sarcasm-linter.clar
Manages code review comments with a healthy dose of condescension. Features include:
- Creating and storing sarcastic code reviews
- Tracking developer review history
- Issuing snark badges for various code quality achievements
- Computing overall snark reputation scores

### guilt-trip-notifier.clar
Keeps track of your abandoned code and reminds you about it. Features include:
- Recording unmerged branches and forgotten PRs
- Calculating guilt scores based on age and importance
- Managing notification preferences
- Tracking acknowledgments of technical debt

## Technology Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Framework:** Clarinet
- **Testing:** Clarinet's built-in testing framework

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Stacks wallet for contract deployment

### Installation

1. Clone the repository:
```bash
git clone https://github.com/babahadiza94-droid/Passive-Aggressive-CI-CD.git
cd Passive-Aggressive-CI-CD
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
npm test
```

### Usage

#### Deploying Contracts

Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

#### Interacting with Contracts

##### Submit a Code Review (Sarcasm Linter)
```clarity
(contract-call? .sarcasm-linter submit-review commit-hash file-path line-number "Oh wow, another nested if statement. Bold choice." u8)
```

##### Record an Unmerged Branch (Guilt-Trip Notifier)
```clarity
(contract-call? .guilt-trip-notifier record-branch "feature/that-thing-i-started" "That revolutionary feature you were so excited about" u7)
```

## Contract Architecture

### Data Structures

Both contracts utilize Clarity's robust data types:
- Maps for efficient storage and retrieval
- Tuples for complex data structures
- Lists for historical tracking
- Uint for numerical calculations

### Security Features

- Principal-based authorization
- Read-only functions for safe data access
- Input validation and error handling
- Immutable audit trails

## Development

### Project Structure
```
Passive-Aggressive-CI-CD/
├── contracts/
│   ├── sarcasm-linter.clar
│   └── guilt-trip-notifier.clar
├── tests/
│   ├── sarcasm-linter.test.ts
│   └── guilt-trip-notifier.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Testing

Run the test suite:
```bash
clarinet test
```

Run with coverage:
```bash
npm run test:coverage
```

## Contributing

Contributions are welcome! Feel free to:
- Submit sarcastic comment templates
- Add new guilt-trip notification types
- Improve the snark calculation algorithms
- Create additional passive-aggressive features

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Acknowledgments

- Built with Clarity and the Stacks blockchain
- Inspired by every condescending code review ever received
- Dedicated to developers everywhere who have abandoned side projects

## Disclaimer

This project is intended for educational and entertainment purposes. While the sarcasm is real, the judgement is all in good fun. Please be kind to your fellow developers in actual code reviews.

---

**Warning:** Prolonged use may result in feelings of guilt about that branch you created 8 months ago and forgot about. Use responsibly.
