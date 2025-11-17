;; Tokenized Renewable Energy Bonds
;; A smart contract enabling micro-investments in renewable energy projects through tokenized bonds

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-bond-not-matured (err u105))
(define-constant err-bond-closed (err u106))
(define-constant err-already-exists (err u107))
(define-constant err-invalid-parameters (err u108))
(define-constant err-investment-too-low (err u109))
(define-constant err-investment-too-high (err u110))
(define-constant err-funding-complete (err u111))
(define-constant err-insufficient-funds (err u112))
(define-constant err-no-claimable-interest (err u113))
(define-constant err-transfer-failed (err u114))

;; Data Variables
(define-data-var next-bond-id uint u1)
(define-data-var total-bonds-created uint u0)
(define-data-var total-capital-raised uint u0)

;; Bond status constants
(define-constant status-active u1)
(define-constant status-matured u2)
(define-constant status-closed u3)

;; Energy project types
(define-constant energy-type-solar u1)
(define-constant energy-type-wind u2)
(define-constant energy-type-hybrid u3)

;; Data Maps

;; Bond information storage
(define-map bonds
  { bond-id: uint }
  {
    issuer: principal,
    project-name: (string-ascii 100),
    energy-type: uint,
    location: (string-ascii 100),
    capacity-kw: uint,
    total-supply: uint,
    interest-rate: uint, ;; Basis points (e.g., 500 = 5%)
    maturity-period: uint, ;; In blocks
    issue-block: uint,
    maturity-block: uint,
    min-investment: uint,
    max-investment: uint,
    total-raised: uint,
    funding-goal: uint,
    status: uint,
    total-interest-distributed: uint,
    principal-repaid: uint
  }
)

;; Investor bond balances
(define-map investor-balances
  { bond-id: uint, investor: principal }
  {
    balance: uint,
    investment-block: uint,
    total-claimed-interest: uint,
    last-claim-block: uint
  }
)

;; Interest pool for each bond
(define-map bond-interest-pool
  { bond-id: uint }
  { available-interest: uint }
)

;; Principal repayment pool
(define-map bond-principal-pool
  { bond-id: uint }
  { available-principal: uint }
)

;; Investor registry per bond
(define-map bond-investors
  { bond-id: uint, investor: principal }
  { is-investor: bool }
)

;; Total investors per bond
(define-map bond-investor-count
  { bond-id: uint }
  { count: uint }
)

;; Private Functions

;; Calculate interest for an investor based on their balance and time held
(define-private (calculate-interest (bond-id uint) (investor principal) (current-block uint))
  (let (
    (bond (unwrap! (map-get? bonds { bond-id: bond-id }) u0))
    (investor-data (unwrap! (map-get? investor-balances { bond-id: bond-id, investor: investor }) u0))
    (balance (get balance investor-data))
    (interest-rate (get interest-rate bond))
    (last-claim (get last-claim-block investor-data))
    (blocks-held (- current-block last-claim))
    (maturity-period (get maturity-period bond))
  )
    (if (> blocks-held u0)
      (let (
        ;; Interest = (balance * interest-rate * blocks-held) / (maturity-period * 10000)
        (numerator (* (* balance interest-rate) blocks-held))
        (denominator (* maturity-period u10000))
        (interest (/ numerator denominator))
      )
        interest
      )
      u0
    )
  )
)

;; Check if bond exists
(define-private (bond-exists (bond-id uint))
  (is-some (map-get? bonds { bond-id: bond-id }))
)

;; Check if bond is active
(define-private (is-bond-active (bond-id uint))
  (match (map-get? bonds { bond-id: bond-id })
    bond (is-eq (get status bond) status-active)
    false
  )
)

;; Check if bond has matured
(define-private (has-bond-matured (bond-id uint) (current-block uint))
  (match (map-get? bonds { bond-id: bond-id })
    bond (>= current-block (get maturity-block bond))
    false
  )
)

;; Public Functions

