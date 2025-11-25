;; CapitalNest - Structured Growth Ecosystem
;; A smart contract for incremental wealth accumulation through nest-based mechanisms

;; Constants
(define-constant nest-guardian tx-sender)
(define-constant err-guardian-only (err u100))
(define-constant err-nest-not-found (err u101))
(define-constant err-nest-occupied (err u102))
(define-constant err-insufficient-capital (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-nest-paused (err u105))
(define-constant err-unauthorized-action (err u106))

;; Data Variables
(define-data-var total-nests-initiated uint u0)
(define-data-var disbursement-penalty uint u100) ;; 1% = 100 basis points

;; Data Maps
(define-map capital-nests
  { steward: principal }
  {
    nest-title: (string-ascii 50),
    target-capacity: uint,
    capital-reserve: uint,
    increment-value: uint,
    increment-cycle-blocks: uint, ;; blocks between scheduled increments
    last-increment-block: uint,
    nest-initiated-block: uint,
    nest-enabled: bool,
    auto-compound-enabled: bool
  }
)

(define-map steward-metrics
  { steward: principal }
  { 
    total-accumulated: uint,
    total-disbursed: uint,
    performance-rewards: uint
  }
)

(define-map activity-registry
  { steward: principal, registry-id: uint }
  {
    registry-value: uint,
    block-timestamp: uint,
    registry-category: (string-ascii 20) ;; "accumulation", "milestone", "performance"
  }
)

(define-map steward-registry-count
  { steward: principal }
  { total: uint }
)

;; Read-only functions
(define-read-only (get-nest-details (steward principal))
  (map-get? capital-nests { steward: steward })
)

(define-read-only (get-steward-metrics (steward principal))
  (default-to 
    { total-accumulated: u0, total-disbursed: u0, performance-rewards: u0 }
    (map-get? steward-metrics { steward: steward })
  )
)

(define-read-only (get-registry-record (steward principal) (registry-id uint))
  (map-get? activity-registry { steward: steward, registry-id: registry-id })
)

(define-read-only (get-disbursement-penalty)
  (var-get disbursement-penalty)
)

(define-read-only (evaluate-nest-maturity (steward principal))
  (let (
    (nest (unwrap! (get-nest-details steward) (err err-nest-not-found)))
  )
    (ok {
      maturity-percentage: (/ (* (get capital-reserve nest) u10000) (get target-capacity nest)),
      capacity-shortfall: (- (get target-capacity nest) (get capital-reserve nest))
    })
  )
)

(define-read-only (get-registry-total (steward principal))
  (default-to 
    { total: u0 }
    (map-get? steward-registry-count { steward: steward })
  )
)

(define-read-only (get-current-height)
  stacks-block-height
)

;; Public functions
(define-public (initiate-nest 
  (nest-title (string-ascii 50))
  (target-capacity uint)
  (increment-value uint)
  (increment-cycle-blocks uint)
  (auto-compound-enabled bool)
)
  (let (
    (existing-nest (get-nest-details tx-sender))
    (initiation-block stacks-block-height)
  )
    (asserts! (is-none existing-nest) err-nest-occupied)
    (asserts! (> target-capacity u0) err-invalid-input)
    
    (map-set capital-nests
      { steward: tx-sender }
      {
        nest-title: nest-title,
        target-capacity: target-capacity,
        capital-reserve: u0,
        increment-value: increment-value,
        increment-cycle-blocks: increment-cycle-blocks,
        last-increment-block: initiation-block,
        nest-initiated-block: initiation-block,
        nest-enabled: true,
        auto-compound-enabled: auto-compound-enabled
      }
    )
    
    (var-set total-nests-initiated (+ (var-get total-nests-initiated) u1))
    (ok true)
  )
)

(define-public (accumulate-capital (accumulation-value uint))
  (let (
    (nest (unwrap! (get-nest-details tx-sender) err-nest-not-found))
    (metrics (get-steward-metrics tx-sender))
    (reg-id (get total (get-registry-total tx-sender)))
    (current-block stacks-block-height)
  )
    (asserts! (> accumulation-value u0) err-invalid-input)
    (asserts! (get nest-enabled nest) err-nest-paused)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? accumulation-value tx-sender (as-contract tx-sender)))
    
    ;; Update nest capital
    (map-set capital-nests
      { steward: tx-sender }
      (merge nest {
        capital-reserve: (+ (get capital-reserve nest) accumulation-value),
        last-increment-block: current-block
      })
    )
    
    ;; Update steward metrics
    (map-set steward-metrics
      { steward: tx-sender }
      (merge metrics {
        total-accumulated: (+ (get total-accumulated metrics) accumulation-value)
      })
    )
    
    ;; Record registry entry
    (map-set activity-registry
      { steward: tx-sender, registry-id: reg-id }
      {
        registry-value: accumulation-value,
        block-timestamp: current-block,
        registry-category: "accumulation"
      }
    )
    
    ;; Increment registry counter
    (map-set steward-registry-count
      { steward: tx-sender }
      { total: (+ reg-id u1) }
    )
    
    (ok true)
  )
)

