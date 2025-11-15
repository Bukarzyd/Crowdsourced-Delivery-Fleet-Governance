(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-REGISTERED (err u102))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-PROPOSAL-EXPIRED (err u105))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u106))
(define-constant ERR-PROPOSAL-ALREADY-EXECUTED (err u107))
(define-constant ERR-INSUFFICIENT-BALANCE (err u108))
(define-constant ERR-INVALID-AMOUNT (err u109))
(define-constant ERR-NO-PROFITS (err u110))
(define-constant ERR-PENALTY-ACTIVE (err u111))

(define-constant VOTING-PERIOD u1440)
(define-constant PROPOSAL-THRESHOLD u50)
(define-constant BONUS-STREAK-THRESHOLD u10)
(define-constant PENALTY-THRESHOLD u5)
(define-constant MAX-BONUS-MULTIPLIER u150)
(define-constant PENALTY-MULTIPLIER u50)
(define-constant PENALTY-DURATION u144)

(define-data-var proposal-nonce uint u0)
(define-data-var total-agents uint u0)
(define-data-var profit-pool uint u0)
(define-data-var base-delivery-price uint u1000000)
(define-data-var platform-fee-percentage uint u10)

(define-map agents 
  principal 
  {
    registered-at: uint,
    deliveries-completed: uint,
    reputation-score: uint,
    last-claim-block: uint,
    total-earned: uint,
    success-streak: uint,
    failure-count: uint,
    penalty-end-block: uint,
    performance-multiplier: uint
  }
)

(define-map proposals
  uint
  {
    proposer: principal,
    proposal-type: (string-ascii 20),
    new-value: uint,
    votes-for: uint,
    votes-against: uint,
    end-block: uint,
    executed: bool,
    description: (string-ascii 256)
  }
)

(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote: bool }
)

(define-map agent-votes
  principal
  uint
)

(define-private (is-agent (address principal))
  (is-some (map-get? agents address))
)

(define-private (get-voting-power (agent principal))
  (let ((agent-data (unwrap! (map-get? agents agent) u0)))
    (+ u1 (/ (get deliveries-completed agent-data) u10))
  )
)

(define-public (register-agent)
  (let ((sender tx-sender))
    (asserts! (not (is-agent sender)) ERR-ALREADY-REGISTERED)
    (map-set agents sender {
      registered-at: stacks-block-height,
      deliveries-completed: u0,
      reputation-score: u100,
      last-claim-block: stacks-block-height,
      total-earned: u0,
      success-streak: u0,
      failure-count: u0,
      penalty-end-block: u0,
      performance-multiplier: u100
    })
    (var-set total-agents (+ (var-get total-agents) u1))
    (ok true)
  )
)

(define-private (calculate-bonus-multiplier (streak uint))
  (if (>= streak BONUS-STREAK-THRESHOLD)
    (let ((bonus-points (/ (* (- streak BONUS-STREAK-THRESHOLD) u5) u1)))
      (if (> (+ u100 bonus-points) MAX-BONUS-MULTIPLIER)
        MAX-BONUS-MULTIPLIER
        (+ u100 bonus-points)
      )
    )
    u100
  )
)

(define-public (complete-delivery)
  (let (
    (sender tx-sender)
    (agent-data (unwrap! (map-get? agents sender) ERR-NOT-REGISTERED))
    (new-streak (+ (get success-streak agent-data) u1))
    (new-multiplier (calculate-bonus-multiplier new-streak))
  )
    (asserts! (> stacks-block-height (get penalty-end-block agent-data)) ERR-PENALTY-ACTIVE)
    (map-set agents sender (merge agent-data {
      deliveries-completed: (+ (get deliveries-completed agent-data) u1),
      reputation-score: (+ (get reputation-score agent-data) u10),
      success-streak: new-streak,
      failure-count: u0,
      performance-multiplier: new-multiplier
    }))
    (ok true)
  )
)

(define-public (report-delivery-failure (agent principal))
  (let (
    (agent-data (unwrap! (map-get? agents agent) ERR-NOT-REGISTERED))
    (new-failures (+ (get failure-count agent-data) u1))
  )
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (if (>= new-failures PENALTY-THRESHOLD)
      (map-set agents agent (merge agent-data {
        success-streak: u0,
        failure-count: new-failures,
        penalty-end-block: (+ stacks-block-height PENALTY-DURATION),
        performance-multiplier: PENALTY-MULTIPLIER,
        reputation-score: (if (> (get reputation-score agent-data) u20)
          (- (get reputation-score agent-data) u20)
          u0
        )
      }))
      (map-set agents agent (merge agent-data {
        success-streak: u0,
        failure-count: new-failures
      }))
    )
    (ok true)
  )
)

