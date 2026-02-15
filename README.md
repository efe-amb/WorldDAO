# WorldDAO

A participant-driven virtual world modification and experience governance platform built on the Stacks blockchain. WorldDAO enables collective decision-making through a sophisticated voting system that empowers communities to vote on environment changes and prioritize experiences through engagement-based mechanics.

## Overview

WorldDAO is a decentralized autonomous organization (DAO) smart contract written in Clarity that facilitates democratic governance of virtual worlds. The platform incentivizes participation through an engagement point system where active members gain increased voting power, ensuring that those most invested in the community have proportional influence over its direction.

## Features

### Governance System
- **Multi-Type Proposals**: Support for three proposal categories:
  - Environment modifications (physical world changes)
  - Experience prioritization (feature and content priorities)
  - Governance updates (system parameter changes)
- **Weighted Voting**: Voting power scales with user engagement (1x to 5x multiplier)
- **Flexible Voting Period**: Configurable voting duration (default: 1008 blocks, approximately 1 week)
- **Quorum Requirements**: Minimum participation threshold (default: 20%)
- **Democratic Execution**: Proposals automatically executable once passed

### Engagement Mechanics
- **Point-Based System**: Users earn engagement points through platform participation
- **Activity Tracking**: Monitors user activity timestamps for potential engagement decay
- **Progressive Voting Weight**:
  - 0-100 points: 1x voting weight
  - 101-500 points: 2x voting weight
  - 501-1000 points: 3x voting weight
  - 1000+ points: 5x voting weight
- **Participation Rewards**: Automatic engagement point distribution for:
  - Registering as a participant: 50 points
  - Creating proposals: 20 points
  - Voting on proposals: 5 points
  - Executing proposals: 10 points
  - Updating experience priorities: 2 points

### Environment Management
- **Modification Tracking**: Permanent record of approved environment changes
- **Parameter Storage**: Stores modification types and associated parameters
- **Application Verification**: Ensures only executed proposals can modify the environment
- **Timestamped Changes**: Records when modifications were applied

### Experience Prioritization
- **Dynamic Scoring**: Community-driven priority scores for different experiences
- **Score Adjustments**: Members can increase or decrease experience priorities
- **Historical Tracking**: Maintains timestamps of priority updates
- **Collective Intelligence**: Aggregate community preferences guide development

## Technical Specifications

### Blockchain
- **Platform**: Stacks blockchain
- **Language**: Clarity (version 3)
- **Epoch**: Latest

### Contract Details
- **Contract Name**: WorldDAO
- **Version**: 1.0.0
- **Clarity Version**: 3

### Key Constants
- **Minimum Engagement to Propose**: 100 points
- **Minimum Engagement to Vote**: 10 points
- **Default Voting Period**: 1008 blocks (~7 days)
- **Default Quorum**: 20%