(define-public (disburse-capital (disbursement-value uint))
  (let (
    (nest (unwrap! (get-nest-details tx-sender) err-nest-not-found))
    (metrics (get-steward-metrics tx-sender))
    (penalty-deduction (/ (* disbursement-value (var-get disbursement-penalty)) u10000))
    (net-disbursement (- disbursement-value penalty-deduction))
  )
    (asserts! (> disbursement-value u0) err-invalid-input)
    (asserts! (>= (get capital-reserve nest) disbursement-value) err-insufficient-capital)
    
    ;; Transfer STX from contract to steward (minus penalty)
    (try! (as-contract (stx-transfer? net-disbursement tx-sender tx-sender)))
    
    ;; Update nest capital
    (map-set capital-nests
      { steward: tx-sender }
      (merge nest {
        capital-reserve: (- (get capital-reserve nest) disbursement-value)
      })
    )
    
    ;; Update steward metrics
    (map-set steward-metrics
      { steward: tx-sender }
      (merge metrics {
        total-disbursed: (+ (get total-disbursed metrics) disbursement-value)
      })
    )
    
    (ok net-disbursement)
  )
)

(define-public (adjust-capacity (new-capacity uint))
  (let (
    (nest (unwrap! (get-nest-details tx-sender) err-nest-not-found))
  )
    (asserts! (> new-capacity u0) err-invalid-input)
    
    (map-set capital-nests
      { steward: tx-sender }
      (merge nest { target-capacity: new-capacity })
    )
    (ok true)
  )
)

(define-public (toggle-nest-state)
  (let (
    (nest (unwrap! (get-nest-details tx-sender) err-nest-not-found))
  )
    (map-set capital-nests
      { steward: tx-sender }
      (merge nest { nest-enabled: (not (get nest-enabled nest)) })
    )
    (ok (not (get nest-enabled nest)))
  )
)

(define-public (issue-performance-reward (beneficiary principal) (reward-value uint))
  (let (
    (nest (unwrap! (get-nest-details beneficiary) err-nest-not-found))
    (metrics (get-steward-metrics beneficiary))
    (reg-id (get total (get-registry-total beneficiary)))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender nest-guardian) err-guardian-only)
    (asserts! (> reward-value u0) err-invalid-input)
    
    ;; Update nest capital
    (map-set capital-nests
      { steward: beneficiary }
      (merge nest {
        capital-reserve: (+ (get capital-reserve nest) reward-value)
      })
    )
    
    ;; Update steward metrics with performance rewards
    (map-set steward-metrics
      { steward: beneficiary }
      (merge metrics {
        performance-rewards: (+ (get performance-rewards metrics) reward-value)
      })
    )
    
    ;; Record as performance entry
    (map-set activity-registry
      { steward: beneficiary, registry-id: reg-id }
      {
        registry-value: reward-value,
        block-timestamp: current-block,
        registry-category: "performance"
      }
    )
    
    (map-set steward-registry-count
      { steward: beneficiary }
      { total: (+ reg-id u1) }
    )
    
    (ok true)
  )
)

;; Admin functions
(define-public (revise-disbursement-penalty (new-penalty uint))
  (begin
    (asserts! (is-eq tx-sender nest-guardian) err-guardian-only)
    (asserts! (<= new-penalty u1000) err-invalid-input) ;; Max 10%
    (var-set disbursement-penalty new-penalty)
    (ok true)
  )
)