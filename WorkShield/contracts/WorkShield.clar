;;; ===================================================
;;; WORKSHIELD - GIG WORKER PROTECTION FUND
;;; ===================================================
;;; A blockchain-based insurance and benefits system for gig workers
;;; providing income protection, healthcare access, and emergency support.
;;; Addresses UN SDG 8: Decent Work through worker protection and benefits.
;;; ===================================================

;; ===================================================
;; CONSTANTS AND ERROR CODES
;; ===================================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-INVALID-AMOUNT (err u1001))
(define-constant ERR-INSUFFICIENT-FUNDS (err u1002))
(define-constant ERR-WORKER-NOT-FOUND (err u1003))
(define-constant ERR-ALREADY-REGISTERED (err u1004))
(define-constant ERR-CLAIM-NOT-FOUND (err u1005))
(define-constant ERR-INVALID-CLAIM (err u1006))
(define-constant ERR-INSUFFICIENT-CONTRIBUTIONS (err u1007))
(define-constant ERR-CLAIM-DENIED (err u1008))
(define-constant ERR-WAITING-PERIOD (err u1009))
(define-constant ERR-INVALID-PLATFORM (err u1010))

;; Worker Categories
(define-constant CATEGORY-DELIVERY u1)
(define-constant CATEGORY-RIDESHARE u2)
(define-constant CATEGORY-FREELANCE u3)
(define-constant CATEGORY-DOMESTIC u4)
(define-constant CATEGORY-CONSTRUCTION u5)
(define-constant CATEGORY-CREATIVE u6)

;; Benefit Types
(define-constant BENEFIT-INCOME-PROTECTION u1)
(define-constant BENEFIT-HEALTH-EMERGENCY u2)
(define-constant BENEFIT-EQUIPMENT-DAMAGE u3)
(define-constant BENEFIT-ACCIDENT-COMPENSATION u4)
(define-constant BENEFIT-SICK-LEAVE u5)
(define-constant BENEFIT-MATERNITY-LEAVE u6)

;; Claim Status
(define-constant CLAIM-SUBMITTED u0)
(define-constant CLAIM-UNDER_REVIEW u1)
(define-constant CLAIM-APPROVED u2)
(define-constant CLAIM-DENIED u3)
(define-constant CLAIM-PAID u4)

;; Risk Levels
(define-constant RISK-LOW u1)
(define-constant RISK-MEDIUM u2)
(define-constant RISK-HIGH u3)

;; Time Constants
(define-constant BLOCKS-PER-DAY u144)
(define-constant BLOCKS-PER-WEEK u1008)
(define-constant BLOCKS-PER-MONTH u4320)
(define-constant WAITING-PERIOD-BLOCKS u4320) ;; 1 month
(define-constant CLAIM-REVIEW-PERIOD u1440) ;; 10 days

;; Financial Constants
(define-constant MIN-MONTHLY-CONTRIBUTION u500000) ;; 0.5 STX
(define-constant MAX-BENEFIT-AMOUNT u100000000) ;; 100 STX
(define-constant PLATFORM-FEE-RATE u300) ;; 3%

;; ===================================================
;; DATA STRUCTURES
;; ===================================================

;; Gig Workers Registry
(define-map gig-workers
    { worker: principal }
    {
        worker-name: (string-ascii 100),
        worker-category: uint,
        risk-level: uint,
        registration-date: uint,
        monthly-contribution: uint,
        total-contributions: uint,
        last-contribution-date: uint,
        active-months: uint,
        claims-submitted: uint,
        claims-approved: uint,
        total-benefits-received: uint,
        is-active: bool,
        emergency-contact: (string-ascii 150)
    }
)

;; Platform Registry
(define-map work-platforms
    { platform-id: uint }
    {
        platform-name: (string-ascii 100),
        platform-operator: principal,
        worker-categories: (list 6 uint),
        registered-workers: uint,
        contribution-matching: uint, ;; Percentage * 100
        is-verified: bool,
        registration-date: uint,
        total-matched-contributions: uint
    }
)

;; Benefit Claims
(define-map benefit-claims
    { claim-id: uint }
    {
        claimant: principal,
        benefit-type: uint,
        claim-amount: uint,
        incident-date: uint,
        claim-date: uint,
        claim-status: uint,
        description: (string-ascii 500),
        evidence-hash: (buff 64),
        reviewer: (optional principal),
        review-date: (optional uint),
        approval-amount: uint,
        denial-reason: (optional (string-ascii 200)),
        payment-date: (optional uint)
    }
)

