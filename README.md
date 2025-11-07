# Procurement Contract Management System

A blockchain-based government purchasing platform built on the Stacks blockchain using Clarity smart contracts. This system manages the complete lifecycle of government procurement including vendor bid submissions, proposal evaluation, contract awards, performance monitoring, and milestone-based payment processing.

## Overview

The Procurement Contract Management System provides a transparent, auditable, and efficient platform for government agencies to manage their procurement processes. By leveraging blockchain technology, the system ensures integrity, reduces fraud, and maintains a permanent record of all procurement activities.

## Features

### Bid Management
- **Bid Submission**: Vendors can submit detailed bids for procurement opportunities
- **Bid Tracking**: Complete history of all submitted bids with timestamps
- **Bid Validation**: Automatic validation of bid requirements and vendor credentials

### Proposal Evaluation
- **Multi-Criteria Scoring**: Evaluate proposals based on price, technical merit, and vendor qualifications
- **Transparent Scoring**: All evaluation scores recorded on-chain for audit purposes
- **Evaluator Management**: Designated evaluators with proper authorization

### Contract Awarding
- **Automated Awards**: Contract awards based on evaluation results
- **Award Notifications**: On-chain notifications for successful vendors
- **Contract Terms**: Detailed contract terms stored immutably

### Performance Monitoring
- **Milestone Tracking**: Monitor contractor progress against defined milestones
- **Performance Metrics**: Record and evaluate vendor performance
- **Compliance Checks**: Ensure vendors meet contractual obligations

### Payment Processing
- **Milestone-Based Payments**: Release payments upon milestone completion
- **Payment Verification**: Multi-step verification before fund release
- **Payment History**: Complete audit trail of all payments

## Architecture

### Smart Contract Components

**procurement-manager.clar**
- Core contract managing all procurement operations
- Handles bid lifecycle from submission to contract award
- Manages milestone tracking and payment processing
- Implements role-based access control

## Data Structures

### Procurement Request
- Request ID
- Requesting agency
- Budget allocation
- Requirements specification
- Submission deadline
- Status

### Bid Submission
- Bid ID
- Vendor principal
- Procurement request reference
- Bid amount
- Technical proposal
- Submission timestamp

### Contract Award
- Contract ID
- Awarded vendor
- Contract value
- Start and end dates
- Milestones
- Payment terms

### Performance Record
- Vendor principal
- Contract reference
- Performance rating
- Compliance status
- Issues and resolutions

## Getting Started

### Prerequisites
- Clarinet installed on your system
- Stacks wallet for testing
- Node.js and npm (for running tests)

### Installation

```bash
# Clone the repository
git clone https://github.com/nicholaselias238/Procurement-contract-management.git

# Navigate to project directory
cd Procurement-contract-management

# Install dependencies
npm install

# Run Clarinet checks
clarinet check
```

### Running Tests

```bash
# Run all tests
npm test

# Run specific test file
npm test -- procurement-manager.test.ts
```

## Usage Examples

### Submit a Bid

```clarity
(contract-call? .procurement-manager submit-bid 
    u1          ;; procurement-request-id
    u1000000    ;; bid-amount (in microSTX)
    "Technical proposal details")
```

### Evaluate Proposal

```clarity
(contract-call? .procurement-manager evaluate-bid
    u1          ;; bid-id
    u85         ;; score (0-100)
    "Excellent technical approach")
```

### Award Contract

```clarity
(contract-call? .procurement-manager award-contract
    u1          ;; procurement-request-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; winning-vendor
    u1000000    ;; contract-value
    u5)         ;; number-of-milestones
```

### Process Milestone Payment

```clarity
(contract-call? .procurement-manager process-milestone-payment
    u1          ;; contract-id
    u1)         ;; milestone-number
```

## Security Features

- **Role-Based Access**: Only authorized personnel can perform administrative actions
- **Immutable Records**: All procurement activities permanently recorded on blockchain
- **Multi-Signature Support**: Critical operations require multiple approvals
- **Audit Trail**: Complete history of all transactions and state changes
- **Vendor Verification**: Ensures only registered and qualified vendors can bid

## Compliance

The system is designed to support compliance with government procurement regulations:
- Federal Acquisition Regulation (FAR) compatible
- Transparent evaluation criteria
- Equal opportunity for all qualified vendors
- Complete documentation for audit purposes

## Governance

Contract management is governed by designated administrators who can:
- Create new procurement requests
- Designate evaluators
- Approve contract awards
- Release milestone payments
- Update vendor status

## Development Roadmap

- [x] Core bid management functionality
- [x] Contract award mechanism
- [x] Milestone payment processing
- [ ] Integration with government payment systems
- [ ] Advanced analytics dashboard
- [ ] Vendor performance prediction models
- [ ] Multi-jurisdiction support

## Contributing

This is a government procurement system. Contributions should follow strict security and compliance guidelines. Please contact the system administrators for contribution guidelines.

## License

Government Use Only - Proprietary

## Support

For technical support or questions:
- Email: procurement-support@agency.gov
- Documentation: https://docs.procurement-system.gov
- Issue Tracker: GitHub Issues

## Acknowledgments

Built with Clarity on the Stacks blockchain for transparent and efficient government procurement operations.
