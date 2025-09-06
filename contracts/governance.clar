;; Real Estate Crowdfunding Governance Contract
;; Decentralized governance system for property investment decisions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-proposal (err u204))
(define-constant err-voting-closed (err u205))
(define-constant err-already-voted (err u206))
(define-constant err-quorum-not-met (err u207))
(define-constant err-proposal-not-passed (err u208))
(define-constant err-proposal-already-executed (err u209))
(define-constant err-invalid-vote (err u210))
(define-constant err-insufficient-voting-power (err u211))

;; Governance Proposal Structure
(define-map governance-proposals
  { proposal-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    proposal-type: (string-ascii 50),
    target-pool: uint,
    voting-start: uint,
    voting-end: uint,
    quorum-threshold: uint,
    approval-threshold: uint,
    votes-for: uint,
    votes-against: uint,
    total-votes: uint,
    proposal-status: (string-ascii 20),
    executed: bool,
    created-at: uint
  }
)

;; Voter Information
(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  {
    vote-choice: bool,
    voting-power: uint,
    vote-timestamp: uint
  }
)

;; Governance Members (Investors with voting rights)
(define-map governance-members
  { member: principal }
  {
    voting-power: uint,
    proposals-created: uint,
    votes-cast: uint,
    member-since: uint,
    active: bool
  }
)

;; Pool Governance Settings
(define-map pool-governance-config
  { pool-id: uint }
  {
    min-proposal-threshold: uint,
    default-quorum: uint,
    default-approval-threshold: uint,
    voting-period: uint,
    proposal-delay: uint,
    governance-active: bool
  }
)

;; Proposal Categories
(define-map proposal-categories
  { category: (string-ascii 50) }
  {
    min-voting-power: uint,
    special-quorum: uint,
    description: (string-ascii 200)
  }
)

;; Global State
(define-data-var next-proposal-id uint u1)
(define-data-var total-proposals uint u0)
(define-data-var total-members uint u0)
(define-data-var governance-enabled bool true)

;; Read-only functions
(define-read-only (get-proposal (proposal-id uint))
  (map-get? governance-proposals { proposal-id: proposal-id })
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-member-info (member principal))
  (map-get? governance-members { member: member })
)

(define-read-only (get-pool-governance (pool-id uint))
  (map-get? pool-governance-config { pool-id: pool-id })
)

(define-read-only (get-proposal-category (category (string-ascii 50)))
  (map-get? proposal-categories { category: category })
)

(define-read-only (get-next-proposal-id)
  (var-get next-proposal-id)
)

(define-read-only (get-total-proposals)
  (var-get total-proposals)
)

(define-read-only (is-governance-enabled)
  (var-get governance-enabled)
)

;; Initialize Governance Member
(define-public (add-governance-member (member principal) (voting-power uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> voting-power u0) err-invalid-proposal)
    
    (map-set governance-members
      { member: member }
      {
        voting-power: voting-power,
        proposals-created: u0,
        votes-cast: u0,
        member-since: block-height,
        active: true
      }
    )
    
    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

;; Configure Pool Governance
(define-public (setup-pool-governance
    (pool-id uint)
    (min-proposal-threshold uint)
    (default-quorum uint)
    (default-approval-threshold uint)
    (voting-period uint)
    (proposal-delay uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (> default-quorum u0) (<= default-quorum u10000)) err-invalid-proposal)
    (asserts! (and (> default-approval-threshold u0) (<= default-approval-threshold u10000)) err-invalid-proposal)
    
    (map-set pool-governance-config
      { pool-id: pool-id }
      {
        min-proposal-threshold: min-proposal-threshold,
        default-quorum: default-quorum,
        default-approval-threshold: default-approval-threshold,
        voting-period: voting-period,
        proposal-delay: proposal-delay,
        governance-active: true
      }
    )
    
    (ok true)
  )
)

;; Create Proposal Category
(define-public (create-proposal-category
    (category (string-ascii 50))
    (min-voting-power uint)
    (special-quorum uint)
    (description (string-ascii 200)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (get-proposal-category category)) err-already-exists)
    
    (map-set proposal-categories
      { category: category }
      {
        min-voting-power: min-voting-power,
        special-quorum: special-quorum,
        description: description
      }
    )
    
    (ok true)
  )
)

;; Submit Governance Proposal
(define-public (submit-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type (string-ascii 50))
    (target-pool uint)
    (voting-period uint)
    (custom-quorum (optional uint))
    (custom-approval-threshold (optional uint)))
  (let (
    (proposal-id (var-get next-proposal-id))
    (member-info (unwrap! (get-member-info tx-sender) err-unauthorized))
    (pool-config (unwrap! (get-pool-governance target-pool) err-not-found))
    (category-info (get-proposal-category proposal-type))
    (current-block block-height)
  )
    (asserts! (var-get governance-enabled) err-unauthorized)
    (asserts! (get active member-info) err-unauthorized)
    (asserts! (get governance-active pool-config) err-unauthorized)
    (asserts! (>= (get voting-power member-info) (get min-proposal-threshold pool-config)) err-insufficient-voting-power)
    
    ;; Check category-specific requirements
    (match category-info
      some-category (asserts! (>= (get voting-power member-info) (get min-voting-power some-category)) err-insufficient-voting-power)
      true
    )
    
    (let (
      (quorum-threshold (default-to (get default-quorum pool-config) custom-quorum))
      (approval-threshold (default-to (get default-approval-threshold pool-config) custom-approval-threshold))
      (voting-start (+ current-block (get proposal-delay pool-config)))
      (voting-end (+ voting-start voting-period))
    )
      (map-set governance-proposals
        { proposal-id: proposal-id }
        {
          title: title,
          description: description,
          proposer: tx-sender,
          proposal-type: proposal-type,
          target-pool: target-pool,
          voting-start: voting-start,
          voting-end: voting-end,
          quorum-threshold: quorum-threshold,
          approval-threshold: approval-threshold,
          votes-for: u0,
          votes-against: u0,
          total-votes: u0,
          proposal-status: "pending",
          executed: false,
          created-at: current-block
        }
      )
      
      ;; Update member stats
      (map-set governance-members
        { member: tx-sender }
        (merge member-info { proposals-created: (+ (get proposals-created member-info) u1) })
      )
      
      (var-set next-proposal-id (+ proposal-id u1))
      (var-set total-proposals (+ (var-get total-proposals) u1))
      
      (ok proposal-id)
    )
  )
)