;; Monthly Contributions
(define-map monthly-contributions
    { contribution-id: uint }
    {
        worker: principal,
        contribution-amount: uint,
        contribution-date: uint,
        coverage-period-start: uint,
        coverage-period-end: uint,
        platform-match: uint,
        contribution-source: (string-ascii 50)
    }
)

;; Insurance Coverage
(define-map coverage-details
    { worker: principal }
    {
        income-protection-limit: uint,
        health-emergency-limit: uint,
        equipment-damage-limit: uint,
        accident-compensation-limit: uint,
        coverage-start-date: uint,
        coverage-expiry: uint,
        premium-level: uint,
        deductible-amount: uint
    }
)

;; Emergency Fund
(define-map emergency-assistance
    { assistance-id: uint }
    {
        recipient: principal,
        assistance-type: (string-ascii 100),
        amount-provided: uint,
        provision-date: uint,
        emergency-category: (string-ascii 100),
        repayment-required: bool,
        repayment-deadline: (optional uint),
        is-repaid: bool
    }
)

;; Work Income Tracking
(define-map income-records
    { record-id: uint }
    {
        worker: principal,
        platform: (string-ascii 50),
        income-period: (string-ascii 20), ;; "WEEKLY", "MONTHLY"
        gross-income: uint,
        work-hours: uint,
        reporting-date: uint,
        verified-by: (optional principal),
        is-verified: bool
    }
)

;; Collective Bargaining
(define-map worker-collectives
    { collective-id: uint }
    {
        collective-name: (string-ascii 100),
        focus-category: uint,
        member-count: uint,
        collective-fund: uint,
        bargaining-power: uint, ;; Based on member count
        active-negotiations: uint,
        is-active: bool,
        creation-date: uint
    }
)

;; ===================================================
;; DATA VARIABLES
;; ===================================================

(define-data-var next-platform-id uint u1)
(define-data-var next-claim-id uint u1)
(define-data-var next-contribution-id uint u1)
(define-data-var next-assistance-id uint u1)
(define-data-var next-record-id uint u1)
(define-data-var next-collective-id uint u1)
(define-data-var total-workers uint u0)
(define-data-var total-fund-balance uint u0)
(define-data-var total-claims-paid uint u0)
(define-data-var emergency-fund-balance uint u0)

;; ===================================================
;; PRIVATE FUNCTIONS
;; ===================================================

;; Calculate contribution based on risk level and category
(define-private (calculate-contribution (worker-category uint) (risk-level uint) (income uint))
    (let (
        (base-rate (if (is-eq worker-category CATEGORY-DELIVERY) u200
                   (if (is-eq worker-category CATEGORY-RIDESHARE) u250
                   (if (is-eq worker-category CATEGORY-CONSTRUCTION) u400
                   (if (is-eq worker-category CATEGORY-FREELANCE) u150
                       u200)))))
        (risk-multiplier (if (is-eq risk-level RISK-HIGH) u150
                        (if (is-eq risk-level RISK-MEDIUM) u120
                            u100)))
        (income-factor (/ income u1000000)) ;; Income in STX
    )
        (/ (* (* base-rate risk-multiplier) (+ u100 income-factor)) u10000)
    )
)

;; Check if worker is in good standing
(define-private (is-worker-in-good-standing (worker principal))
    (match (map-get? gig-workers { worker: worker })
        worker-data
            (and (get is-active worker-data)
                 (> (+ (get last-contribution-date worker-data) BLOCKS-PER-MONTH)
                    stacks-block-height)
                 (>= (get active-months worker-data) u3))
        false
    )
)

;; Calculate benefit eligibility
(define-private (calculate-benefit-eligibility (worker principal) (benefit-type uint))
    (match (map-get? gig-workers { worker: worker })
        worker-data
            (let (
                (months-active (get active-months worker-data))
                (contribution-ratio (if (> (get total-contributions worker-data) u0)
                                      (/ (get total-benefits-received worker-data)
                                         (get total-contributions worker-data))
                                      u0))
            )
                (and (>= months-active u3) ;; Minimum 3 months active
                     (<= contribution-ratio u200) ;; Max 2:1 benefits to contributions
                     (is-worker-in-good-standing worker))
            )
        false
    )
)

