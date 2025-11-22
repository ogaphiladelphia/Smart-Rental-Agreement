# 🏠 Smart Rental Agreement

A comprehensive smart contract for managing rental agreements on the Stacks blockchain. This contract enables transparent, secure, and automated rental transactions between landlords and tenants.

## ✨ Features

- 📝 **Digital Lease Creation**: Create immutable rental agreements with customizable terms
- 💰 **Security Deposit Management**: Secure deposit handling with automated refund system
- 📅 **Monthly Rent Payments**: Track and process monthly rent payments with late fee calculation
- ⚖️ **Dispute Resolution**: Built-in dispute management system
- 🔒 **Lease Termination**: Controlled termination process for both parties
- 📈 **Lease Extension**: Ability to extend lease duration
- 🔍 **Payment Tracking**: Complete payment history and overdue rent detection

## 🚀 Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm for testing

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd Smart-Rental-Agreement
```

2. Install dependencies:
```bash
npm install
```

3. Check contract compilation:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## 📋 Contract Functions

### Core Functions

#### `create-rental-agreement`
Creates a new rental agreement between landlord and tenant.

**Parameters:**
- `tenant` (principal): The tenant's address
- `rent-amount` (uint): Monthly rent amount in microSTX
- `security-deposit` (uint): Security deposit amount in microSTX
- `lease-duration-blocks` (uint): Lease duration in blocks

**Returns:** Agreement ID

#### `pay-security-deposit`
Allows tenant to pay the required security deposit.

**Parameters:**
- `agreement-id` (uint): The rental agreement ID

#### `pay-rent`
Process monthly rent payment with automatic late fee calculation.

**Parameters:**
- `agreement-id` (uint): The rental agreement ID
- `month` (uint): Payment month (1-12)
- `year` (uint): Payment year

#### `terminate-lease`
Terminate the lease agreement (can be called by landlord or tenant).

**Parameters:**
- `agreement-id` (uint): The rental agreement ID

#### `refund-deposit`
Process security deposit refund with optional deductions.

**Parameters:**
- `agreement-id` (uint): The rental agreement ID
- `deduction-amount` (uint): Amount to deduct from deposit
- `reason` (string-ascii 256): Reason for deductions

### Dispute Management

#### `raise-dispute`
Raise a dispute regarding the rental agreement.

**Parameters:**
- `agreement-id` (uint): The rental agreement ID
- `dispute-type` (string-ascii 64): Type of dispute
- `description` (string-ascii 512): Detailed description

#### `resolve-dispute`
Resolve an existing dispute (contract owner only).

**Parameters:**
- `agreement-id` (uint): The rental agreement ID
- `resolution` (string-ascii 512): Resolution details

### Read-Only Functions

#### `get-agreement`
Retrieve rental agreement details.

#### `get-rent-payment`
Get payment details for a specific month/year.

#### `is-lease-active`
Check if a lease is currently active.

#### `get-overdue-rent`
Check if rent payment is overdue.

## 🔧 Usage Examples

### Creating a Rental Agreement

```clarity
(contract-call? .Smart-Rental-Agreement create-rental-agreement
  'ST1J4G79AAB01FBD3BE2AGE8EZV1DXFMJHJ8GYQ1T
  u1000000  ;; 1 STX rent
  u2000000  ;; 2 STX deposit
  u52560)   ;; ~1 year in blocks
```

### Paying Security Deposit

```clarity
(contract-call? .Smart-Rental-Agreement pay-security-deposit u1)
```

### Paying Monthly Rent

```clarity
(contract-call? .Smart-Rental-Agreement pay-rent u1 u1 u2024)
```

### Checking Agreement Status

```clarity
(contract-call? .Smart-Rental-Agreement get-agreement u1)
```

## 📊 Data Structures

### Rental Agreement
- `landlord`: Landlord's principal address
- `tenant`: Tenant's principal address  
- `rent-amount`: Monthly rent in microSTX
- `security-deposit`: Security deposit amount
- `lease-start`: Start block height
- `lease-end`: End block height
- `deposit-paid`: Boolean flag for deposit status
- `terminated`: Boolean flag for termination status
- `created-at`: Creation block height

### Rent Payment
- `amount`: Rent amount paid
- `paid-at`: Payment block height
- `late-fee`: Late fee charged (if any)

## ⚠️ Error Codes

- `u100`: Not authorized
- `u101`: Already exists
- `u102`: Not found
- `u103`: Invalid amount
- `u104`: Lease expired
- `u105`: Lease not started
- `u106`: Insufficient payment
- `u107`: Lease already terminated
- `u108`: Deposit not paid
- `u109`: Rent overdue

## 🛡️ Security Features

- ✅ Authorization checks for all functions
- ✅ Input validation and error handling
- ✅ Secure STX transfers using built-in functions
- ✅ State validation before operations
- ✅ Overflow protection with safe arithmetic

## 🧪 Testing

Run the test suite:

```bash
npm test
```

## 📄 License

This project is licensed under the MIT License.

## 📞 Support

For support and questions, please open an issue in the repository.

---

*Built with ❤️ on Stacks blockchain*
