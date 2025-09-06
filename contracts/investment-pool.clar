;; Real Estate Investment Pool Contract
;; Manages collective investments in real estate properties with transparent fund handling

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-pool-closed (err u104))
(define-constant err-pool-not-funded (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-goal-not-reached (err u108))
(define-constant err-already-distributed (err u109))

;; Investment Pool Structure
(define-map investment-pools
  { pool-id: uint }
  {
    property-address: (string-ascii 100),
    target-amount: uint,
    current-amount: uint,
    minimum-investment: uint,
    maximum-investment: uint,
    pool-status: (string-ascii 20),
    created-at: uint,
    funding-deadline: uint,
    property-manager: principal,
    total-investors: uint,
    property-purchased: bool,
    returns-distributed: bool
  }
)

;; Investor Information
(define-map investor-shares
  { pool-id: uint, investor: principal }
  {
    amount-invested: uint,
    share-percentage: uint,
    investment-date: uint,
    returns-claimed: uint
  }
)

;; Pool Investors List
(define-map pool-investors
  { pool-id: uint, investor-index: uint }
  { investor: principal }
)

;; Pool Statistics
(define-map pool-stats
  { pool-id: uint }
  {
    total-returns: uint,
    property-value: uint,
    rental-income: uint,
    expenses: uint,
    net-profit: uint
  }
)

;; Global State
(define-data-var next-pool-id uint u1)
(define-data-var total-pools-created uint u0)
(define-data-var total-funds-raised uint u0)

;; Read-only functions
(define-read-only (get-pool-info (pool-id uint))
  (map-get? investment-pools { pool-id: pool-id })
)

(define-read-only (get-investor-info (pool-id uint) (investor principal))
  (map-get? investor-shares { pool-id: pool-id, investor: investor })
)

(define-read-only (get-pool-stats (pool-id uint))
  (map-get? pool-stats { pool-id: pool-id })
)

(define-read-only (get-next-pool-id)
  (var-get next-pool-id)
)

(define-read-only (get-total-pools)
  (var-get total-pools-created)
)

(define-read-only (get-total-funds-raised)
  (var-get total-funds-raised)
)

;; Create Investment Pool
(define-public (create-pool
    (property-address (string-ascii 100))
    (target-amount uint)
    (minimum-investment uint)
    (maximum-investment uint)
    (funding-deadline uint)
    (property-manager principal))
  (let (
    (pool-id (var-get next-pool-id))
    (current-block block-height)
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> target-amount u0) err-invalid-amount)
    (asserts! (> funding-deadline current-block) err-invalid-amount)
    (asserts! (<= minimum-investment maximum-investment) err-invalid-amount)
    
    (map-set investment-pools
      { pool-id: pool-id }
      {
        property-address: property-address,
        target-amount: target-amount,
        current-amount: u0,
        minimum-investment: minimum-investment,
        maximum-investment: maximum-investment,
        pool-status: "funding",
        created-at: current-block,
        funding-deadline: funding-deadline,
        property-manager: property-manager,
        total-investors: u0,
        property-purchased: false,
        returns-distributed: false
      }
    )
    
    (map-set pool-stats
      { pool-id: pool-id }
      {
        total-returns: u0,
        property-value: u0,
        rental-income: u0,
        expenses: u0,
        net-profit: u0
      }
    )
    
    (var-set next-pool-id (+ pool-id u1))
    (var-set total-pools-created (+ (var-get total-pools-created) u1))
    
    (ok pool-id)
  )
)

;; Invest in Pool
(define-public (invest-in-pool (pool-id uint) (amount uint))
  (let (
    (pool (unwrap! (get-pool-info pool-id) err-not-found))
    (existing-investment (get-investor-info pool-id tx-sender))
    (current-block block-height)
  )
    (asserts! (is-eq (get pool-status pool) "funding") err-pool-closed)
    (asserts! (<= current-block (get funding-deadline pool)) err-pool-closed)
    (asserts! (>= amount (get minimum-investment pool)) err-invalid-amount)
    (asserts! (<= amount (get maximum-investment pool)) err-invalid-amount)
    (asserts! (<= (+ (get current-amount pool) amount) (get target-amount pool)) err-invalid-amount)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update investor information
    (let (
      (new-amount (match existing-investment
        some-investment (+ (get amount-invested some-investment) amount)
        amount
      ))
      (new-total-amount (+ (get current-amount pool) amount))
      (share-percentage (/ (* new-amount u10000) (get target-amount pool)))
    )
      (map-set investor-shares
        { pool-id: pool-id, investor: tx-sender }
        {
          amount-invested: new-amount,
          share-percentage: share-percentage,
          investment-date: current-block,
          returns-claimed: u0
        }
      )
      
      ;; Update pool information
      (map-set investment-pools
        { pool-id: pool-id }
        (merge pool {
          current-amount: new-total-amount,
          total-investors: (if (is-none existing-investment)
            (+ (get total-investors pool) u1)
            (get total-investors pool)
          )
        })
      )
      
      ;; Add investor to pool investors list if new
      (if (is-none existing-investment)
        (map-set pool-investors
          { pool-id: pool-id, investor-index: (get total-investors pool) }
          { investor: tx-sender }
        )
        true
      )
    )
    
    (var-set total-funds-raised (+ (var-get total-funds-raised) amount))
    (ok amount)
  )
)

