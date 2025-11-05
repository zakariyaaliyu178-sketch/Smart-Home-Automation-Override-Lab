# Smart Home Automation Override Lab

A blockchain-based smart contract system for smart home automation management, designed to handle motion detection predictions and roommate preference optimization through decentralized consensus.

## Overview

The Smart Home Automation Override Lab consists of two core smart contracts that work together to create a robust home automation system on the Stacks blockchain:

1. **Motion False Positive Forecaster** - Predicts and manages false positive motion detection events
2. **Roommate Approval AB Tester** - Optimizes automation routines based on roommate feedback and preferences

## Features

### Motion False Positive Forecaster
- Track and log motion detection events with timestamps
- Classify detections as true positives or false positives
- Calculate accuracy metrics and false positive rates
- Time-based analysis for identifying problematic periods (e.g., 2am shadow issues)
- Historical data storage for pattern recognition

### Roommate Approval AB Tester
- Register multiple roommates with voting rights
- Create and manage automation routine proposals
- A/B testing framework for routine variations
- Voting mechanism for approval/disapproval
- Feedback collection and sentiment tracking
- Optimize routines for minimal passive-aggressive responses

## Smart Contract Architecture

### Data Structures

Both contracts utilize efficient Clarity data structures:
- Maps for storing persistent state
- Principal-based authentication
- Uint-based counters and metrics
- Boolean flags for status tracking

### Access Control

Contracts implement role-based access:
- Contract owner privileges for initialization
- Roommate registration and verification
- Event submission permissions
- Vote submission controls

## Use Cases

1. **False Positive Reduction**: Learn from historical motion events to reduce unnecessary automation triggers
2. **Household Harmony**: Democratic decision-making for shared space automation
3. **Optimization**: Data-driven refinement of automation routines
4. **Accountability**: Transparent tracking of who approved which automations

## Technical Specifications

- **Language**: Clarity
- **Blockchain**: Stacks
- **Development Tool**: Clarinet
- **Testing**: Vitest with Clarinet SDK

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Smart-Home-Automation-Override-Lab

# Install dependencies
npm install

# Run tests
npm test

# Check contract syntax
clarinet check
```

## Contract Functions

### Motion False Positive Forecaster

- `initialize` - Set up contract owner
- `log-motion-event` - Record new motion detection
- `classify-event` - Mark event as true/false positive
- `get-accuracy-stats` - Retrieve performance metrics
- `get-event-details` - Query specific event data

### Roommate Approval AB Tester

- `initialize` - Set up contract owner
- `register-roommate` - Add new household member
- `create-routine` - Propose new automation
- `vote-on-routine` - Cast approval vote
- `submit-feedback` - Record sentiment
- `get-routine-status` - Check approval state

## Development Workflow

1. **Main Branch**: Production-ready code and documentation
2. **Development Branch**: Active feature development and contract implementation
3. **Pull Requests**: All changes merged via PR with review

## Security Considerations

- All state-changing functions require proper authentication
- Vote counts prevent double-voting
- Event classification restricted to authorized principals
- Owner-only administrative functions

## Future Enhancements

- Machine learning integration for prediction accuracy
- Cross-contract communication for unified decision-making
- Time-weighted voting based on household tenure
- Integration with IoT device APIs
- Mobile app interface

## License

MIT

## Contributing

Contributions welcome! Please submit pull requests with:
- Clear description of changes
- Test coverage for new features
- Updated documentation

## Contact

For questions or support, please open an issue in the repository.

---

**Disclaimer**: This system is designed for learning and experimentation. Always ensure proper testing before deploying to production environments.