;; Validate worker category
(define-private (is-valid-worker-category (category uint))
    (or (is-eq category CATEGORY-DELIVERY)
        (or (is-eq category CATEGORY-RIDESHARE)
            (or (is-eq category CATEGORY-FREELANCE)
                (or (is-eq category CATEGORY-DOMESTIC)
                    (or (is-eq category CATEGORY-CONSTRUCTION)
                        (is-eq category CATEGORY-CREATIVE))))))
)

;; ===================================================
;; PUBLIC FUNCTIONS - WORKER REGISTRATION
;; ===================================================

;; Register as gig worker
(define-public (register-worker
    (worker-name (string-ascii 100))
    (worker-category uint)
    (risk-level uint)
    (monthly-income uint)
    (emergency-contact (string-ascii 150)))
    
    (let (
        (registration-date stacks-block-height)
        (monthly-contribution (calculate-contribution worker-category risk-level monthly-income))
    )
    
    (asserts! (is-none (map-get? gig-workers { worker: tx-sender })) ERR-ALREADY-REGISTERED)
    (asserts! (is-valid-worker-category worker-category) ERR-INVALID-AMOUNT)
    (asserts! (or (is-eq risk-level RISK-LOW)
                  (or (is-eq risk-level RISK-MEDIUM)
                      (is-eq risk-level RISK-HIGH))) ERR-INVALID-AMOUNT)
    (asserts! (>= monthly-contribution MIN-MONTHLY-CONTRIBUTION) ERR-INSUFFICIENT-CONTRIBUTIONS)
    
    ;; Register worker
    (map-set gig-workers
        { worker: tx-sender }
        {
            worker-name: worker-name,
            worker-category: worker-category,
            risk-level: risk-level,
            registration-date: registration-date,
            monthly-contribution: monthly-contribution,
            total-contributions: u0,
            last-contribution-date: u0,
            active-months: u0,
            claims-submitted: u0,
            claims-approved: u0,
            total-benefits-received: u0,
            is-active: true,
            emergency-contact: emergency-contact
        }
    )
    
    ;; Set initial coverage
    (map-set coverage-details
        { worker: tx-sender }
        {
            income-protection-limit: (* monthly-income u3), ;; 3 months income
            health-emergency-limit: u20000000, ;; 20 STX
            equipment-damage-limit: u10000000, ;; 10 STX
            accident-compensation-limit: u50000000, ;; 50 STX
            coverage-start-date: (+ registration-date WAITING-PERIOD-BLOCKS),
            coverage-expiry: (+ registration-date (* u12 BLOCKS-PER-MONTH)),
            premium-level: monthly-contribution,
            deductible-amount: (/ monthly-contribution u10)
        }
    )
    
    (var-set total-workers (+ (var-get total-workers) u1))
    (ok monthly-contribution)
    )
)

;; Make monthly contribution
(define-public (make-contribution)
    (let (
        (worker-data (unwrap! (map-get? gig-workers { worker: tx-sender }) ERR-WORKER-NOT-FOUND))
        (contribution-amount (get monthly-contribution worker-data))
        (contribution-id (var-get next-contribution-id))
        (coverage-start stacks-block-height)
        (coverage-end (+ coverage-start BLOCKS-PER-MONTH))
    )
    
    (asserts! (get is-active worker-data) ERR-WORKER-NOT-FOUND)
    
    ;; Transfer contribution
    (try! (stx-transfer? contribution-amount tx-sender (as-contract tx-sender)))
    
    ;; Record contribution
    (map-set monthly-contributions
        { contribution-id: contribution-id }
        {
            worker: tx-sender,
            contribution-amount: contribution-amount,
            contribution-date: stacks-block-height,
            coverage-period-start: coverage-start,
            coverage-period-end: coverage-end,
            platform-match: u0, ;; To be updated by platform
            contribution-source: "WORKER"
        }
    )
    
    ;; Update worker record
    (map-set gig-workers
        { worker: tx-sender }
        (merge worker-data {
            total-contributions: (+ (get total-contributions worker-data) contribution-amount),
            last-contribution-date: stacks-block-height,
            active-months: (+ (get active-months worker-data) u1)
        })
    )
    
    (var-set next-contribution-id (+ contribution-id u1))
    (var-set total-fund-balance (+ (var-get total-fund-balance) contribution-amount))
    
    (ok contribution-amount)
    )
)