;; Create a new renewable energy bond offering
(define-public (create-bond 
  (project-name (string-ascii 100))
  (energy-type uint)
  (location (string-ascii 100))
  (capacity-kw uint)
  (total-supply uint)
  (interest-rate uint)
  (maturity-period uint)
  (min-investment uint)
  (max-investment uint)
  (funding-goal uint)
)
  (let (
    (bond-id (var-get next-bond-id))
    (current-block stacks-block-height)
    (maturity-block (+ current-block maturity-period))
  )
    ;; Validate parameters
    (asserts! (> total-supply u0) err-invalid-parameters)
    (asserts! (> interest-rate u0) err-invalid-parameters)
    (asserts! (> maturity-period u0) err-invalid-parameters)
    (asserts! (> funding-goal u0) err-invalid-parameters)
    (asserts! (<= min-investment max-investment) err-invalid-parameters)
    (asserts! (or (is-eq energy-type energy-type-solar) 
                  (is-eq energy-type energy-type-wind)
                  (is-eq energy-type energy-type-hybrid)) err-invalid-parameters)
    
    ;; Create the bond
    (map-set bonds
      { bond-id: bond-id }
      {
        issuer: tx-sender,
        project-name: project-name,
        energy-type: energy-type,
        location: location,
        capacity-kw: capacity-kw,
        total-supply: total-supply,
        interest-rate: interest-rate,
        maturity-period: maturity-period,
        issue-block: current-block,
        maturity-block: maturity-block,
        min-investment: min-investment,
        max-investment: max-investment,
        total-raised: u0,
        funding-goal: funding-goal,
        status: status-active,
        total-interest-distributed: u0,
        principal-repaid: u0
      }
    )
    
    ;; Initialize interest and principal pools
    (map-set bond-interest-pool { bond-id: bond-id } { available-interest: u0 })
    (map-set bond-principal-pool { bond-id: bond-id } { available-principal: u0 })
    (map-set bond-investor-count { bond-id: bond-id } { count: u0 })
    
    ;; Update counters
    (var-set next-bond-id (+ bond-id u1))
    (var-set total-bonds-created (+ (var-get total-bonds-created) u1))
    
    (ok bond-id)
  )
)