### Error Codes
- `u100`: Owner-only function
- `u101`: Proposal or data not found
- `u102`: User has already voted
- `u103`: Proposal voting period has expired
- `u104`: Proposal is not active
- `u105`: Insufficient engagement points
- `u106`: Invalid proposal type
- `u107`: Unauthorized action

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v18 or higher)
- npm or yarn package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd WorldDAO
```

2. Navigate to the contract directory:
```bash
cd WorldDAO_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet check
```

## Usage Examples

### Participant Registration

Register as a new participant and receive initial engagement points:

```clarity
(contract-call? .WorldDAO register-participant)
```

Returns: `(ok true)` and grants 50 engagement points

### Creating a Proposal

Create a proposal for an environment modification:

```clarity
(contract-call? .WorldDAO create-proposal
  "Add Central Plaza"
  u"Proposal to add a central gathering space with fountain and seating areas for community events"
  u1  ;; PROPOSAL-TYPE-ENVIRONMENT
)
```

Requirements:
- Minimum 100 engagement points
- Valid proposal type (1=Environment, 2=Experience, 3=Governance)

Returns: Proposal ID (e.g., `(ok u1)`)

### Voting on a Proposal

Cast a vote on an active proposal:

```clarity
(contract-call? .WorldDAO vote-on-proposal
  u1    ;; proposal-id
  true  ;; vote-yes (true for yes, false for no)
)
```

Requirements:
- Minimum 10 engagement points
- Proposal must be active
- Within voting period
- User hasn't voted yet

Returns: `(ok true)` and grants 5 engagement points

### Executing a Passed Proposal

Execute a proposal after voting period ends:

```clarity
(contract-call? .WorldDAO execute-proposal u1)
```

Requirements:
- Voting period has ended
- More yes votes than no votes
- Proposal not already executed

Returns: `(ok true)` and grants 10 engagement points

### Applying Environment Modifications

Apply an approved environment modification:

```clarity
(contract-call? .WorldDAO apply-environment-modification
  u1
  "terrain-modification"
  u"{'type': 'plaza', 'coordinates': [100, 200], 'size': 50}"
)
```

Requirements:
- Proposal must be executed
- Proposal must be type ENVIRONMENT (u1)

### Updating Experience Priorities

Adjust priority scores for experiences:

```clarity
(contract-call? .WorldDAO update-experience-priority
  "multiplayer-events"
  10  ;; positive adjustment increases priority
)
```

Returns: New score value and grants 2 engagement points

### Reading Contract State

Check user engagement:
```clarity
(contract-call? .WorldDAO get-user-engagement 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Get proposal details:
```clarity
(contract-call? .WorldDAO get-proposal u1)
```

Check proposal status:
```clarity
(contract-call? .WorldDAO get-proposal-status u1)
```

Get voting weight:
```clarity
(contract-call? .WorldDAO get-voting-weight 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

Check if user voted:
```clarity
(contract-call? .WorldDAO has-voted u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### User Management

**`register-participant`**
- Description: Registers a new participant and grants initial engagement points
- Parameters: None
- Returns: `(ok true)`
- Grants: 50 engagement points

**`add-engagement`** (Owner Only)
- Description: Manually add engagement points to a participant
- Parameters:
  - `participant`: principal - User to receive points
  - `points`: uint - Number of points to add
- Returns: `(ok uint)` - New engagement total
- Access: Contract owner only

#### Proposal Management

**`create-proposal`**
- Description: Create a new governance proposal
- Parameters:
  - `title`: string-ascii 100 - Proposal title
  - `description`: string-utf8 500 - Detailed description
  - `proposal-type`: uint - Type (1=Environment, 2=Experience, 3=Governance)
- Returns: `(ok uint)` - Proposal ID
- Requirements: 100 engagement points minimum
- Grants: 20 engagement points

**`vote-on-proposal`**
- Description: Cast a weighted vote on a proposal
- Parameters:
  - `proposal-id`: uint - ID of proposal to vote on
  - `vote-yes`: bool - true for yes, false for no
- Returns: `(ok true)`
- Requirements: 10 engagement points minimum, proposal active, hasn't voted
- Grants: 5 engagement points

**`execute-proposal`**
- Description: Execute a passed proposal after voting ends
- Parameters:
  - `proposal-id`: uint - ID of proposal to execute
- Returns: `(ok true)`
- Requirements: Voting ended, more yes than no votes, not already executed
- Grants: 10 engagement points

**`cancel-proposal`**
- Description: Cancel an active proposal
- Parameters:
  - `proposal-id`: uint - ID of proposal to cancel
- Returns: `(ok true)`
- Access: Proposal creator or contract owner

#### Environment & Experience Management

**`apply-environment-modification`**
- Description: Apply an environment modification from an executed proposal
- Parameters:
  - `proposal-id`: uint - Executed proposal ID
  - `modification-type`: string-ascii 50 - Type of modification
  - `parameters`: string-utf8 500 - JSON-formatted parameters
- Returns: `(ok true)`
- Requirements: Proposal executed and type ENVIRONMENT

**`update-experience-priority`**
- Description: Adjust priority score for an experience
- Parameters:
  - `experience-name`: string-ascii 50 - Name of experience
  - `score-adjustment`: int - Positive or negative adjustment
- Returns: `(ok uint)` - New score
- Grants: 2 engagement points

#### Administrative Functions

**`set-voting-period`** (Owner Only)
- Description: Update the voting period duration
- Parameters:
  - `new-period`: uint - New period in blocks
- Returns: `(ok true)`

**`set-quorum-percentage`** (Owner Only)
- Description: Update quorum requirement percentage
- Parameters:
  - `new-quorum`: uint - New percentage (0-100)
- Returns: `(ok true)`

### Read-Only Functions

**`get-user-engagement`**
- Parameters: `user`: principal
- Returns: `(ok uint)` - User's engagement points

**`get-voting-weight`**
- Parameters: `user`: principal
- Returns: `(ok uint)` - User's calculated voting weight

**`get-proposal`**
- Parameters: `proposal-id`: uint
- Returns: `(ok (optional {...}))` - Proposal details

**`has-voted`**
- Parameters: `proposal-id`: uint, `voter`: principal
- Returns: `(ok bool)` - Whether user has voted

**`get-vote`**
- Parameters: `proposal-id`: uint, `voter`: principal
- Returns: `(ok (optional {...}))` - Vote details

**`get-experience-priority`**
- Parameters: `experience-name`: string-ascii 50
- Returns: `(ok (optional {...}))` - Priority data

**`get-environment-modification`**
- Parameters: `mod-id`: uint
- Returns: `(ok (optional {...}))` - Modification details

**`get-proposal-count`**
- Returns: `(ok uint)` - Total number of proposals

**`get-voting-period`**
- Returns: `(ok uint)` - Current voting period in blocks

**`get-quorum-percentage`**
- Returns: `(ok uint)` - Current quorum percentage

**`is-proposal-active`**
- Parameters: `proposal-id`: uint
- Returns: `(ok bool)` - Whether proposal is active and within voting period

**`get-proposal-status`**
- Parameters: `proposal-id`: uint
- Returns: `(ok string)` - Status: "active", "passed", "failed", "executed", or "cancelled"

## Testing

### Run Tests

Execute the test suite:

```bash
npm test
```

### Run Tests with Coverage

Generate coverage report and cost analysis:

```bash
npm run test:report
```

### Watch Mode

Automatically run tests on file changes:

```bash
npm run test:watch
```

## Deployment Guide

### Local Deployment (Development)

1. Start a local Clarinet console:
```bash
clarinet console
```

2. The contract will be automatically deployed in the console environment

### Testnet Deployment

1. Configure your testnet account in `Clarinet.toml`:
```toml
[accounts.deployer]
mnemonic = "your mnemonic phrase here"
```

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Configure mainnet settings in `Clarinet.toml`

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify contract deployment:
```bash
clarinet deployments status --mainnet
```

## Security Considerations

### Access Control
- Owner-only functions are protected by `contract-owner` checks
- Users can only cancel their own proposals (or owner can cancel any)
- Engagement thresholds prevent spam and ensure meaningful participation

### Vote Integrity
- One vote per user per proposal
- Votes are immutable once cast
- Voting only allowed during active period
- Weight calculated consistently based on engagement

### Proposal Safety
- Type validation ensures only valid proposal types
- Execution requires voting period completion
- Proposals can only be executed once
- Environment modifications require executed ENVIRONMENT-type proposals

### Recommendations
- Regularly monitor engagement point distribution
- Review and audit proposal execution patterns
- Consider implementing engagement decay for inactive users
- Implement additional validation in frontend applications
- Use multi-sig for contract ownership in production
- Conduct professional security audit before mainnet deployment
- Monitor for unusual voting patterns or coordinated attacks
- Consider implementing time-locks for critical governance changes

### Known Limitations
- Engagement decay is tracked but not automatically enforced
- Quorum checking is implemented but not enforced in execute-proposal
- No built-in mechanism to slash malicious actors
- Experience priority adjustments are unrestricted

## Development

### Project Structure
```
WorldDAO/
├── README.md
└── WorldDAO_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── WorldDAO.clar
    ├── tests/
    ├── package.json
    ├── tsconfig.json
    └── vitest.config.js
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

### Code Style

- Follow Clarity best practices
- Use descriptive variable names
- Comment complex logic
- Maintain consistent indentation
- Write comprehensive tests

## License

ISC

## Support

For questions, issues, or contributions, please open an issue in the repository.

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.