;; ===================================================
;; PUBLIC FUNCTIONS - CLAIMS MANAGEMENT
;; ===================================================

;; Submit benefit claim
(define-public (submit-claim
    (benefit-type uint)
    (claim-amount uint)
    (incident-date uint)
    (description (string-ascii 500))
    (evidence-hash (buff 64)))
    
    (let (
        (worker-data (unwrap! (map-get? gig-workers { worker: tx-sender }) ERR-WORKER-NOT-FOUND))
        (claim-id (var-get next-claim-id))
        (coverage-data (unwrap! (map-get? coverage-details { worker: tx-sender }) ERR-WORKER-NOT-FOUND))
        (waiting-period-end (get coverage-start-date coverage-data))
    )
    
    (asserts! (is-worker-in-good-standing tx-sender) ERR-WORKER-NOT-FOUND)
    (asserts! (calculate-benefit-eligibility tx-sender benefit-type) ERR-INVALID-CLAIM)
    (asserts! (> stacks-block-height waiting-period-end) ERR-WAITING-PERIOD)
    (asserts! (> claim-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= claim-amount MAX-BENEFIT-AMOUNT) ERR-INVALID-AMOUNT)
    
    ;; Submit claim
    (map-set benefit-claims
        { claim-id: claim-id }
        {
            claimant: tx-sender,
            benefit-type: benefit-type,
            claim-amount: claim-amount,
            incident-date: incident-date,
            claim-date: stacks-block-height,
            claim-status: CLAIM-SUBMITTED,
            description: description,
            evidence-hash: evidence-hash,
            reviewer: none,
            review-date: none,
            approval-amount: u0,
            denial-reason: none,
            payment-date: none
        }
    )
    
    ;; Update worker stats
    (map-set gig-workers
        { worker: tx-sender }
        (merge worker-data {
            claims-submitted: (+ (get claims-submitted worker-data) u1)
        })
    )
    
    (var-set next-claim-id (+ claim-id u1))
    (ok claim-id)
    )
)

;; Review and process claim
(define-public (review-claim
    (claim-id uint)
    (approve bool)
    (approval-amount uint)
    (denial-reason (optional (string-ascii 200))))
    
    (let (
        (claim-data (unwrap! (map-get? benefit-claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND))
        (worker-data (unwrap! (map-get? gig-workers { worker: (get claimant claim-data) }) ERR-WORKER-NOT-FOUND))
    )
    
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED) ;; Only admin can review
    (asserts! (is-eq (get claim-status claim-data) CLAIM-SUBMITTED) ERR-INVALID-CLAIM)
    
    (if approve
        (begin
            ;; Approve and pay claim
            (asserts! (<= approval-amount (get claim-amount claim-data)) ERR-INVALID-AMOUNT)
            (asserts! (<= approval-amount (var-get total-fund-balance)) ERR-INSUFFICIENT-FUNDS)
            
            ;; Transfer benefit to claimant
            (try! (as-contract (stx-transfer? approval-amount tx-sender (get claimant claim-data))))
            
            ;; Update claim
            (map-set benefit-claims
                { claim-id: claim-id }
                (merge claim-data {
                    claim-status: CLAIM-APPROVED,
                    approval-amount: approval-amount,
                    reviewer: (some tx-sender),
                    review-date: (some stacks-block-height),
                    payment-date: (some stacks-block-height)
                })
            )
            
            ;; Update worker stats
            (map-set gig-workers
                { worker: (get claimant claim-data) }
                (merge worker-data {
                    claims-approved: (+ (get claims-approved worker-data) u1),
                    total-benefits-received: (+ (get total-benefits-received worker-data) approval-amount)
                })
            )
            
            ;; Update fund balance
            (var-set total-fund-balance (- (var-get total-fund-balance) approval-amount))
            (var-set total-claims-paid (+ (var-get total-claims-paid) approval-amount))
        )
        (begin
            ;; Deny claim
            (map-set benefit-claims
                { claim-id: claim-id }
                (merge claim-data {
                    claim-status: CLAIM-DENIED,
                    denial-reason: denial-reason,
                    reviewer: (some tx-sender),
                    review-date: (some stacks-block-height)
                })
            )
        )
    )
    
    (ok approve)
    )
)

