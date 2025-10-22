Property Performance Analytics

Overview
Adds a new independent Clarity v3 smart contract (contracts/property-analytics.clar) to track per-property rental performance metrics: occupancy, rental yield, and payment performance. The feature is self-contained (no cross-contract calls/traits) and safe to deploy alongside existing contracts.

Technical Implementation
- New contract: property-analytics.clar
  - Data model: properties map keyed by property-id
  - Public fns: register-property, update-valuation, set-available-nights, record-booking, record-payment, reset-period
  - Read-only fns: get-property, calc-occupancy-bps, calc-rental-yield-bps, calc-payment-score-bps
  - Errors: ERR-UNAUTHORIZED, ERR-NOT-FOUND, ERR-ALREADY-REGISTERED, ERR-DIV-BY-ZERO, ERR-INVALID
  - Uses Clarity v3 and basis points for percentage metrics
- Clarinet.toml: registers the new contract with clarity_version=3
- CI: .github/workflows/ci.yml runs clarinet check on push

Testing & Validation
- ✅ clarinet check passes locally
- ✅ npm test executes Clarinet tests for analytics
- ✅ CI workflow added for contract syntax checking
- ✅ Line endings normalized (CRLF → LF)
- ✅ Feature is independent and contains comprehensive error handling
