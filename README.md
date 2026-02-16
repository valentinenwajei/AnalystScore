# AnalystScore

A decentralized reputation system for security vulnerability analysts built on the Stacks blockchain. AnalystScore tracks finding accuracy, responsible disclosure compliance, and bounty quality through a multi-judge verification mechanism.

## Overview

AnalystScore provides a transparent and verifiable reputation system for security researchers and vulnerability analysts. The contract enables analysts to build credibility through verified findings and bounties while maintaining accountability through multi-judge consensus verification.

## Features

- **Analyst Registration**: Security researchers can register and build their reputation profile
- **Finding Submission**: Submit security vulnerabilities with severity ratings and descriptions
- **Multi-Judge Verification**: Requires minimum 3 judge verifications for findings and bounties
- **Reputation Scoring**: Automated calculation based on accuracy rate, disclosure compliance, and bounty quality
- **Bounty Tracking**: Link bounty claims to verified findings with quality ratings
- **Judge Authorization**: Contract owner can authorize trusted judges to verify submissions
- **Disclosure Compliance**: Track and penalize irresponsible disclosure practices
- **Transparent History**: All verifications and ratings are permanently recorded on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Minimum Verifications**: 3 judges required for full verification
- **Quality Rating Scale**: 1-100 for bounty quality assessment

### Reputation Score Calculation

The reputation score is calculated using the following formula:

```
accuracy_rate = (accurate_findings / total_findings) * 100 * 0.4
disclosure_penalty = disclosure_violations * 5
bounty_score = bounty_quality_score / 2
reputation_score = max(0, accuracy_rate - disclosure_penalty + bounty_score)
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) 1.0 or higher
- [Node.js](https://nodejs.org/) 16.0 or higher (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd AnalystScore
```

2. Navigate to the contract directory:
```bash
cd AnalystScore_contract
```

3. Check the contract:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### For Analysts

#### Register as an Analyst

```clarity
(contract-call? .AnalystScore register-analyst)
```

#### Submit a Security Finding

```clarity
(contract-call? .AnalystScore submit-finding
    "Critical"
    u"Buffer overflow in authentication module allowing arbitrary code execution")
```

#### Submit a Bounty Claim

```clarity
(contract-call? .AnalystScore submit-bounty u1 u5000)
;; Finding ID: 1, Amount: 5000 microSTX
```

#### Check Your Profile

```clarity
(contract-call? .AnalystScore get-analyst tx-sender)
```

### For Contract Owner

#### Authorize a Judge

```clarity
(contract-call? .AnalystScore authorize-judge 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM true)
```

#### Revoke Judge Authorization

```clarity
(contract-call? .AnalystScore authorize-judge 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM false)
```

### For Judges

#### Verify a Finding

```clarity
(contract-call? .AnalystScore verify-finding
    u1      ;; finding-id
    true    ;; accurate
    true)   ;; responsible-disclosure
```

#### Verify a Bounty

```clarity
(contract-call? .AnalystScore verify-bounty
    u1     ;; bounty-id
    u85)   ;; quality-rating (1-100)
```

#### Check Judge Status

```clarity
(contract-call? .AnalystScore is-judge tx-sender)
```

## Contract Functions Documentation

### Public Functions

#### register-analyst

Registers the caller as a new analyst in the system.

**Parameters**: None

**Returns**: `(ok true)` on success

**Errors**:
- `err-already-exists (u102)`: Analyst already registered

---

#### authorize-judge

Authorizes or revokes judge status for a principal. Only callable by contract owner.

**Parameters**:
- `judge` (principal): Address to authorize/revoke
- `authorized` (bool): true to authorize, false to revoke

**Returns**: `(ok true)` on success

**Errors**:
- `err-owner-only (u100)`: Caller is not contract owner

---

#### submit-finding

Submit a security vulnerability finding for verification.

**Parameters**:
- `severity` (string-ascii 20): Severity level (e.g., "Critical", "High", "Medium", "Low")
- `description` (string-utf8 500): Detailed description of the vulnerability

**Returns**: `(ok finding-id)` with the new finding ID

**Errors**:
- `err-not-found (u101)`: Analyst not registered

---

#### verify-finding

Judge verification of a submitted finding. Requires 3 verifications for full verification.

**Parameters**:
- `finding-id` (uint): ID of the finding to verify
- `accurate` (bool): Whether the finding is accurate
- `responsible-disclosure` (bool): Whether disclosure was responsible

**Returns**: `(ok true)` if fully verified, `(ok false)` if more verifications needed

**Errors**:
- `err-not-judge (u107)`: Caller is not a registered judge
- `err-unauthorized (u103)`: Judge not authorized
- `err-not-found (u101)`: Finding or analyst not found
- `err-already-verified (u105)`: Judge already verified this finding

---

#### submit-bounty

Submit a bounty claim for a verified finding.

**Parameters**:
- `finding-id` (uint): ID of the associated finding
- `amount` (uint): Bounty amount in microSTX

**Returns**: `(ok bounty-id)` with the new bounty ID

**Errors**:
- `err-not-found (u101)`: Analyst or finding not found
- `err-unauthorized (u103)`: Caller is not the finding's analyst
- `err-insufficient-verifications (u106)`: Finding not fully verified

---

#### verify-bounty

Judge verification of a bounty's quality. Requires 3 verifications for full verification.