;; ===================================================
;; PUBLIC FUNCTIONS - PLATFORM INTEGRATION
;; ===================================================

;; Register work platform
(define-public (register-platform
    (platform-name (string-ascii 100))
    (worker-categories (list 6 uint))
    (contribution-matching uint))
    
    (let (
        (platform-id (var-get next-platform-id))
    )
    
    (asserts! (<= contribution-matching u10000) ERR-INVALID-AMOUNT) ;; Max 100% matching
    
    ;; Register platform
    (map-set work-platforms
        { platform-id: platform-id }
        {
            platform-name: platform-name,
            platform-operator: tx-sender,
            worker-categories: worker-categories,
            registered-workers: u0,
            contribution-matching: contribution-matching,
            is-verified: false,
            registration-date: stacks-block-height,
            total-matched-contributions: u0
        }
    )
    
    (var-set next-platform-id (+ platform-id u1))
    (ok platform-id)
    )
)

;; Platform contribution matching
(define-public (match-contribution (worker principal) (contribution-id uint))
    (let (
        (contribution-data (unwrap! (map-get? monthly-contributions { contribution-id: contribution-id }) ERR-INVALID-AMOUNT))
        (platform-data (unwrap! (map-get? work-platforms { platform-id: u1 }) ERR-INVALID-PLATFORM)) ;; Simplified
        (match-amount (/ (* (get contribution-amount contribution-data) (get contribution-matching platform-data)) u10000))
    )
    
    (asserts! (is-eq (get worker contribution-data) worker) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get platform-match contribution-data) u0) ERR-ALREADY-REGISTERED) ;; Not already matched
    
    ;; Transfer matching contribution
    (try! (stx-transfer? match-amount tx-sender (as-contract tx-sender)))
    
    ;; Update contribution record
    (map-set monthly-contributions
        { contribution-id: contribution-id }
        (merge contribution-data { platform-match: match-amount })
    )
    
    ;; Update platform stats
    (map-set work-platforms
        { platform-id: u1 }
        (merge platform-data {
            total-matched-contributions: (+ (get total-matched-contributions platform-data) match-amount)
        })
    )
    
    (var-set total-fund-balance (+ (var-get total-fund-balance) match-amount))
    (ok match-amount)
    )
)

;; ===================================================
;; READ-ONLY FUNCTIONS
;; ===================================================

;; Get worker information
(define-read-only (get-worker-info (worker principal))
    (map-get? gig-workers { worker: worker })
)

;; Get coverage details
(define-read-only (get-coverage-info (worker principal))
    (map-get? coverage-details { worker: worker })
)

;; Get claim information
(define-read-only (get-claim-info (claim-id uint))
    (map-get? benefit-claims { claim-id: claim-id })
)

;; Check benefit eligibility
(define-read-only (check-benefit-eligibility (worker principal) (benefit-type uint))
    (calculate-benefit-eligibility worker benefit-type)
)

;; Calculate required contribution
(define-read-only (calculate-required-contribution (worker-category uint) (risk-level uint) (monthly-income uint))
    (calculate-contribution worker-category risk-level monthly-income)
)

;; Get platform statistics
(define-read-only (get-platform-stats)
    {
        total-workers: (var-get total-workers),
        total-fund-balance: (var-get total-fund-balance),
        total-claims-paid: (var-get total-claims-paid),
        total-platforms: (var-get next-platform-id),
        total-claims: (var-get next-claim-id)
    }
)

;; ===================================================
;; ADMIN FUNCTIONS
;; ===================================================

;; Emergency fund allocation
(define-public (allocate-emergency-fund (amount uint))
    (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (<= amount (var-get total-fund-balance)) ERR-INSUFFICIENT-FUNDS)
    
    (var-set emergency-fund-balance (+ (var-get emergency-fund-balance) amount))
    (var-set total-fund-balance (- (var-get total-fund-balance) amount))
    
    (ok (var-get emergency-fund-balance))
    )
)

;; Verify platform
(define-public (verify-platform (platform-id uint))
    (let (
        (platform-data (unwrap! (map-get? work-platforms { platform-id: platform-id }) ERR-INVALID-PLATFORM))
    )
    
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    (map-set work-platforms
        { platform-id: platform-id }
        (merge platform-data { is-verified: true })
    )
    
    (ok true)
    )
)