;; Invest in a renewable energy bond
(define-public (invest (bond-id uint) (amount uint))
  (let (
    (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
    (current-block stacks-block-height)
    (investor tx-sender)
    (current-raised (get total-raised bond))
    (funding-goal (get funding-goal bond))
  )
    ;; Validations
    (asserts! (is-eq (get status bond) status-active) err-bond-closed)
    (asserts! (>= amount (get min-investment bond)) err-investment-too-low)
    (asserts! (<= amount (get max-investment bond)) err-investment-too-high)
    (asserts! (<= (+ current-raised amount) funding-goal) err-funding-complete)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer STX from investor to contract
    (try! (stx-transfer? amount investor (as-contract tx-sender)))
    
    ;; Update or create investor balance
    (match (map-get? investor-balances { bond-id: bond-id, investor: investor })
      existing-balance
      ;; Update existing investor
      (map-set investor-balances
        { bond-id: bond-id, investor: investor }
        {
          balance: (+ (get balance existing-balance) amount),
          investment-block: (get investment-block existing-balance),
          total-claimed-interest: (get total-claimed-interest existing-balance),
          last-claim-block: current-block
        }
      )
      ;; New investor
      (begin
        (map-set investor-balances
          { bond-id: bond-id, investor: investor }
          {
            balance: amount,
            investment-block: current-block,
            total-claimed-interest: u0,
            last-claim-block: current-block
          }
        )
        (map-set bond-investors { bond-id: bond-id, investor: investor } { is-investor: true })
        (map-set bond-investor-count 
          { bond-id: bond-id } 
          { count: (+ (default-to u0 (get count (map-get? bond-investor-count { bond-id: bond-id }))) u1) }
        )
      )
    )
    
    ;; Update bond total raised
    (map-set bonds
      { bond-id: bond-id }
      (merge bond { total-raised: (+ current-raised amount) })
    )
    
    ;; Update global counter
    (var-set total-capital-raised (+ (var-get total-capital-raised) amount))
    
    (ok true)
  )
)

;; Project issuer distributes interest to bondholders
(define-public (distribute-interest (bond-id uint) (amount uint))
  (let (
    (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
    (interest-pool (unwrap! (map-get? bond-interest-pool { bond-id: bond-id }) err-not-found))
  )
    ;; Only issuer can distribute interest
    (asserts! (is-eq tx-sender (get issuer bond)) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer interest from issuer to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Add to interest pool
    (map-set bond-interest-pool
      { bond-id: bond-id }
      { available-interest: (+ (get available-interest interest-pool) amount) }
    )
    
    ;; Update bond's total interest distributed
    (map-set bonds
      { bond-id: bond-id }
      (merge bond { total-interest-distributed: (+ (get total-interest-distributed bond) amount) })
    )
    
    (ok true)
  )
)

;; Investor claims accumulated interest
(define-public (claim-interest (bond-id uint))
  (let (
    (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
    (investor tx-sender)
    (current-block stacks-block-height)
    (claimable (unwrap! (get-claimable-interest bond-id investor) err-no-claimable-interest))
  )
    (asserts! (> claimable u0) err-no-claimable-interest)
    
    ;; Transfer interest to investor
    (try! (as-contract (stx-transfer? claimable tx-sender investor)))
    
    ;; Update investor's claim record
    (let (
      (investor-data (unwrap! (map-get? investor-balances { bond-id: bond-id, investor: investor }) err-not-found))
    )
      (map-set investor-balances
        { bond-id: bond-id, investor: investor }
        {
          balance: (get balance investor-data),
          investment-block: (get investment-block investor-data),
          total-claimed-interest: (+ (get total-claimed-interest investor-data) claimable),
          last-claim-block: current-block
        }
      )
    )
    
    ;; Update interest pool
    (let (
      (pool (unwrap! (map-get? bond-interest-pool { bond-id: bond-id }) err-not-found))
    )
      (map-set bond-interest-pool
        { bond-id: bond-id }
        { available-interest: (- (get available-interest pool) claimable) }
      )
    )
    
    (ok claimable)
  )
)

;; Project issuer repays principal to enable redemptions
(define-public (repay-principal (bond-id uint) (amount uint))
  (let (
    (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
    (principal-pool (unwrap! (map-get? bond-principal-pool { bond-id: bond-id }) err-not-found))
  )
    ;; Only issuer can repay principal
    (asserts! (is-eq tx-sender (get issuer bond)) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer principal from issuer to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Add to principal pool
    (map-set bond-principal-pool
      { bond-id: bond-id }
      { available-principal: (+ (get available-principal principal-pool) amount) }
    )
    
    ;; Update bond's principal repaid
    (map-set bonds
      { bond-id: bond-id }
      (merge bond { principal-repaid: (+ (get principal-repaid bond) amount) })
    )
    
    ;; If fully repaid, update status to matured
    (if (>= (+ (get principal-repaid bond) amount) (get total-raised bond))
      (map-set bonds
        { bond-id: bond-id }
        (merge bond { status: status-matured })
      )
      true
    )
    
    (ok true)
  )
)

;; Investor redeems matured bond for principal
(define-public (redeem-bond (bond-id uint))
  (let (
    (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
    (investor tx-sender)
    (current-block stacks-block-height)
    (investor-data (unwrap! (map-get? investor-balances { bond-id: bond-id, investor: investor }) err-not-found))
    (balance (get balance investor-data))
    (principal-pool (unwrap! (map-get? bond-principal-pool { bond-id: bond-id }) err-not-found))
  )
    ;; Validations
    (asserts! (>= current-block (get maturity-block bond)) err-bond-not-matured)
    (asserts! (> balance u0) err-insufficient-balance)
    (asserts! (>= (get available-principal principal-pool) balance) err-insufficient-funds)
    
    ;; First, claim any remaining interest
    (let (
      (claimable-result (get-claimable-interest bond-id investor))
    )
      (match claimable-result
        ok-value
        (begin
          (if (> ok-value u0)
            (unwrap-panic (claim-interest bond-id))
            u0
          )
          true
        )
        err-value
        true
      )
    )
    
    ;; Transfer principal to investor
    (try! (as-contract (stx-transfer? balance tx-sender investor)))
    
    ;; Update principal pool
    (map-set bond-principal-pool
      { bond-id: bond-id }
      { available-principal: (- (get available-principal principal-pool) balance) }
    )
    
    ;; Clear investor balance
    (map-delete investor-balances { bond-id: bond-id, investor: investor })
    (map-delete bond-investors { bond-id: bond-id, investor: investor })
    
    ;; Decrement investor count
    (let (
      (count-data (unwrap! (map-get? bond-investor-count { bond-id: bond-id }) err-not-found))
    )
      (map-set bond-investor-count
        { bond-id: bond-id }
        { count: (- (get count count-data) u1) }
      )
    )
    
    (ok balance)
  )
)

;; Close a bond after all redemptions are complete
(define-public (close-bond (bond-id uint))
  (let (
    (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
    (investor-count (default-to u0 (get count (map-get? bond-investor-count { bond-id: bond-id }))))
  )
    ;; Only issuer can close
    (asserts! (is-eq tx-sender (get issuer bond)) err-unauthorized)
    ;; Must be matured
    (asserts! (is-eq (get status bond) status-matured) err-bond-not-matured)
    ;; All investors must have redeemed
    (asserts! (is-eq investor-count u0) err-unauthorized)
    
    ;; Update status
    (map-set bonds
      { bond-id: bond-id }
      (merge bond { status: status-closed })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get bond information
(define-read-only (get-bond-info (bond-id uint))
  (ok (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
)

;; Get investor balance in a bond
(define-read-only (get-investor-balance (bond-id uint) (investor principal))
  (ok (unwrap! (map-get? investor-balances { bond-id: bond-id, investor: investor }) err-not-found))
)

;; Calculate claimable interest for an investor
(define-read-only (get-claimable-interest (bond-id uint) (investor principal))
  (let (
    (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-not-found))
    (investor-data (unwrap! (map-get? investor-balances { bond-id: bond-id, investor: investor }) err-not-found))
    (current-block stacks-block-height)
    (calculated-interest (calculate-interest bond-id investor current-block))
  )
    (ok calculated-interest)
  )
)

;; Get bond status
(define-read-only (get-bond-status (bond-id uint))
  (match (map-get? bonds { bond-id: bond-id })
    bond (ok (get status bond))
    err-not-found
  )
)

;; Get total bonds created
(define-read-only (get-total-bonds)
  (ok (var-get total-bonds-created))
)

;; Get total capital raised across all bonds
(define-read-only (get-total-capital-raised)
  (ok (var-get total-capital-raised))
)

;; Get interest pool balance
(define-read-only (get-interest-pool (bond-id uint))
  (ok (unwrap! (map-get? bond-interest-pool { bond-id: bond-id }) err-not-found))
)

;; Get principal pool balance
(define-read-only (get-principal-pool (bond-id uint))
  (ok (unwrap! (map-get? bond-principal-pool { bond-id: bond-id }) err-not-found))
)

;; Get investor count for a bond
(define-read-only (get-bond-investor-count (bond-id uint))
  (ok (default-to u0 (get count (map-get? bond-investor-count { bond-id: bond-id }))))
)

;; Check if address is investor in bond
(define-read-only (is-investor (bond-id uint) (address principal))
  (ok (default-to false (get is-investor (map-get? bond-investors { bond-id: bond-id, investor: address }))))
)

;; title: renewable-energy-bonds
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