;; Close Pool When Funding Goal Reached
(define-public (close-pool-funding (pool-id uint))
  (let (
    (pool (unwrap! (get-pool-info pool-id) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get pool-status pool) "funding") err-pool-closed)
    (asserts! (>= (get current-amount pool) (get target-amount pool)) err-goal-not-reached)
    
    (map-set investment-pools
      { pool-id: pool-id }
      (merge pool { pool-status: "closed" })
    )
    
    (ok true)
  )
)

;; Property Purchase Authorization
(define-public (authorize-property-purchase (pool-id uint) (property-value uint))
  (let (
    (pool (unwrap! (get-pool-info pool-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get property-manager pool)) err-unauthorized)
    (asserts! (is-eq (get pool-status pool) "closed") err-pool-not-funded)
    (asserts! (not (get property-purchased pool)) err-already-distributed)
    
    ;; Transfer funds to property manager for purchase
    (try! (as-contract (stx-transfer? (get current-amount pool) tx-sender (get property-manager pool))))
    
    (map-set investment-pools
      { pool-id: pool-id }
      (merge pool {
        property-purchased: true,
        pool-status: "active"
      })
    )
    
    (map-set pool-stats
      { pool-id: pool-id }
      (merge (default-to
        { total-returns: u0, property-value: u0, rental-income: u0, expenses: u0, net-profit: u0 }
        (get-pool-stats pool-id)
      ) { property-value: property-value })
    )
    
    (ok true)
  )
)

;; Distribute Returns to Investors
(define-public (distribute-returns (pool-id uint) (total-returns uint))
  (let (
    (pool (unwrap! (get-pool-info pool-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get property-manager pool)) err-unauthorized)
    (asserts! (is-eq (get pool-status pool) "active") err-pool-closed)
    (asserts! (> total-returns u0) err-invalid-amount)
    
    ;; Update pool stats
    (let (
      (current-stats (default-to
        { total-returns: u0, property-value: u0, rental-income: u0, expenses: u0, net-profit: u0 }
        (get-pool-stats pool-id)
      ))
    )
      (map-set pool-stats
        { pool-id: pool-id }
        (merge current-stats {
          total-returns: (+ (get total-returns current-stats) total-returns),
          net-profit: (+ (get net-profit current-stats) total-returns)
        })
      )
    )
    
    (ok total-returns)
  )
)

;; Claim Returns (Individual)
(define-public (claim-returns (pool-id uint))
  (let (
    (pool (unwrap! (get-pool-info pool-id) err-not-found))
    (investor-info (unwrap! (get-investor-info pool-id tx-sender) err-not-found))
    (stats (unwrap! (get-pool-stats pool-id) err-not-found))
  )
    (asserts! (is-eq (get pool-status pool) "active") err-pool-closed)
    
    (let (
      (investor-share (get share-percentage investor-info))
      (total-returns (get total-returns stats))
      (investor-returns (/ (* total-returns investor-share) u10000))
      (unclaimed-returns (- investor-returns (get returns-claimed investor-info)))
    )
      (asserts! (> unclaimed-returns u0) err-invalid-amount)
      
      ;; Transfer returns to investor
      (try! (as-contract (stx-transfer? unclaimed-returns tx-sender tx-sender)))
      
      ;; Update claimed returns
      (map-set investor-shares
        { pool-id: pool-id, investor: tx-sender }
        (merge investor-info { returns-claimed: investor-returns })
      )
      
      (ok unclaimed-returns)
    )
  )
)


;; title: investment-pool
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

