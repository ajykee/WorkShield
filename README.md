# WorkShield - Gig Worker Protection Fund

## Overview

WorkShield is a blockchain-based insurance and benefits system designed for gig workers. It provides income protection, healthcare access, emergency support, and coverage against work-related risks. The system addresses **UN SDG 8: Decent Work** by promoting worker protection and benefits in decentralized labor markets.

---

## Features

* **Worker Registry**: Register gig workers with category, risk level, and emergency contact.
* **Insurance Coverage**: Automatic coverage allocation based on income, risk level, and contributions.
* **Monthly Contributions**: Workers make recurring contributions to maintain active coverage.
* **Benefit Claims**: Submit, review, approve, or deny benefit claims with evidence verification.
* **Platform Integration**: Register gig platforms with contribution matching for workers.
* **Emergency Fund**: Reserve funds for urgent assistance.
* **Collective Bargaining**: Support for worker groups and negotiations.
* **Comprehensive Tracking**: Income records, contributions, claims, and benefits history.

---

## Data Structures

* **gig-workers**: Worker details (category, risk level, contributions, claims, emergency contact).
* **work-platforms**: Registered gig platforms with contribution-matching programs.
* **benefit-claims**: Claim records with status, description, reviewer, and payment details.
* **monthly-contributions**: Worker contributions with coverage period and matching funds.
* **coverage-details**: Insurance limits, start/expiry dates, premiums, deductibles.
* **emergency-assistance**: Emergency support funds with repayment options.
* **income-records**: Reported income, hours worked, and verification.
* **worker-collectives**: Worker unions/associations for collective bargaining.

---

## Key Functions

### Worker Registration & Contributions

* `register-worker` – Register as a gig worker with details and risk profile.
* `make-contribution` – Make monthly contributions to maintain coverage.

### Claims Management

* `submit-claim` – Submit a claim with description and evidence.
* `review-claim` – Approve or deny claims (admin only).

### Platform Integration

* `register-platform` – Register a gig platform with categories and contribution matching.
* `match-contribution` – Add platform-matched contributions to worker funds.

### Read-Only Queries

* `get-worker-info` – View worker data.
* `get-coverage-info` – Retrieve worker coverage details.
* `get-claim-info` – Get claim details.
* `check-benefit-eligibility` – Validate benefit eligibility.
* `calculate-required-contribution` – Compute monthly contribution based on category, risk, and income.
* `get-platform-stats` – View overall fund statistics.

### Admin Functions

* `allocate-emergency-fund` – Move funds into emergency reserves.
* `verify-platform` – Mark a platform as verified.

---

## Constants

* **Categories**: Delivery, Rideshare, Freelance, Domestic, Construction, Creative.
* **Benefits**: Income protection, health emergency, equipment damage, accident compensation, sick leave, maternity leave.
* **Claim Status**: Submitted, Under Review, Approved, Denied, Paid.
* **Risk Levels**: Low, Medium, High.
* **Financials**:

  * Min contribution: `0.5 STX`
  * Max benefit: `100 STX`
  * Platform fee: `3%`

---

## Error Codes

* `u1000` – Not authorized
* `u1001` – Invalid amount
* `u1002` – Insufficient funds
* `u1003` – Worker not found
* `u1004` – Already registered
* `u1005` – Claim not found
* `u1006` – Invalid claim
* `u1007` – Insufficient contributions
* `u1008` – Claim denied
* `u1009` – Waiting period not over
* `u1010` – Invalid platform
