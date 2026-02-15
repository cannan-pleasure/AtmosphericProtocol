# AtmosphericProtocol

Atmospheric-focused voting platform for ecological initiative prioritization with immutable impact assessment oracles and transparent capital distribution mechanisms.

## Overview

AtmosphericProtocol is a decentralized governance platform built on the Stacks blockchain that enables communities to propose, vote on, and fund ecological initiatives. The platform features an immutable impact assessment system through authorized oracles and transparent capital distribution tied to milestone completion.

## Features

- **Proposal Creation**: Submit ecological initiatives with funding requirements and detailed descriptions
- **Democratic Voting**: Community-driven decision making with configurable quorum requirements
- **Impact Assessment Oracles**: Authorized assessors submit immutable environmental impact data including:
  - Carbon offset measurements (CO2 reduction in tons)
  - Biodiversity scoring (0-100 scale)
  - Air quality index tracking (0-500 scale)
- **Transparent Capital Distribution**: Milestone-based fund disbursement for approved proposals
- **Funding Pool Management**: Community members can contribute to a shared funding pool
- **Oracle Authorization**: Contract owner can authorize and revoke impact assessment verifiers
- **Configurable Governance**: Adjustable voting periods and quorum thresholds

## Technical Specifications

### Blockchain
- **Platform**: Stacks Blockchain
- **Language**: Clarity
- **Clarity Version**: 3
- **Epoch**: Latest

### Key Parameters

| Parameter | Default Value | Description |
|-----------|--------------|-------------|
| Voting Period | 1440 blocks | Approximately 10 days |
| Minimum Quorum | 100 votes | Minimum votes required for proposal validity |
| Default Milestones | 5 | Number of disbursement milestones per proposal |
| Vote Weight | 1 | Each voter's weight (extensible for weighted voting) |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Resource not found |
| u102 | err-already-voted | Voter has already cast their vote |
| u103 | err-voting-closed | Voting period is not active |
| u104 | err-insufficient-funds | Insufficient funds in pool |
| u105 | err-unauthorized | Unauthorized access attempt |
| u106 | err-invalid-amount | Invalid amount specified |
| u107 | err-already-executed | Proposal already executed |
| u108 | err-not-approved | Proposal not approved |
| u109 | err-oracle-exists | Oracle verifier already exists |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/docs/command-line-interface) - For deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd AtmosphericProtocol
```

2. Navigate to the contract directory:
```bash
cd AtmosphericProtocol_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Creating a Proposal

```clarity
(contract-call? .AtmosphericProtocol create-proposal
    "Urban Reforestation Initiative"
    u"Plant 10,000 native trees in urban areas to improve air quality and biodiversity"
    u50000000000) ;; 50,000 STX in microSTX
```

### Voting on a Proposal

```clarity
;; Vote in favor
(contract-call? .AtmosphericProtocol vote-on-proposal u0 true)

;; Vote against
(contract-call? .AtmosphericProtocol vote-on-proposal u0 false)
```

### Contributing to Funding Pool

```clarity
(contract-call? .AtmosphericProtocol contribute-to-pool u10000000000) ;; 10,000 STX
```

### Submitting Impact Assessment (Authorized Oracles Only)

```clarity
(contract-call? .AtmosphericProtocol submit-impact-assessment
    u0                    ;; proposal-id
    -50                   ;; carbon-offset (negative = reduction in tons)
    u85                   ;; biodiversity-score (0-100)
    u120                  ;; air-quality-index (0-500)
    "ipfs://Qm...")      ;; metadata-uri
```

### Finalizing a Proposal

```clarity
(contract-call? .AtmosphericProtocol finalize-proposal u0)
```

### Querying Proposal Information

```clarity
;; Get proposal details
(contract-call? .AtmosphericProtocol get-proposal u0)

;; Get voting results
(contract-call? .AtmosphericProtocol get-voting-results u0)

;; Check if proposal is active
(contract-call? .AtmosphericProtocol is-proposal-active u0)
```

## Contract Functions Documentation

### Public Functions

#### Proposal Management

**create-proposal**
```clarity
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (funding-requested uint))
```
Creates a new ecological initiative proposal. Returns the proposal ID upon success.

**vote-on-proposal**
```clarity
(define-public (vote-on-proposal
    (proposal-id uint)
    (vote-for bool))
```
Allows users to vote on active proposals. Each address can vote only once per proposal.

**finalize-proposal**
```clarity
(define-public (finalize-proposal (proposal-id uint))
```
Finalizes a proposal after the voting period ends. Determines approval based on quorum and vote majority.

#### Impact Assessment

**submit-impact-assessment**
```clarity
(define-public (submit-impact-assessment
    (proposal-id uint)
    (carbon-offset int)
    (biodiversity-score uint)
    (air-quality-index uint)
    (metadata-uri (string-ascii 200)))
```
Authorized oracles submit immutable environmental impact assessments. Once submitted, assessments cannot be modified.

