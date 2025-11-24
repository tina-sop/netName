# netName

A decentralized domain name ownership registry built on the Stacks blockchain. netName verifies and registers off-chain domain name ownership records on-chain, securing digital assets and facilitating decentralized resolution services.

## Overview

netName provides a comprehensive smart contract solution for managing domain names on the Stacks blockchain. It enables users to register, transfer, and manage domain names with features including expiration tracking, subdomain management, and custom resolution records.

## Features

- **Domain Registration**: Register domain names with customizable expiration periods
- **Ownership Management**: Transfer domain ownership with operator delegation support
- **Domain Renewal**: Extend domain registration before or after expiration
- **Resolution Records**: Set custom resolution data (IP addresses, content hashes, etc.)
- **Subdomain Support**: Create and manage subdomains under parent domains
- **Metadata Storage**: Attach metadata URIs to domain records
- **Custom Resolvers**: Specify custom resolver contracts for advanced use cases
- **Operator Delegation**: Approve trusted operators to manage domains on your behalf
- **Expiration Tracking**: Automatic domain expiration and availability checking
- **Fee Management**: Configurable registration fees with contract owner controls

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Clarity Version**: 3
- **Default Registration Fee**: 1,000,000 microSTX (1 STX)
- **Maximum Domain Name Length**: 64 ASCII characters
- **Maximum Target/URI Length**: 256 ASCII characters
- **Maximum Record Type Length**: 10 ASCII characters

### Data Structures

**Domain Registry**
```clarity
{
  owner: principal,
  registered-at: uint,
  expires-at: uint,
  resolver: (optional principal),
  metadata-uri: (optional (string-ascii 256))
}
```

**Domain Resolution**
```clarity
{
  target: (string-ascii 256),
  record-type: (string-ascii 10)
}
```

**Subdomain Registry**
```clarity
{
  owner: principal,
  target: (string-ascii 256)
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (optional, for additional tooling)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd netName
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Other platforms - see https://github.com/hirosystems/clarinet
```

