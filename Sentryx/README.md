# Sentryx - Digital Asset Safe Management System

A Clarity smart contract for managing digital vaults with secure access control on the Stacks blockchain.

## Overview

The Sentryx smart contract provides a secure, decentralized system for managing digital assets through sealed/unsealed vault states with granular access control. Each vault has a custodian who can manage access privileges and transfer ownership, while maintaining a complete audit trail of all activities.

## Features

- **Vault Creation**: Create labeled vaults with automatic custody assignment
- **Seal/Unseal Operations**: Control vault access states
- **Access Control**: Grant granular privileges (seal/open permissions) to other users
- **Custodianship Transfer**: Transfer vault ownership to new custodians
- **Audit Trail**: Complete ledger of all vault activities
- **Permission Management**: Revoke access privileges as needed

## Core Concepts

### Vault States

- **Unsealed (Open)**: Default state when created, can be sealed by authorized users
- **Sealed (Closed)**: Locked state, can only be opened by authorized users

### Roles

- **Custodian**: The owner of a vault with full control over access privileges and settings
- **Authorized User**: A principal granted specific permissions (seal and/or open) by the custodian

## Contract Structure

### Data Storage

#### Vaults Map
Stores core vault information:
- `custodian`: Principal who owns the vault
- `label`: Human-readable name (max 50 ASCII characters)
- `is-sealed`: Current sealed/unsealed state
- `established-at`: Block height when created
- `last-accessed`: Block height of last activity

#### Access Privileges Map
Tracks user permissions per vault:
- `can-seal`: Permission to seal the vault
- `can-open`: Permission to open the vault
- `authorized-at`: Block height when privilege granted
- `authorized-by`: Principal who authorized access

#### Vault Ledger
Complete activity log for audit purposes:
- `activity`: Type of activity performed
- `performer`: Principal who performed the action
- `timestamp`: Block height of the activity

## Functions

### Read-Only Functions

#### `get-vault (vault-id uint)`
Returns all vault data for a given vault ID.

**Returns**: `(optional vault-data)`

#### `get-vault-status (vault-id uint)`
Returns the sealed/unsealed status of a vault.

**Returns**: `(response bool uint)`

#### `get-access-privilege (vault-id uint) (user principal)`
Returns access privileges for a specific user and vault.

**Returns**: `(optional privilege-data)`

#### `get-vault-counter ()`
Returns the total number of vaults created.

**Returns**: `(response uint uint)`

#### `is-vault-custodian (vault-id uint) (user principal)`
Checks if a user is the custodian of a vault.

**Returns**: `(response bool uint)`

#### `can-user-seal (vault-id uint) (user principal)`
Checks if a user has permission to seal a vault (custodian or granted privilege).

**Returns**: `(response bool uint)`

#### `can-user-open (vault-id uint) (user principal)`
Checks if a user has permission to open a vault (custodian or granted privilege).

**Returns**: `(response bool uint)`

#### `get-vault-ledger-entry (vault-id uint) (sequence uint)`
Returns a specific ledger entry for a vault.

**Returns**: `(optional ledger-entry)`

#### `get-vault-ledger-count (vault-id uint)`
Returns the total number of ledger entries for a vault.

**Returns**: `(response uint uint)`

### Public Functions

#### `create-vault (label (string-ascii 50))`
Creates a new vault with the caller as custodian.

**Parameters**:
- `label`: Human-readable name for the vault

**Returns**: `(response uint uint)` - The new vault ID

**Example**:
```clarity
(contract-call? .vault create-vault "My Important Assets")
```

#### `seal-vault (vault-id uint)`
Seals an unsealed vault (requires seal permission).