#### Fund Management

**contribute-to-pool**
```clarity
(define-public (contribute-to-pool (amount uint))
```
Allows anyone to contribute STX to the community funding pool.

**disburse-milestone**
```clarity
(define-public (disburse-milestone (proposal-id uint))
```
Contract owner disburses funds for completed milestones of approved proposals.

#### Administrative Functions

**authorize-oracle-verifier**
```clarity
(define-public (authorize-oracle-verifier (assessor principal))
```
Contract owner authorizes an address to submit impact assessments.

**revoke-oracle-verifier**
```clarity
(define-public (revoke-oracle-verifier (assessor principal))
```
Contract owner revokes oracle authorization from an address.

**set-voting-period**
```clarity
(define-public (set-voting-period (new-period uint))
```
Updates the voting period duration (in blocks).

**set-min-quorum**
```clarity
(define-public (set-min-quorum (new-quorum uint))
```
Updates the minimum quorum requirement for proposal validity.

### Read-Only Functions

- `get-proposal` - Retrieve proposal details
- `get-vote` - Get specific vote information
- `get-impact-assessment` - Retrieve oracle assessment data
- `get-distribution` - Get fund distribution details
- `is-oracle-authorized` - Check if address is authorized oracle
- `get-total-pool` - Query total funding pool balance
- `get-voting-period` - Get current voting period setting
- `get-min-quorum` - Get minimum quorum requirement
- `get-proposal-count` - Get total number of proposals
- `get-oracle-count` - Get total number of assessments
- `is-proposal-active` - Check if proposal is in active voting period
- `get-voting-results` - Get comprehensive voting results for a proposal

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Update `settings/Mainnet.toml` with production configuration

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify contract deployment:
```bash
stx get contract-info <contract-address> AtmosphericProtocol
```

## Post-Deployment Configuration

After deployment, the contract owner should:

1. Set appropriate voting period for your use case:
```clarity
(contract-call? .AtmosphericProtocol set-voting-period u2880) ;; ~20 days
```

2. Configure minimum quorum based on expected participation:
```clarity
(contract-call? .AtmosphericProtocol set-min-quorum u500)
```

3. Authorize initial oracle verifiers:
```clarity
(contract-call? .AtmosphericProtocol authorize-oracle-verifier 'SP2...)
```

4. Seed the funding pool (optional):
```clarity
(contract-call? .AtmosphericProtocol contribute-to-pool u100000000000)
```

## Security Notes

### Access Control

- **Contract Owner**: The deployer address has exclusive rights to:
  - Authorize and revoke oracle verifiers
  - Disburse milestone funds
  - Update voting parameters
- **Oracle Verifiers**: Only authorized addresses can submit impact assessments
- **Public Functions**: Proposal creation, voting, and pool contributions are open to all users

### Best Practices

1. **Oracle Management**: Carefully vet oracle verifiers before authorization. Consider their credentials and track record in environmental assessment.

2. **Immutable Assessments**: Impact assessments cannot be modified after submission. Ensure accuracy before submitting.

3. **Voting Period**: Set voting periods appropriate to your community size and engagement patterns. Default is ~10 days (1440 blocks).

4. **Quorum Settings**: Adjust minimum quorum to prevent low-participation proposals from passing while ensuring achievable thresholds.

5. **Fund Security**: The contract holds STX in the funding pool. Only approved proposals with completed milestones can receive disbursements.

6. **Milestone Verification**: The contract owner is responsible for verifying milestone completion before disbursement. Consider implementing multi-sig or DAO governance for production use.

### Known Limitations

- **Vote Weight**: Currently implements one-address-one-vote. The contract is designed to be extensible to weighted voting systems.
- **Milestone Verification**: Manual verification by contract owner. Could be enhanced with automated verification or DAO governance.
- **Oracle Disputes**: No built-in dispute resolution mechanism for impact assessments. Consider implementing an appeals process.
- **Pool Governance**: Contract owner controls disbursements. For decentralization, consider implementing DAO-based disbursement approval.

### Audit Recommendations

Before production deployment:

1. Conduct thorough security audit of the smart contract
2. Implement comprehensive test coverage
3. Perform economic modeling of funding mechanisms
4. Test oracle authorization and assessment workflows
5. Validate voting and quorum calculations under various scenarios
6. Consider implementing emergency pause functionality
7. Add multi-signature requirements for critical operations

## Contributing

Contributions are welcome. Please ensure:

- All code follows Clarity best practices
- New features include appropriate tests
- Documentation is updated accordingly
- Security implications are considered and documented

## License

[Specify your license here]

## Support

For issues, questions, or contributions, please [specify contact method or issue tracker].

## Acknowledgments

Built on the Stacks blockchain for transparent, decentralized ecological governance.