3. Navigate to the contract directory:
```bash
cd netName_contract
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register a Domain

Register a new domain name for a specified duration (in blocks):

```clarity
(contract-call? .netName register-domain "mywebsite" u52560)
```

This registers "mywebsite" for approximately 1 year (52,560 blocks).

### Set Resolution Record

Configure where your domain resolves to:

```clarity
(contract-call? .netName set-resolution "mywebsite" "192.168.1.1" "A")
```

Supported record types: A, AAAA, CNAME, TXT, or custom types.

### Transfer Domain

Transfer domain ownership to another principal:

```clarity
(contract-call? .netName transfer-domain "mywebsite" 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Renew Domain

Extend your domain registration:

```clarity
(contract-call? .netName renew-domain "mywebsite" u52560)
```

### Register Subdomain

Create a subdomain under a parent domain you own:

```clarity
(contract-call? .netName register-subdomain "mywebsite" "blog" "192.168.1.2")
```

### Approve Operator

Delegate domain management to a trusted operator:

```clarity
(contract-call? .netName approve-operator 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 "mywebsite" true)
```

### Check Domain Availability

Query if a domain is available for registration:

```clarity
(contract-call? .netName is-domain-available "mywebsite")
```

### Get Domain Information

Retrieve complete domain registration details:

```clarity
(contract-call? .netName get-domain-info "mywebsite")
```

## Contract Functions Documentation

### Public Functions

#### register-domain
```clarity
(define-public (register-domain (name (string-ascii 64)) (duration-blocks uint)))
```
Registers a new domain name for the specified duration. Requires payment of the registration fee.

**Parameters:**
- `name`: Domain name to register (1-64 ASCII characters)
- `duration-blocks`: Number of blocks until expiration

**Returns:** `(ok bool)` on success

**Errors:**
- `err-invalid-name` (u104): Domain name is empty
- `err-already-registered` (u102): Domain is already registered and not expired
- `err-transfer-failed` (u106): Fee transfer failed

---

#### renew-domain
```clarity
(define-public (renew-domain (name (string-ascii 64)) (duration-blocks uint)))
```
Extends the expiration of an existing domain. Only callable by the domain owner.

**Parameters:**
- `name`: Domain name to renew
- `duration-blocks`: Additional blocks to add to expiration

**Returns:** `(ok bool)` on success

**Errors:**
- `err-not-found` (u101): Domain not registered
- `err-unauthorized` (u103): Caller is not the owner

---

#### transfer-domain
```clarity
(define-public (transfer-domain (name (string-ascii 64)) (new-owner principal)))
```
Transfers domain ownership to a new principal. Callable by owner or approved operator.

**Parameters:**
- `name`: Domain name to transfer
- `new-owner`: Principal to receive ownership

**Returns:** `(ok bool)` on success

**Errors:**
- `err-not-found` (u101): Domain not registered
- `err-unauthorized` (u103): Caller not authorized
- `err-expired` (u105): Domain has expired

---

#### set-resolution
```clarity
(define-public (set-resolution (name (string-ascii 64)) (target (string-ascii 256)) (record-type (string-ascii 10))))
```
Sets the resolution data for a domain (where it points to).

**Parameters:**
- `name`: Domain name
- `target`: Resolution target (IP, hash, URL, etc.)
- `record-type`: Type of record (A, AAAA, CNAME, TXT, etc.)

**Returns:** `(ok bool)` on success

**Errors:**
- `err-not-found` (u101): Domain not registered
- `err-unauthorized` (u103): Caller not authorized
- `err-expired` (u105): Domain has expired

---

#### set-metadata-uri
```clarity
(define-public (set-metadata-uri (name (string-ascii 64)) (uri (string-ascii 256))))
```
Associates a metadata URI with the domain. Only callable by owner.

**Parameters:**
- `name`: Domain name
- `uri`: Metadata URI (IPFS hash, HTTP URL, etc.)

**Returns:** `(ok bool)` on success

---

#### set-resolver
```clarity
(define-public (set-resolver (name (string-ascii 64)) (resolver principal)))
```
Sets a custom resolver contract for the domain. Only callable by owner.

**Parameters:**
- `name`: Domain name
- `resolver`: Principal of the resolver contract

**Returns:** `(ok bool)` on success

---

#### register-subdomain
```clarity
(define-public (register-subdomain (parent (string-ascii 64)) (subdomain (string-ascii 64)) (target (string-ascii 256))))
```
Creates a subdomain under a parent domain. Callable by parent domain owner or approved operator.

**Parameters:**
- `parent`: Parent domain name
- `subdomain`: Subdomain name
- `target`: Resolution target for the subdomain

**Returns:** `(ok bool)` on success

**Errors:**
- `err-not-found` (u101): Parent domain not registered
- `err-unauthorized` (u103): Caller not authorized
- `err-expired` (u105): Parent domain has expired

---

#### approve-operator
```clarity
(define-public (approve-operator (operator principal) (name (string-ascii 64)) (approved bool)))
```
Grants or revokes operator permissions for a domain. Only callable by owner.

**Parameters:**
- `operator`: Principal to approve/revoke
- `name`: Domain name
- `approved`: true to approve, false to revoke

**Returns:** `(ok bool)` on success

---

#### set-registration-fee
```clarity
(define-public (set-registration-fee (new-fee uint)))
```
Updates the registration fee. Only callable by contract owner.

**Parameters:**
- `new-fee`: New fee amount in microSTX

**Returns:** `(ok bool)` on success

**Errors:**
- `err-owner-only` (u100): Caller is not contract owner

---

#### withdraw-fees
```clarity
(define-public (withdraw-fees (amount uint) (recipient principal)))
```
Withdraws collected fees from the contract. Only callable by contract owner.

**Parameters:**
- `amount`: Amount to withdraw in microSTX
- `recipient`: Destination principal

**Returns:** `(ok bool)` on success

**Errors:**
- `err-owner-only` (u100): Caller is not contract owner

---

### Read-Only Functions

#### get-domain-info
```clarity
(define-read-only (get-domain-info (name (string-ascii 64))))
```
Returns complete registration information for a domain.

**Returns:** `(optional {...})` containing owner, registration time, expiration, resolver, and metadata URI

---

#### get-resolution
```clarity
(define-read-only (get-resolution (name (string-ascii 64))))
```
Returns the resolution record for a domain.

**Returns:** `(optional {...})` containing target and record-type

---

#### get-subdomain-info
```clarity
(define-read-only (get-subdomain-info (parent (string-ascii 64)) (subdomain (string-ascii 64))))
```
Returns information about a subdomain.

**Returns:** `(optional {...})` containing owner and target

---

#### is-domain-available
```clarity
(define-read-only (is-domain-available (name (string-ascii 64))))
```
Checks if a domain is available for registration.

**Returns:** `bool` - true if available or expired

---

#### is-domain-expired
```clarity
(define-read-only (is-domain-expired (name (string-ascii 64))))
```
Checks if a domain registration has expired.

**Returns:** `bool` - true if expired or not registered

---

#### get-registration-fee
```clarity
(define-read-only (get-registration-fee))
```
Returns the current registration fee.

**Returns:** `(ok uint)` - fee amount in microSTX

---

#### is-operator-approved
```clarity
(define-read-only (is-operator-approved (owner principal) (operator principal) (name (string-ascii 64))))
```
Checks if an operator is approved for a domain.

**Returns:** `bool` - true if approved

---

#### get-contract-owner
```clarity
(define-read-only (get-contract-owner))
```
Returns the contract owner principal.

**Returns:** `(ok principal)`

---

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
(contract-call? .netName get-registration-fee)
```

### Testnet Deployment

1. Configure your testnet account in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Configure your mainnet deployment settings

2. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully

4. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

## Security Notes

### Access Control

- **Domain Owner**: Full control over their domains including transfers, renewals, and configuration
- **Approved Operators**: Can transfer domains and set resolution records, but cannot renew or change ownership permanently
- **Contract Owner**: Can update registration fees and withdraw collected fees

### Important Considerations

1. **Expiration Handling**: Expired domains become available for re-registration by anyone. Monitor expiration dates and renew in advance.

2. **Operator Permissions**: Be cautious when approving operators. They can transfer your domain but cannot renew it.

3. **Non-Reversible Transfers**: Domain transfers are immediate and cannot be reversed. Verify recipient addresses carefully.

4. **Fee Requirements**: Always ensure sufficient STX balance to cover registration and renewal fees.

5. **Domain Name Validation**: Domain names must be non-empty and follow ASCII character constraints (max 64 characters).

6. **Resolution Data**: Resolution targets are stored as strings. Validate data format in your application layer.

7. **Subdomain Independence**: Subdomain ownership is separate from parent domain ownership. Transferring a parent domain does not transfer its subdomains.

8. **Contract Owner Privileges**: The contract owner (deployer) has special privileges to modify fees and withdraw funds. In production, consider using a multi-sig or DAO governance model.

### Best Practices

- Check domain availability before attempting registration
- Monitor domain expiration and set up renewal reminders
- Use metadata URIs for additional domain information and verification
- Implement proper error handling for all contract calls
- Test thoroughly on testnet before mainnet deployment
- Consider implementing a grace period for expired domains in your application layer
- Audit operator approvals regularly and revoke unused permissions

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-found | Domain not found in registry |
| u102 | err-already-registered | Domain already registered and not expired |
| u103 | err-unauthorized | Caller not authorized for this action |
| u104 | err-invalid-name | Domain name is invalid (empty) |
| u105 | err-expired | Domain registration has expired |
| u106 | err-transfer-failed | STX transfer failed |

## License

This project is provided as-is for educational and development purposes. Please review and modify according to your specific requirements and legal considerations.

## Contributing

Contributions are welcome. Please ensure all tests pass and code follows Clarity best practices before submitting pull requests.

## Support

For questions, issues, or feature requests, please open an issue in the project repository.