(define-public (create-proposal (proposal-type (string-ascii 20)) (new-value uint) (description (string-ascii 256)))
  (let (
    (sender tx-sender)
    (proposal-id (var-get proposal-nonce))
  )
    (asserts! (is-agent sender) ERR-NOT-REGISTERED)
    (map-set proposals proposal-id {
      proposer: sender,
      proposal-type: proposal-type,
      new-value: new-value,
      votes-for: u0,
      votes-against: u0,
      end-block: (+ stacks-block-height VOTING-PERIOD),
      executed: false,
      description: description
    })
    (var-set proposal-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let (
    (sender tx-sender)
    (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    (voting-power (get-voting-power sender))
  )
    (asserts! (is-agent sender) ERR-NOT-REGISTERED)
    (asserts! (< stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
    (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: sender })) ERR-ALREADY-VOTED)
    
    (map-set proposal-votes { proposal-id: proposal-id, voter: sender } { vote: vote-for })
    
    (if vote-for
      (map-set proposals proposal-id (merge proposal {
        votes-for: (+ (get votes-for proposal) voting-power)
      }))
      (map-set proposals proposal-id (merge proposal {
        votes-against: (+ (get votes-against proposal) voting-power)
      }))
    )
    (ok true)
  )
)

(define-public (execute-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
  )
    (asserts! (>= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
    (asserts! (not (get executed proposal)) ERR-PROPOSAL-ALREADY-EXECUTED)
    (asserts! (> (get votes-for proposal) (get votes-against proposal)) ERR-PROPOSAL-NOT-PASSED)
    (asserts! (>= (* (get votes-for proposal) u100) (* total-votes PROPOSAL-THRESHOLD)) ERR-PROPOSAL-NOT-PASSED)
    
    (if (is-eq (get proposal-type proposal) "delivery-price")
      (var-set base-delivery-price (get new-value proposal))
      (if (is-eq (get proposal-type proposal) "platform-fee")
        (var-set platform-fee-percentage (get new-value proposal))
        true
      )
    )
    
    (map-set proposals proposal-id (merge proposal { executed: true }))
    (ok true)
  )
)

(define-public (deposit-profits)
  (let (
    (amount (stx-get-balance tx-sender))
  )
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set profit-pool (+ (var-get profit-pool) amount))
    (ok true)
  )
)

(define-public (claim-profits)
  (let (
    (sender tx-sender)
    (agent-data (unwrap! (map-get? agents sender) ERR-NOT-REGISTERED))
    (total-pool (var-get profit-pool))
    (total-deliveries (get-total-deliveries))
    (agent-deliveries (get deliveries-completed agent-data))
    (blocks-since-claim (- stacks-block-height (get last-claim-block agent-data)))
    (multiplier (get performance-multiplier agent-data))
  )
    (asserts! (> total-pool u0) ERR-NO-PROFITS)
    (asserts! (> agent-deliveries u0) ERR-INVALID-AMOUNT)
    
    (let (
      (agent-share (/ (* total-pool agent-deliveries) total-deliveries))
      (base-claimable (/ (* agent-share blocks-since-claim) VOTING-PERIOD))
      (claimable (/ (* base-claimable multiplier) u100))
    )
      (asserts! (> claimable u0) ERR-INVALID-AMOUNT)
      (asserts! (>= total-pool claimable) ERR-INSUFFICIENT-BALANCE)
      
      (try! (as-contract (stx-transfer? claimable tx-sender sender)))
      (var-set profit-pool (- total-pool claimable))
      
      (map-set agents sender (merge agent-data {
        last-claim-block: stacks-block-height,
        total-earned: (+ (get total-earned agent-data) claimable)
      }))
      
      (ok claimable)
    )
  )
)

(define-read-only (get-agent-info (agent principal))
  (map-get? agents agent)
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
  (is-some (map-get? proposal-votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (get-delivery-price)
  (var-get base-delivery-price)
)

(define-read-only (get-platform-fee)
  (var-get platform-fee-percentage)
)

(define-read-only (get-profit-pool)
  (var-get profit-pool)
)

(define-read-only (get-total-agents)
  (var-get total-agents)
)

(define-read-only (get-agent-voting-power (agent principal))
  (ok (get-voting-power agent))
)

(define-private (get-total-deliveries)
  u1
)

(define-read-only (get-proposal-status (proposal-id uint))
  (let ((proposal (map-get? proposals proposal-id)))
    (match proposal
      prop (ok {
        is-active: (< stacks-block-height (get end-block prop)),
        is-passed: (> (get votes-for prop) (get votes-against prop)),
        is-executed: (get executed prop),
        votes-for: (get votes-for prop),
        votes-against: (get votes-against prop)
      })
      ERR-PROPOSAL-NOT-FOUND
    )
  )
)

(define-read-only (get-agent-performance (agent principal))
  (let ((agent-data (map-get? agents agent)))
    (match agent-data
      data (ok {
        success-streak: (get success-streak data),
        failure-count: (get failure-count data),
        performance-multiplier: (get performance-multiplier data),
        penalty-end-block: (get penalty-end-block data),
        is-penalized: (< stacks-block-height (get penalty-end-block data))
      })
      ERR-NOT-REGISTERED
    )
  )
)

(define-read-only (calculate-potential-earnings (agent principal))
  (let ((agent-data (map-get? agents agent)))
    (match agent-data
      data (let (
        (total-pool (var-get profit-pool))
        (total-deliveries (get-total-deliveries))
        (agent-deliveries (get deliveries-completed data))
        (multiplier (get performance-multiplier data))
        (blocks-since-claim (- stacks-block-height (get last-claim-block data)))
      )
        (if (and (> total-pool u0) (> agent-deliveries u0))
          (let (
            (agent-share (/ (* total-pool agent-deliveries) total-deliveries))
            (base-claimable (/ (* agent-share blocks-since-claim) VOTING-PERIOD))
            (claimable (/ (* base-claimable multiplier) u100))
          )
            (ok claimable)
          )
          (ok u0)
        )
      )
      ERR-NOT-REGISTERED
    )
  )
)
