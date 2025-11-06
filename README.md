# Habit-Stack-Optimizer

Intelligently chains related habits to maximize adherence using blockchain-based smart contracts on the Stacks network.

## Overview

The Habit-Stack-Optimizer is a decentralized system designed to help users build sustainable habit chains by leveraging smart contract logic. It groups habits with similar triggers and rewards while providing streak protection mechanisms during temporary lapses.

## Core Features

### Context-Aware Bundling
- **Intelligent Grouping**: Automatically clusters habits that share similar triggers, contexts, or reward mechanisms
- **Trigger Recognition**: Identifies temporal, spatial, and emotional triggers to create natural habit chains
- **Reward Optimization**: Maximizes adherence by aligning habit rewards with user motivations

### Streak Protection Circuit
- **Lapse Management**: Temporarily suspends conflicting habits during periods of non-adherence
- **Recovery Mode**: Provides grace periods to help users recover from breaks without losing progress
- **Conflict Resolution**: Prevents habit interference by intelligently managing overlapping commitments

## Smart Contracts

This project includes two core smart contracts:

### 1. context-aware-bundling.clar
Groups habits with similar triggers and rewards to create effective habit stacks.

### 2. streak-protection-circuit.clar
Temporarily suspends conflicting habits during lapses to protect long-term progress.

## Architecture

The system operates on the Stacks blockchain, utilizing Clarity smart contracts for:
- Immutable habit tracking
- Transparent streak calculations
- Decentralized habit management
- Trustless reward distribution

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet/getting-started) installed
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone https://github.com/sabson843-netizen/Habit-Stack-Optimizer.git

# Navigate to project directory
cd Habit-Stack-Optimizer

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Open Clarinet console
clarinet console
```

## Contract Interactions

### Creating a Habit Stack
Use the context-aware bundling contract to group related habits based on their triggers and rewards.

### Protecting Streaks
Leverage the streak protection circuit to maintain progress during temporary setbacks by managing conflicting habits.

## Testing

The project includes comprehensive test suites for all contracts:

```bash
npm test
```

## Project Structure

```
Habit-Stack-Optimizer/
├── contracts/
│   ├── context-aware-bundling.clar
│   └── streak-protection-circuit.clar
├── tests/
│   ├── context-aware-bundling.test.ts
│   └── streak-protection-circuit.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest

## Use Cases

1. **Morning Routine Optimization**: Bundle meditation, exercise, and journaling with similar time-based triggers
2. **Professional Development**: Chain learning activities with work-related contexts
3. **Health and Wellness**: Group nutrition, sleep, and fitness habits for comprehensive wellness tracking
4. **Productivity Enhancement**: Link task completion habits with environmental and contextual triggers

## Security Considerations

All smart contracts have been designed with security best practices:
- No cross-contract calls to minimize attack surface
- Proper access controls and ownership verification
- Input validation for all public functions
- Clear error handling and recovery mechanisms

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

MIT License - See LICENSE file for details

## Contact

For questions or support, please open an issue on GitHub.

## Acknowledgments

Built with Clarinet and the Stacks ecosystem.