;; Cast Vote on Proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) err-not-found))
    (member-info (unwrap! (get-member-info tx-sender) err-unauthorized))
    (existing-vote (get-vote proposal-id tx-sender))
    (current-block block-height)
  )
    (asserts! (get active member-info) err-unauthorized)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (>= current-block (get voting-start proposal)) err-voting-closed)
    (asserts! (<= current-block (get voting-end proposal)) err-voting-closed)
    (asserts! (is-eq (get proposal-status proposal) "pending") err-voting-closed)
    
    (let (
      (voting-power (get voting-power member-info))
      (new-votes-for (if vote-for
        (+ (get votes-for proposal) voting-power)
        (get votes-for proposal)
      ))
      (new-votes-against (if vote-for
        (get votes-against proposal)
        (+ (get votes-against proposal) voting-power)
      ))
      (new-total-votes (+ (get total-votes proposal) voting-power))
    )
      ;; Record the vote
      (map-set proposal-votes
        { proposal-id: proposal-id, voter: tx-sender }
        {
          vote-choice: vote-for,
          voting-power: voting-power,
          vote-timestamp: current-block
        }
      )
      
      ;; Update proposal vote counts
      (map-set governance-proposals
        { proposal-id: proposal-id }
        (merge proposal {
          votes-for: new-votes-for,
          votes-against: new-votes-against,
          total-votes: new-total-votes
        })
      )
      
      ;; Update member stats
      (map-set governance-members
        { member: tx-sender }
        (merge member-info { votes-cast: (+ (get votes-cast member-info) u1) })
      )
      
      (ok voting-power)
    )
  )
)

;; Finalize Proposal (Check results and update status)
(define-public (finalize-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) err-not-found))
    (current-block block-height)
  )
    (asserts! (> current-block (get voting-end proposal)) err-voting-closed)
    (asserts! (is-eq (get proposal-status proposal) "pending") err-proposal-already-executed)
    
    (let (
      (quorum-met (>= (* (get total-votes proposal) u10000)
                     (* (get quorum-threshold proposal) (get-total-voting-power (get target-pool proposal)))))
      (proposal-passed (and quorum-met
                           (>= (* (get votes-for proposal) u10000)
                              (* (get approval-threshold proposal) (get total-votes proposal)))))
    )
      (map-set governance-proposals
        { proposal-id: proposal-id }
        (merge proposal {
          proposal-status: (if proposal-passed "passed" "failed")
        })
      )
      
      (ok proposal-passed)
    )
  )
)

;; Execute Approved Proposal
(define-public (execute-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) err-not-found))
  )
    (asserts! (is-eq (get proposal-status proposal) "passed") err-proposal-not-passed)
    (asserts! (not (get executed proposal)) err-proposal-already-executed)
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get proposer proposal))) err-unauthorized)
    
    ;; Mark as executed (actual execution logic would be implemented based on proposal type)
    (map-set governance-proposals
      { proposal-id: proposal-id }
      (merge proposal { executed: true })
    )
    
    (ok true)
  )
)

;; Helper function to calculate total voting power for a pool
(define-private (get-total-voting-power (pool-id uint))
  ;; This would be calculated based on investment shares in the pool
  ;; For now, returning a default value - in practice, this would integrate with investment-pool contract
  u10000
)

;; Update Member Voting Power
(define-public (update-member-voting-power (member principal) (new-voting-power uint))
  (let (
    (member-info (unwrap! (get-member-info member) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set governance-members
      { member: member }
      (merge member-info { voting-power: new-voting-power })
    )
    
    (ok true)
  )
)

;; Disable/Enable Governance
(define-public (toggle-governance (enabled bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set governance-enabled enabled)
    (ok enabled)
  )
)

;; Emergency Proposal Cancellation
(define-public (cancel-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) err-not-found))
  )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get proposer proposal))) err-unauthorized)
    (asserts! (not (get executed proposal)) err-proposal-already-executed)
    
    (map-set governance-proposals
      { proposal-id: proposal-id }
      (merge proposal { proposal-status: "cancelled" })
    )
    
    (ok true)
  )
)

;; Get Proposal Status Summary
(define-read-only (get-proposal-summary (proposal-id uint))
  (let (
    (proposal (unwrap! (get-proposal proposal-id) err-not-found))
  )
    (ok {
      title: (get title proposal),
      status: (get proposal-status proposal),
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      total-votes: (get total-votes proposal),
      quorum-threshold: (get quorum-threshold proposal),
      approval-threshold: (get approval-threshold proposal),
      voting-end: (get voting-end proposal),
      executed: (get executed proposal)
    })
  )
)


;; title: governance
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

