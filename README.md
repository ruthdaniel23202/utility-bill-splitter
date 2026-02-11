
## Overview

The Utility Bill Splitter eliminates disputes and manual calculations by establishing transparent, immutable payment arrangements between property owners and occupants. Each billing cycle, the contract automatically determines each party's share based on their agreement terms and processes the payments.

## Core Features

- **Property Registration**: Landlords register properties with unique identifiers and set base parameters
- **Tenant Enrollment**: Tenants join properties with defined split percentages
- **Bill Submission**: Authorized parties submit monthly utility bills (electricity, water, gas, internet)
- **Automatic Calculation**: Contract computes each party's share based on predefined ratios
- **Payment Processing**: Deducts amounts from tenant balances and credits landlord accounts
- **Balance Management**: Tenants deposit funds; landlords withdraw collected payments
- **Payment History**: Maintains complete records of all transactions and bill splits
- **Dispute Prevention**: Transparent calculations reduce conflicts over utility costs

## How It Works

1. Landlord creates a property record with basic information
2. Tenant joins the property with agreed-upon split percentage (e.g., 50/50, 60/40)
3. Each month, landlord or authorized party submits actual utility bills
4. Contract calculates tenant and landlord portions automatically
5. System deducts tenant's share from their deposited balance
6. Landlord can withdraw accumulated funds at any time
7. All parties can view complete payment history

## Use Cases

- **Shared Housing**: Multiple tenants splitting utilities fairly
- **Commercial Leases**: Business tenants paying proportional utility costs  
- **Multi-Unit Buildings**: Different apartments with different split arrangements
- **Subletting Scenarios**: Primary tenant and subtenant cost sharing

## Technical Details

- Built with Clarity smart contract language
- Deployed on Stacks blockchain
- Uses STX tokens for all transactions
- Immutable payment records
- No external dependencies or trait imports

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Basic understanding of Clarity and Stacks blockchain

### Installation

```bash
clarinet check
clarinet test
```

### Configuration

Edit `Clarinet.toml` to adjust network settings and deployment parameters.

## Contract Functions

### Administrative
- `register-property`: Create new property record
- `add-tenant-to-property`: Enroll tenant with split percentage

### Financial Operations
- `deposit-funds`: Tenant adds balance for future bills
- `submit-utility-bill`: Record new monthly utility charges
- `process-payment`: Execute automatic bill split and deduction
- `withdraw-funds`: Landlord retrieves collected payments

### Read-Only Queries
- `get-property-details`: View property configuration
- `get-tenant-info`: Check tenant balance and status
- `get-payment-history`: Retrieve transaction records
- `get-balance`: Check account balances

## Security Features

- Owner-only property registration
- Authorization checks on all sensitive operations
- Balance validation before processing payments
- Immutable transaction logging
- Protection against double-payment scenarios

## License

MIT License - Free to use and modify

## Support

For questions or issues, refer to the Clarity documentation or Stacks community resources.
