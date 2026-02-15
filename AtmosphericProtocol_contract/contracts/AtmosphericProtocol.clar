;; AtmosphericProtocol
;; Atmospheric-focused voting platform for ecological initiative prioritization
;; with immutable impact assessment oracles and transparent capital distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-voting-closed (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-already-executed (err u107))
(define-constant err-not-approved (err u108))
(define-constant err-oracle-exists (err u109))

;; Data Variables
(define-data-var proposal-nonce uint u0)
(define-data-var oracle-nonce uint u0)
(define-data-var voting-period uint u1440) ;; blocks (~10 days)
(define-data-var min-quorum uint u100) ;; minimum votes required

;; Data Maps

;; Ecological Initiatives/Proposals
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    funding-requested: uint,
    votes-for: uint,
    votes-against: uint,
    start-block: uint,
    end-block: uint,
    executed: bool,
    approved: bool
  }
)

;; Track voter participation
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, weight: uint }
)

;; Impact Assessment Oracles (immutable once submitted)
(define-map impact-oracles
  { oracle-id: uint }
  {
    proposal-id: uint,
    assessor: principal,
    carbon-offset: int, ;; CO2 reduction in tons (negative = reduction)
    biodiversity-score: uint, ;; 0-100 scale
    air-quality-index: uint, ;; 0-500 scale
    assessment-timestamp: uint,
    metadata-uri: (string-ascii 200),
    verified: bool
  }
)

;; Oracle verifiers (authorized assessors)
(define-map oracle-verifiers
  { assessor: principal }
  { authorized: bool, assessments-count: uint }
)

;; Capital distribution tracking
(define-map distributions
  { proposal-id: uint }
  {
    total-allocated: uint,
    disbursed: uint,
    recipient: principal,
    milestones-completed: uint,
    total-milestones: uint
  }
)

;; Funding pool
(define-data-var total-pool uint u0)

;; Public Functions

;; Create a new ecological initiative proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (funding-requested uint))
  (let
    (
      (proposal-id (var-get proposal-nonce))
      (start-block stacks-block-height)
      (end-block (+ stacks-block-height (var-get voting-period)))
    )
    (asserts! (> funding-requested u0) err-invalid-amount)
    (map-set proposals
      { proposal-id: proposal-id }
      {
        proposer: tx-sender,
        title: title,
        description: description,
        funding-requested: funding-requested,
        votes-for: u0,
        votes-against: u0,
        start-block: start-block,
        end-block: end-block,
        executed: false,
        approved: false
      }
    )
    (var-set proposal-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (voter-weight u1) ;; Can be extended to weighted voting
    )
    ;; Check voting period
    (asserts! (< stacks-block-height (get end-block proposal)) err-voting-closed)
    (asserts! (>= stacks-block-height (get start-block proposal)) err-voting-closed)

    ;; Check if already voted
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
              err-already-voted)

    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-for, weight: voter-weight }
    )

    ;; Update proposal vote counts
    (if vote-for
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-for: (+ (get votes-for proposal) voter-weight) })
      )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-against: (+ (get votes-against proposal) voter-weight) })
      )
    )
    (ok true)
  )
)

;; Submit impact assessment (oracle function)
(define-public (submit-impact-assessment
    (proposal-id uint)
    (carbon-offset int)
    (biodiversity-score uint)
    (air-quality-index uint)
    (metadata-uri (string-ascii 200)))
  (let
    (
      (oracle-id (var-get oracle-nonce))
      (verifier (unwrap! (map-get? oracle-verifiers { assessor: tx-sender }) err-unauthorized))
    )
    ;; Only authorized oracle verifiers can submit assessments
    (asserts! (get authorized verifier) err-unauthorized)
    (asserts! (is-some (map-get? proposals { proposal-id: proposal-id })) err-not-found)

    ;; Store immutable impact assessment
    (map-set impact-oracles
      { oracle-id: oracle-id }
      {
        proposal-id: proposal-id,
        assessor: tx-sender,
        carbon-offset: carbon-offset,
        biodiversity-score: biodiversity-score,
        air-quality-index: air-quality-index,
        assessment-timestamp: stacks-block-height,
        metadata-uri: metadata-uri,
        verified: true
      }
    )

    ;; Update assessor's count
    (map-set oracle-verifiers
      { assessor: tx-sender }
      (merge verifier { assessments-count: (+ (get assessments-count verifier) u1) })
    )

    (var-set oracle-nonce (+ oracle-id u1))
    (ok oracle-id)
  )
)

