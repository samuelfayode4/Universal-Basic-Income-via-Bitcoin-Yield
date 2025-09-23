# 🪙 Universal Basic Income via Bitcoin Yield

A revolutionary Smart Contract that redistributes pooled Bitcoin yield as Universal Basic Income (UBI) to registered participants on the Stacks blockchain.

## 🌟 Overview

This Clarity smart contract creates a sustainable UBI system by:
- 💰 Pooling Bitcoin yield from lending/staking integrations
- 📊 Automatically distributing periodic payments to registered recipients
- 🔄 Managing distribution rounds with configurable intervals
- 📈 Tracking yield sources and recipient statistics

## ✨ Key Features

- **🎯 Simple Registration**: Users can easily register/unregister for UBI
- **⚡ Automated Distribution**: Periodic yield distribution based on block intervals
- **💎 Yield Pool Management**: Multiple sources can contribute to the yield pool
- **🛡️ Security Controls**: Owner-only emergency functions and configuration
- **📱 Real-time Stats**: Query pool status, recipient data, and distribution history

## 🚀 Getting Started

### Prerequisites
- Clarinet installed
- Stacks wallet for testing

### Installation
```bash
git clone https://github.com/samuelfayode4/Universal-Basic-Income-via-Bitcoin-Yield
cd Universal-Basic-Income-via-Bitcoin-Yield
clarinet check
```

### Testing
```bash
clarinet test
```

## 🔧 Contract Functions

### Public Functions

#### 👤 User Functions
- `register-recipient()` - Register for UBI payments
- `unregister-recipient()` - Remove registration
- `claim-ubi()` - Claim available UBI tokens
- `add-yield(amount)` - Contribute yield to the pool

#### ⚙️ Admin Functions (Owner Only)
- `distribute-ubi()` - Trigger distribution round
- `set-ubi-amount(new-amount)` - Update UBI payment amount
- `set-distribution-interval(new-interval)` - Change distribution frequency
- `emergency-withdraw(amount)` - Emergency pool withdrawal

### Read-Only Functions

- `get-recipient-data(principal)` - Get recipient information
- `get-pool-stats()` - View pool statistics
- `can-distribute()` - Check if distribution is available
- `get-claimable-amount(principal)` - Check claimable UBI amount

## 📊 Usage Examples

### Register for UBI
```clarity
(contract-call? .universal-basic-income register-recipient)
```

### Add Yield to Pool
```clarity
(contract-call? .universal-basic-income add-yield u1000)
```

### Claim UBI
```clarity
(contract-call? .universal-basic-income claim-ubi)
```

### Check Pool Stats
```clarity
(contract-call? .universal-basic-income get-pool-stats)
```

## 🔧 Configuration

### Default Settings
- **UBI Amount**: 100 STX per recipient per round
- **Distribution Interval**: 144 blocks (~24 hours)
- **Initial Pool**: 0 STX

### Customization
The contract owner can adjust:
- UBI payment amounts
- Distribution frequency
- Emergency controls

## 🛡️ Security Features

- **Access Control**: Critical functions restricted to contract owner
- **Input Validation**: All inputs validated for safety
- **Error Handling**: Comprehensive error codes and messages
- **Emergency Controls**: Owner can withdraw funds in emergencies

## 📈 Pool Economics

The system works by:
1. **Yield Sources** contribute Bitcoin yield to the pool
2. **Recipients** register to receive UBI payments
3. **Distribution** occurs automatically when conditions are met
4. **Claims** allow recipients to withdraw their UBI allocation

## 🎯 Error Codes

| Code | Description |
|------|-------------|
| 100  | Not Authorized |
| 101  | Already Registered |
| 102  | Not Registered |
| 103  | Insufficient Yield |
| 104  | Distribution Active |
| 105  | No Yield Available |
| 106  | Invalid Amount |

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📄 License

This project is open source and available under the MIT License.

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)

---

*Built with ❤️ for financial inclusion and economic empowerment*