**Parameters**:
- `bounty-id` (uint): ID of the bounty to verify
- `quality-rating` (uint): Quality score from 1-100

**Returns**: `(ok true)` if fully verified, `(ok false)` if more verifications needed

**Errors**:
- `err-not-judge (u107)`: Caller is not a registered judge
- `err-unauthorized (u103)`: Judge not authorized
- `err-not-found (u101)`: Bounty or analyst not found
- `err-invalid-score (u104)`: Quality rating exceeds 100
- `err-already-verified (u105)`: Judge already verified this bounty

---

### Read-Only Functions

#### get-analyst

Retrieve analyst profile information.

**Parameters**:
- `analyst` (principal): Address of the analyst

**Returns**: `(ok (some {...}))` with analyst data or `(ok none)` if not found

---

#### get-finding

Retrieve finding details.

**Parameters**:
- `finding-id` (uint): ID of the finding

**Returns**: `(ok (some {...}))` with finding data or `(ok none)` if not found

---

#### get-bounty

Retrieve bounty details.

**Parameters**:
- `bounty-id` (uint): ID of the bounty

**Returns**: `(ok (some {...}))` with bounty data or `(ok none)` if not found

---

#### is-judge

Check if an address is an authorized judge.

**Parameters**:
- `address` (principal): Address to check

**Returns**: `(ok true)` if authorized judge, `(ok false)` otherwise

---

#### get-judge

Retrieve judge information.

**Parameters**:
- `judge` (principal): Address of the judge

**Returns**: `(ok (some {...}))` with judge data or `(ok none)` if not found

---

#### has-judge-verified-finding

Check if a specific judge has verified a finding.

**Parameters**:
- `finding-id` (uint): ID of the finding
- `judge` (principal): Address of the judge

**Returns**: `(ok true)` if verified, `(ok false)` otherwise

---

#### has-judge-verified-bounty

Check if a specific judge has verified a bounty.

**Parameters**:
- `bounty-id` (uint): ID of the bounty
- `judge` (principal): Address of the judge

**Returns**: `(ok true)` if verified, `(ok false)` otherwise

## Data Structures

### Analyst Profile

```clarity
{
    total-findings: uint,
    accurate-findings: uint,
    disclosure-violations: uint,
    total-bounties: uint,
    bounty-quality-score: uint,
    reputation-score: uint,
    registered-at: uint
}
```

### Finding

```clarity
{
    analyst: principal,
    severity: (string-ascii 20),
    description: (string-utf8 500),
    verified: bool,
    accurate: bool,
    responsible-disclosure: bool,
    verification-count: uint,
    submitted-at: uint,
    verified-at: uint
}
```

### Bounty

```clarity
{
    analyst: principal,
    finding-id: uint,
    amount: uint,
    quality-rating: uint,
    verified: bool,
    verification-count: uint,
    submitted-at: uint
}
```

### Judge

```clarity
{
    authorized: bool,
    total-verifications: uint,
    authorized-at: uint
}
```

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .AnalystScore register-analyst)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p testnet
```

3. Verify deployment:
```bash
clarinet deployments check -p testnet
```

### Mainnet Deployment

1. Configure your mainnet settings in `settings/Mainnet.toml`

2. Review and test thoroughly before deploying:
```bash
clarinet check
clarinet test
```

3. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

4. Authorize initial judges:
```clarity
(contract-call? .AnalystScore authorize-judge '<judge-address> true)
```

## Security Considerations

### Multi-Judge Verification

The contract requires a minimum of 3 independent judge verifications before findings and bounties are considered fully verified. This prevents single-point manipulation and ensures consensus.

### Reputation Penalties

- Each disclosure violation incurs a 5-point penalty on the reputation score
- Inaccurate findings reduce the overall accuracy rate
- Reputation scores cannot go below 0

### Access Control

- Only the contract owner can authorize or revoke judges
- Only registered analysts can submit findings
- Only authorized judges can verify findings and bounties
- Judges cannot verify the same finding or bounty twice

### Immutability

Once deployed, the contract logic cannot be changed. All verifications and ratings are permanently recorded on the blockchain.

### Best Practices

1. **Judge Selection**: Choose judges with proven security expertise and diverse backgrounds
2. **Disclosure Guidelines**: Establish clear responsible disclosure timelines and procedures
3. **Quality Standards**: Define objective criteria for bounty quality ratings
4. **Regular Audits**: Monitor judge voting patterns for collusion or bias
5. **Dispute Resolution**: Implement off-chain processes for handling contested verifications

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Caller is not the contract owner |
| u101 | err-not-found | Requested entity not found |
| u102 | err-already-exists | Entity already exists |
| u103 | err-unauthorized | Caller not authorized for this action |
| u104 | err-invalid-score | Score exceeds valid range |
| u105 | err-already-verified | Already verified by this judge |
| u106 | err-insufficient-verifications | Not enough verifications |
| u107 | err-not-judge | Caller is not a registered judge |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet test`
5. Submit a pull request with a clear description

## License

This project is open source. Please check the LICENSE file for details.

## Contact and Support

For questions, issues, or feature requests, please open an issue on the project repository.

---

**Note**: This contract handles reputation and verification data only. Actual bounty payments should be handled through separate payment contracts or off-chain processes with appropriate escrow mechanisms.