;; Finalize proposal after voting period
(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
      (approved (and
                  (>= total-votes (var-get min-quorum))
                  (> (get votes-for proposal) (get votes-against proposal))))
    )
    ;; Check voting period has ended
    (asserts! (>= stacks-block-height (get end-block proposal)) err-voting-closed)
    (asserts! (not (get executed proposal)) err-already-executed)

    ;; Update proposal status
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { executed: true, approved: approved })
    )

    ;; Initialize distribution if approved
    (if approved
      (begin
        (map-set distributions
          { proposal-id: proposal-id }
          {
            total-allocated: (get funding-requested proposal),
            disbursed: u0,
            recipient: (get proposer proposal),
            milestones-completed: u0,
            total-milestones: u5 ;; Default 5 milestones
          }
        )
        (ok { approved: true, proposal-id: proposal-id })
      )
      (ok { approved: false, proposal-id: proposal-id })
    )
  )
)

;; Contribute to funding pool
(define-public (contribute-to-pool (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set total-pool (+ (var-get total-pool) amount))
    (ok amount)
  )
)

;; Disburse funds for approved proposal milestone
(define-public (disburse-milestone (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-not-found))
      (distribution (unwrap! (map-get? distributions { proposal-id: proposal-id }) err-not-found))
      (milestone-amount (/ (get total-allocated distribution) (get total-milestones distribution)))
    )
    ;; Only contract owner can disburse (can be extended to DAO governance)
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get approved proposal) err-not-approved)
    (asserts! (< (get milestones-completed distribution) (get total-milestones distribution)) err-already-executed)
    (asserts! (>= (var-get total-pool) milestone-amount) err-insufficient-funds)

    ;; Transfer funds
    (try! (as-contract (stx-transfer? milestone-amount tx-sender (get recipient distribution))))

    ;; Update distribution tracking
    (map-set distributions
      { proposal-id: proposal-id }
      (merge distribution {
        disbursed: (+ (get disbursed distribution) milestone-amount),
        milestones-completed: (+ (get milestones-completed distribution) u1)
      })
    )

    (var-set total-pool (- (var-get total-pool) milestone-amount))
    (ok milestone-amount)
  )
)

;; Admin: Authorize oracle verifier
(define-public (authorize-oracle-verifier (assessor principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? oracle-verifiers { assessor: assessor })) err-oracle-exists)
    (map-set oracle-verifiers
      { assessor: assessor }
      { authorized: true, assessments-count: u0 }
    )
    (ok true)
  )
)

;; Admin: Revoke oracle verifier
(define-public (revoke-oracle-verifier (assessor principal))
  (let
    (
      (verifier (unwrap! (map-get? oracle-verifiers { assessor: assessor }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set oracle-verifiers
      { assessor: assessor }
      (merge verifier { authorized: false })
    )
    (ok true)
  )
)

;; Admin: Update voting period
(define-public (set-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set voting-period new-period)
    (ok true)
  )
)

;; Admin: Update minimum quorum
(define-public (set-min-quorum (new-quorum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set min-quorum new-quorum)
    (ok true)
  )
)

;; Read-Only Functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get impact oracle assessment
(define-read-only (get-impact-assessment (oracle-id uint))
  (map-get? impact-oracles { oracle-id: oracle-id })
)

;; Get distribution details
(define-read-only (get-distribution (proposal-id uint))
  (map-get? distributions { proposal-id: proposal-id })
)

;; Check if address is authorized oracle
(define-read-only (is-oracle-authorized (assessor principal))
  (match (map-get? oracle-verifiers { assessor: assessor })
    verifier (get authorized verifier)
    false
  )
)

;; Get total funding pool
(define-read-only (get-total-pool)
  (ok (var-get total-pool))
)

;; Get voting period
(define-read-only (get-voting-period)
  (ok (var-get voting-period))
)

;; Get minimum quorum
(define-read-only (get-min-quorum)
  (ok (var-get min-quorum))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
  (ok (var-get proposal-nonce))
)

;; Get current oracle assessment count
(define-read-only (get-oracle-count)
  (ok (var-get oracle-nonce))
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (ok (and
                   (>= stacks-block-height (get start-block proposal))
                   (< stacks-block-height (get end-block proposal))
                   (not (get executed proposal))))
    err-not-found
  )
)

;; Get proposal voting results
(define-read-only (get-voting-results (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal (ok {
      votes-for: (get votes-for proposal),
      votes-against: (get votes-against proposal),
      total-votes: (+ (get votes-for proposal) (get votes-against proposal)),
      approved: (get approved proposal),
      executed: (get executed proposal)
    })
    err-not-found
  )
)
