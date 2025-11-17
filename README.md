
A blockchain-based platform that democratizes investments in renewable energy infrastructure by enabling fractional ownership of wind and solar projects through tokenized bonds.

## Overview

This smart contract system allows everyday investors to participate in clean energy development through micro-investments. Project developers can raise capital for wind farms, solar installations, and other renewable energy ventures by issuing tokenized bonds that represent debt obligations with scheduled returns.

## Core Features

### Bond Issuance
- Energy project developers create bond offerings with specific terms
- Each bond has a defined maturity period, interest rate, and total capital goal
- Projects include metadata about energy type (wind/solar), location, and capacity
- Minimum and maximum investment thresholds control participation

### Fractional Investment
- Investors purchase bond tokens in small denominations
- Each token represents a proportional claim on principal and interest
- Real-time tracking of investment positions and accumulated returns
- Transparent ownership records on the blockchain

### Interest Distribution
- Automated interest payments calculated based on bond terms
- Project owners can distribute earnings to all bondholders proportionally
- Investors can claim accumulated interest at any time
- Interest accrues continuously based on investment duration

### Bond Redemption
- Bonds mature after specified time periods
- Investors redeem bonds to receive principal plus final interest
- Projects must have sufficient funds before redemption occurs
- Completed projects are marked as closed after full repayment

### Project Lifecycle Management
- Track project status from funding to completion
- Monitor capital raised versus funding goals
- Close projects after successful bond redemption
- Historical records of all renewable energy financing

## Technical Architecture

Built entirely in Clarity smart contract language for the Stacks blockchain. The contract manages:
- Bond metadata and terms
- Investor balances and ownership records
- Interest calculation and distribution logic
- Principal repayment mechanics
- Project status and lifecycle tracking

## Use Cases

- **Community Solar Gardens**: Local residents invest in neighborhood solar installations
- **Offshore Wind Farms**: Distributed funding for large-scale wind energy projects
- **Developing Markets**: Enable renewable energy access in regions lacking traditional financing
- **Green Portfolios**: Retail investors build diversified clean energy bond portfolios
- **Corporate Sustainability**: Businesses directly fund renewable projects aligned with ESG goals

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Setup
```bash
clarinet check
clarinet test
```

### Deployment
Deploy to testnet or mainnet using Clarinet deployment plans.

## Contract Functions

### For Project Developers
- `create-bond`: Launch new renewable energy bond offering
- `distribute-interest`: Pay interest to bondholders from project revenues
- `repay-principal`: Return invested capital to enable bond redemption

### For Investors
- `invest`: Purchase bond tokens in a project
- `claim-interest`: Withdraw accumulated interest earnings
- `redeem-bond`: Exchange matured bonds for principal repayment

### Read-Only Queries
- `get-bond-info`: Retrieve project details and terms
- `get-investor-balance`: Check token holdings in specific bond
- `get-claimable-interest`: View available interest for withdrawal
- `get-bond-status`: Monitor project lifecycle stage

## Security Considerations

- Only bond issuers can distribute interest or repay principal
- Investors can only redeem after bond maturity date
- Interest distribution requires sufficient contract balance
- All state changes are atomic and verifiable on-chain

## License

MIT License
