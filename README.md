# Side-Quest-Task-Runner

> Every task spawns side quests with better loot but no relevance.

## Overview

Side-Quest-Task-Runner is a Clarity smart contract system designed to manage task scheduling and reward distribution through a gamified framework. The system consists of two core contracts that work independently to handle task queueing and retrospective analytics.

## Architecture

### Contracts

#### 1. yak-shave-scheduler
Queues grooming operations before any compile. This contract manages task scheduling, prioritization, and execution tracking. It allows users to create tasks, assign priorities, and track completion status with a focus on preparatory operations that must occur before main tasks.

**Key Features:**
- Task creation and management
- Priority-based queuing system
- Execution tracking and status updates
- Time-based scheduling capabilities
- Task dependency management

#### 2. lootbox-retrospective
Awards badges for perfectly unnecessary detours. This contract provides a retrospective analysis system that rewards users for completing side quests, tracks achievements, and manages badge distribution based on task completion patterns.

**Key Features:**
- Badge minting and distribution
- Achievement tracking system
- Retrospective analytics
- Reward calculation based on task patterns
- User reputation management

## Technical Specifications

- **Language:** Clarity
- **Platform:** Stacks Blockchain
- **Contract Architecture:** Independent contracts with no cross-contract calls
- **Data Storage:** On-chain using Clarity maps and data variables

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

1. Clone the repository:
```bash
git clone https://github.com/ahmadisa72626-byte/Side-Quest-Task-Runner.git
cd Side-Quest-Task-Runner
```

2. Check contract syntax:
```bash
clarinet check
```

3. Run tests:
```bash
clarinet test
```

### Development

Create new contracts using:
```bash
clarinet contract new <contract-name>
```

Check all contracts:
```bash
clarinet check
```

## Contract Details

### yak-shave-scheduler

This contract implements a sophisticated task queuing system where operations are scheduled and tracked before execution. Tasks can be created with specific priorities, deadlines, and dependencies.

**Core Functions:**
- `create-task`: Initialize a new task with parameters
- `update-priority`: Modify task priority
- `mark-complete`: Mark task as completed
- `get-queue`: Retrieve current task queue

### lootbox-retrospective

This contract manages a gamified reward system that analyzes completed tasks and awards badges for various achievements. It tracks user behavior patterns and provides incentives for task completion.

**Core Functions:**
- `award-badge`: Distribute badges to users
- `calculate-rewards`: Compute rewards based on activity
- `get-user-stats`: Retrieve user achievement statistics
- `mint-achievement`: Create new achievement NFTs

## Use Cases

1. **Development Workflow Management**: Track pre-compilation tasks and operations
2. **Gamified Productivity**: Reward users for completing auxiliary tasks
3. **Achievement Systems**: Build reputation through consistent task completion
4. **Analytics & Insights**: Retrospective analysis of workflow patterns

## Security Considerations

- All contracts are independently auditable
- No cross-contract dependencies reduce attack surface
- Input validation on all public functions
- Access control for administrative functions
- Immutable badge records for transparency

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Open a Pull Request

## License

MIT License - See LICENSE file for details

## Support

For issues and questions:
- Open an issue on GitHub
- Review existing documentation
- Check Clarity language references

## Roadmap

- [ ] Enhanced task dependency graphs
- [ ] Multi-sig task approval
- [ ] NFT-based achievement system
- [ ] Cross-chain bridge integration
- [ ] Advanced analytics dashboard

## Acknowledgments

Built with Clarinet and the Stacks ecosystem tools. Special thanks to the Clarity developer community for their support and resources.
