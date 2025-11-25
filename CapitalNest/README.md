# CapitalNest - Structured Growth Ecosystem

A Clarity smart contract for the Stacks blockchain that enables incremental wealth accumulation through nest-based capital management with capacity-driven targets.

## Overview

CapitalNest provides an innovative ecosystem for systematic capital growth by allowing users to create personalized capital nests with defined capacity targets, track their maturity through incremental accumulation, and build financial reserves progressively. The protocol encourages disciplined capital stewardship while maintaining controlled disbursement capabilities.

## Features

### Core Functionality

- **Capital Nests**: Create customized nest structures with specific target capacities
- **Flexible Accumulation**: Add capital in increments of any amount according to your strategy
- **Real-time Maturity Tracking**: Monitor maturity percentage and capacity shortfall
- **Capital Disbursement System**: Access accumulated capital with a minimal disbursement penalty (default 1%)
- **Complete Activity Registry**: Full record of all accumulation, disbursements, and performance rewards

### Advanced Features

- **Dynamic Capacity Adjustment**: Modify capacity targets as financial strategies evolve
- **Nest State Control**: Enable or pause nests by toggling state
- **Performance Rewards**: Nest guardian can issue performance rewards to incentivize consistency
- **Comprehensive Metrics**: Track total accumulated, disbursed, and performance rewards earned
- **Auto-compound Mode**: Enable automatic compounding of rewards (configuration only)

## Contract Architecture

### Data Maps

1. **capital-nests**: Stores nest configuration and current state for each steward
2. **steward-metrics**: Tracks cumulative accumulation, disbursement, and reward data
3. **activity-registry**: Complete record of all nest activities
4. **steward-registry-count**: Counter for registry entry IDs per steward

### Key Functions

#### Public Functions

- `initiate-nest`: Initialize a new capital nest with custom parameters
- `accumulate-capital`: Add capital to your nest reserve
- `disburse-capital`: Withdraw capital (subject to disbursement penalty)
- `adjust-capacity`: Modify your nest capacity target
- `toggle-nest-state`: Activate or pause your nest
- `issue-performance-reward`: (Guardian only) Grant performance rewards to stewards

#### Read-Only Functions

- `get-nest-details`: Retrieve complete nest information
- `get-steward-metrics`: View cumulative statistics
- `evaluate-nest-maturity`: Get maturity percentage and capacity shortfall
- `get-registry-record`: Look up specific registry details
- `get-disbursement-penalty`: Check current disbursement penalty rate

## Usage Examples

### Initiating a Nest

```clarity
(contract-call? .capitalnest initiate-nest 
  "Growth Capital Fund" 
  u25000000000  ;; Capacity: 25000 STX
  u1000000000   ;; Suggested increment: 1000 STX
  u5760         ;; Increment cycle: ~40 days
  true          ;; Auto-compound enabled
)
```

### Accumulating Capital

```clarity
(contract-call? .capitalnest accumulate-capital u1500000000) ;; Accumulate 1500 STX
```

### Checking Nest Maturity

```clarity
(contract-call? .capitalnest evaluate-nest-maturity tx-sender)
;; Returns: { maturity-percentage: u7200, capacity-shortfall: u7000000000 }
;; (72% mature, 7000 STX shortfall)
```

### Disbursing Capital

```clarity
(contract-call? .capitalnest disburse-capital u3000000000) ;; Disburse 3000 STX
;; Returns net amount after 1% penalty: u2970000000 (2970 STX)
```

## Fee Structure

- **Disbursement Penalty**: 1% (100 basis points) by default
- **Maximum Penalty**: Capped at 10% (1000 basis points)
- **Penalty Adjustment**: Only nest guardian can modify

The disbursement penalty encourages long-term capital accumulation while still permitting access during strategic opportunities or financial needs.

## Security Features

- **Guardian-only Functions**: Administrative operations restricted to nest deployer
- **Input Validation**: All parameters validated for correctness and safety
- **Capital Verification**: Prevents over-disbursement beyond accumulated capital
- **State Control**: Stewards can pause their nests independently at any time

## Error Codes

- `u100`: Guardian-only function called by unauthorized party
- `u101`: Nest not found for specified steward
- `u102`: Nest already occupied for steward (one nest per steward)
- `u103`: Insufficient capital for disbursement request
- `u104`: Invalid input parameter provided
- `u105`: Nest is currently paused/disabled
- `u106`: Unauthorized action attempted

## Deployment

Deploy using Clarinet or directly on Stacks blockchain:

```bash
clarinet deploy --manifest-path ./Clarinet.toml
```

## Testing

Run the comprehensive test suite:

```bash
clarinet test
```

## Use Cases

- **Investment Portfolio Growth**: Build diversified capital reserves systematically
- **Business Capital Reserve**: Accumulate operational or expansion capital
- **Strategic Reserve Building**: Create financial buffers for opportunities
- **Long-term Wealth Building**: Systematic capital accumulation for financial goals
- **Emergency Capital Fund**: Build accessible capital reserves for urgent needs
- **Institutional Treasury Management**: Structured capital management for organizations

## Architecture Benefits

- **Gas Efficient**: Optimized for minimal transaction costs on Stacks
- **Scalable Design**: Ready for high-volume usage and multiple stewards
- **Modular Structure**: Easy to extend with additional features and integrations
- **Clear Separation**: Clean distinction between nest operations and administrative functions
- **Auditable**: Transparent activity registry for complete capital history

## Best Practices

### For Stewards
- Set realistic capacity targets based on your financial capabilities
- Accumulate capital consistently to build momentum
- Use the auto-compound feature to maximize growth
- Monitor maturity percentage regularly
- Plan disbursements strategically to minimize penalties

### For Integration
- Always check nest state before operations
- Handle all error cases appropriately
- Use read-only functions for UI updates
- Implement proper wallet connection handling
- Validate inputs on the client side before submission