**Parameters**:
- `vault-id`: ID of the vault to seal

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found`: Vault doesn't exist
- `err-unauthorized`: User lacks seal permission
- `err-vault-sealed`: Vault already sealed

#### `open-vault (vault-id uint)`
Opens a sealed vault (requires open permission).

**Parameters**:
- `vault-id`: ID of the vault to open

**Returns**: `(response bool uint)`

**Errors**:
- `err-not-found`: Vault doesn't exist
- `err-unauthorized`: User lacks open permission
- `err-vault-opened`: Vault already open

#### `authorize-access (vault-id uint) (user principal) (can-seal bool) (can-open bool)`
Grants access privileges to a user (custodian only).

**Parameters**:
- `vault-id`: ID of the vault
- `user`: Principal to grant access
- `can-seal`: Whether user can seal
- `can-open`: Whether user can open

**Returns**: `(response bool uint)`

**Example**:
```clarity
(contract-call? .vault authorize-access u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM true true)
```

#### `revoke-privilege (vault-id uint) (user principal)`
Revokes all access privileges from a user (custodian only).

**Parameters**:
- `vault-id`: ID of the vault
- `user`: Principal to revoke access from

**Returns**: `(response bool uint)`

**Errors**:
- `err-owner-only`: Caller is not custodian
- `err-not-found`: User has no privileges to revoke

#### `transfer-custodianship (vault-id uint) (new-custodian principal)`
Transfers vault ownership to a new custodian.

**Parameters**:
- `vault-id`: ID of the vault
- `new-custodian`: Principal to become new custodian

**Returns**: `(response bool uint)`

**Errors**:
- `err-owner-only`: Caller is not current custodian

#### `update-vault-label (vault-id uint) (new-label (string-ascii 50))`
Updates the vault's label (custodian only).

**Parameters**:
- `vault-id`: ID of the vault
- `new-label`: New label text

**Returns**: `(response bool uint)`

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Action requires custodian privileges |
| u101 | `err-not-found` | Vault or privilege not found |
| u102 | `err-unauthorized` | User lacks required permission |
| u103 | `err-already-exists` | Resource already exists |
| u104 | `err-vault-sealed` | Cannot seal an already sealed vault |
| u105 | `err-vault-opened` | Cannot open an already opened vault |
| u106 | `err-invalid-time` | Invalid timestamp provided |
| u999 | - | Ledger recording error |

## Usage Examples

### Creating and Managing a Vault

```clarity
;; Create a new vault
(contract-call? .vault create-vault "Personal Documents")
;; Returns: (ok u1)

;; Check vault status
(contract-call? .vault get-vault-status u1)
;; Returns: (ok false) - unsealed by default

;; Seal the vault
(contract-call? .vault seal-vault u1)
;; Returns: (ok true)
```

### Managing Access

```clarity
;; Grant full access to another user
(contract-call? .vault authorize-access 
    u1 
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM 
    true  ;; can seal
    true) ;; can open

;; Grant only seal permission
(contract-call? .vault authorize-access 
    u1 
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG 
    true  ;; can seal
    false) ;; cannot open

;; Revoke all privileges
(contract-call? .vault revoke-privilege 
    u1 
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Auditing Activity

```clarity
;; Get total number of activities
(contract-call? .vault get-vault-ledger-count u1)
;; Returns: (ok u4)

;; Get specific activity
(contract-call? .vault get-vault-ledger-entry u1 u0)
;; Returns: (some {activity: "created", performer: ..., timestamp: ...})
```

## Activity Types Logged

- `created`: Vault creation
- `sealed`: Vault sealed
- `opened`: Vault opened
- `access-authorized`: Access privileges granted
- `access-revoked`: Access privileges revoked
- `custodian-transfer`: Custodianship transferred
- `label-updated`: Vault label updated

## Security Considerations

1. **Custodian Control**: Only the custodian can manage access privileges and transfer ownership
2. **Permission Checks**: All seal/open operations verify user permissions before execution
3. **State Validation**: Cannot seal an already sealed vault or open an already opened vault
4. **Audit Trail**: All operations are logged with performer and timestamp
5. **Immutable History**: Ledger entries cannot be modified or deleted

## Best Practices

1. **Label Vaults Clearly**: Use descriptive labels to identify vault purposes
2. **Minimize Privileges**: Grant only necessary permissions (seal or open, not always both)
3. **Regular Audits**: Review ledger entries periodically for unexpected activities
4. **Custodianship Transfers**: Carefully verify recipient address before transferring ownership
5. **Revoke Unused Access**: Remove privileges when users no longer need access

## Testing

Test scenarios should cover:

- Vault creation and retrieval
- Seal/unseal operations with proper permissions
- Permission grants and revocations
- Custodianship transfers
- Error handling for unauthorized actions
- Ledger entry recording and retrieval
- Edge cases (sealing sealed vaults, etc.)