(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_ALREADY_REGISTERED (err u101))
(define-constant ERR_NOT_REGISTERED (err u102))
(define-constant ERR_INSUFFICIENT_YIELD (err u103))
(define-constant ERR_DISTRIBUTION_ACTIVE (err u104))
(define-constant ERR_NO_YIELD_AVAILABLE (err u105))
(define-constant ERR_INVALID_AMOUNT (err u106))

(define-constant TIER_BASIC u100)
(define-constant TIER_STANDARD u150)
(define-constant TIER_PREMIUM u200)
(define-constant ERR_INVALID_TIER (err u107))

(define-data-var total-yield-pool uint u0)
(define-data-var current-distribution-round uint u0)
(define-data-var distribution-interval uint u144)
(define-data-var last-distribution-block uint u0)
(define-data-var ubi-amount uint u100)
(define-data-var active-recipients uint u0)

(define-map Recipients principal
  {
    registered: bool,
    last-claim-round: uint,
    total-received: uint
  })

(define-map YieldSources principal
  {
    active: bool,
    total-contributed: uint
  })

(define-map RoundData uint
  {
    total-distributed: uint,
    recipients-count: uint,
    block-height: uint
  })

(define-public (register-recipient)
  (let ((existing-recipient (map-get? Recipients tx-sender)))
    (if (is-some existing-recipient)
      ERR_ALREADY_REGISTERED
      (begin
        (map-set Recipients tx-sender
          {
            registered: true,
            last-claim-round: u0,
            total-received: u0
          })
        (var-set active-recipients (+ (var-get active-recipients) u1))
        (ok true)))))

(define-public (unregister-recipient)
  (let ((recipient-data (unwrap! (map-get? Recipients tx-sender) ERR_NOT_REGISTERED)))
    (map-delete Recipients tx-sender)
    (var-set active-recipients (- (var-get active-recipients) u1))
    (ok true)))

(define-public (add-yield (amount uint))
  (if (> amount u0)
    (begin
      (var-set total-yield-pool (+ (var-get total-yield-pool) amount))
      (map-set YieldSources tx-sender
        {
          active: true,
          total-contributed: (+ 
            (default-to u0 (get total-contributed (map-get? YieldSources tx-sender)))
            amount)
        })
      (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
      (ok true))
    ERR_INVALID_AMOUNT))

(define-public (distribute-ubi)
  (let (
    (current-block stacks-block-height)
    (blocks-since-last (- current-block (var-get last-distribution-block)))
    (recipients-count (var-get active-recipients))
    (distribution-amount (var-get ubi-amount))
    (total-needed (* recipients-count distribution-amount))
    (current-pool (var-get total-yield-pool))
  )
    (if (>= blocks-since-last (var-get distribution-interval))
      (if (>= current-pool total-needed)
        (begin
          (var-set current-distribution-round (+ (var-get current-distribution-round) u1))
          (var-set last-distribution-block current-block)
          (var-set total-yield-pool (- current-pool total-needed))
          (map-set RoundData (var-get current-distribution-round)
            {
              total-distributed: total-needed,
              recipients-count: recipients-count,
              block-height: current-block
            })
          (ok (var-get current-distribution-round)))
        ERR_INSUFFICIENT_YIELD)
      ERR_DISTRIBUTION_ACTIVE)))

(define-public (claim-ubi)
  (let (
    (recipient-data (unwrap! (map-get? Recipients tx-sender) ERR_NOT_REGISTERED))
    (current-round (var-get current-distribution-round))
    (last-claim (get last-claim-round recipient-data))
    (distribution-amount (var-get ubi-amount))
  )
    (if (> current-round last-claim)
      (begin
        (map-set Recipients tx-sender
          {
            registered: true,
            last-claim-round: current-round,
            total-received: (+ (get total-received recipient-data) distribution-amount)
          })
        (try! (as-contract (stx-transfer? distribution-amount tx-sender tx-sender)))
        (ok distribution-amount))
      (err u0))))

(define-public (set-ubi-amount (new-amount uint))
  (if (is-eq tx-sender CONTRACT_OWNER)
    (begin
      (var-set ubi-amount new-amount)
      (ok true))
    ERR_NOT_AUTHORIZED))

(define-public (set-distribution-interval (new-interval uint))
  (if (is-eq tx-sender CONTRACT_OWNER)
    (begin
      (var-set distribution-interval new-interval)
      (ok true))
    ERR_NOT_AUTHORIZED))

(define-public (emergency-withdraw (amount uint))
  (if (is-eq tx-sender CONTRACT_OWNER)
    (let ((current-pool (var-get total-yield-pool)))
      (if (<= amount current-pool)
        (begin
          (var-set total-yield-pool (- current-pool amount))
          (try! (as-contract (stx-transfer? amount tx-sender CONTRACT_OWNER)))
          (ok true))
        ERR_INSUFFICIENT_YIELD))
    ERR_NOT_AUTHORIZED))

(define-read-only (get-recipient-data (recipient principal))
  (map-get? Recipients recipient))

(define-read-only (get-yield-source-data (source principal))
  (map-get? YieldSources source))

(define-read-only (get-round-data (round uint))
  (map-get? RoundData round))

(define-read-only (get-pool-stats)
  {
    total-yield-pool: (var-get total-yield-pool),
    current-round: (var-get current-distribution-round),
    active-recipients: (var-get active-recipients),
    ubi-amount: (var-get ubi-amount),
    distribution-interval: (var-get distribution-interval),
    last-distribution-block: (var-get last-distribution-block)
  })

(define-read-only (can-distribute)
  (let (
    (current-block stacks-block-height)
    (blocks-since-last (- current-block (var-get last-distribution-block)))
    (recipients-count (var-get active-recipients))
    (distribution-amount (var-get ubi-amount))
    (total-needed (* recipients-count distribution-amount))
    (current-pool (var-get total-yield-pool))
  )
    {
      interval-met: (>= blocks-since-last (var-get distribution-interval)),
      sufficient-funds: (>= current-pool total-needed),
      blocks-remaining: (if (>= blocks-since-last (var-get distribution-interval)) u0 (- (var-get distribution-interval) blocks-since-last))
    }))

(define-read-only (get-claimable-amount (recipient principal))
  (match (map-get? Recipients recipient)
    recipient-data
    (let (
      (current-round (var-get current-distribution-round))
      (last-claim (get last-claim-round recipient-data))
    )
      (if (> current-round last-claim)
        (var-get ubi-amount)
        u0))
    u0))


(define-map RecipientTiers principal uint)

(define-map TierStats uint
  {
    recipients-count: uint,
    total-distributed: uint
  })

(define-public (set-recipient-tier (recipient principal) (tier-multiplier uint))
  (if (is-eq tx-sender CONTRACT_OWNER)
    (if (or (is-eq tier-multiplier TIER_BASIC) 
            (is-eq tier-multiplier TIER_STANDARD) 
            (is-eq tier-multiplier TIER_PREMIUM))
      (begin
        (map-set RecipientTiers recipient tier-multiplier)
        (ok true))
      ERR_INVALID_TIER)
    ERR_NOT_AUTHORIZED))

(define-public (claim-ubi-with-tier)
  (let (
    (recipient-data (unwrap! (map-get? Recipients tx-sender) ERR_NOT_REGISTERED))
    (current-round (var-get current-distribution-round))
    (last-claim (get last-claim-round recipient-data))
    (base-amount (var-get ubi-amount))
    (tier-multiplier (default-to TIER_BASIC (map-get? RecipientTiers tx-sender)))
    (tier-amount (/ (* base-amount tier-multiplier) u100))
  )
    (if (> current-round last-claim)
      (begin
        (map-set Recipients tx-sender
          {
            registered: true,
            last-claim-round: current-round,
            total-received: (+ (get total-received recipient-data) tier-amount)
          })
        (map-set TierStats tier-multiplier
          {
            recipients-count: (+ (default-to u0 (get recipients-count (map-get? TierStats tier-multiplier))) u1),
            total-distributed: (+ (default-to u0 (get total-distributed (map-get? TierStats tier-multiplier))) tier-amount)
          })
        (try! (as-contract (stx-transfer? tier-amount tx-sender tx-sender)))
        (ok tier-amount))
      (err u0))))

(define-read-only (get-recipient-tier (recipient principal))
  (default-to TIER_BASIC (map-get? RecipientTiers recipient)))

(define-read-only (get-tier-stats (tier-multiplier uint))
  (map-get? TierStats tier-multiplier))

(define-read-only (get-claimable-with-tier (recipient principal))
  (match (map-get? Recipients recipient)
    recipient-data
    (let (
      (current-round (var-get current-distribution-round))
      (last-claim (get last-claim-round recipient-data))
      (tier-multiplier (default-to TIER_BASIC (map-get? RecipientTiers recipient)))
    )
      (if (> current-round last-claim)
        (/ (* (var-get ubi-amount) tier-multiplier) u100)
        u0))
    u0))


(define-map YieldSourceReputation principal
  {
    reputation-score: uint,
    contribution-count: uint,
    last-contribution-block: uint,
    average-contribution: uint,
    consistency-score: uint
  })

(define-map ReputationLeaderboard uint principal)

(define-data-var leaderboard-size uint u0)
(define-data-var total-reputation-points uint u0)

(define-private (calculate-consistency-score (contribution-count uint) (blocks-since-last uint))
  (let ((recency-bonus (if (<= blocks-since-last u144) u50 u0))
        (frequency-score (if (>= contribution-count u10) u100 (* contribution-count u10))))
    (+ frequency-score recency-bonus)))

(define-private (update-reputation (source principal) (amount uint))
  (let ((current-data (default-to {reputation-score: u0, contribution-count: u0, last-contribution-block: u0, average-contribution: u0, consistency-score: u0}
                                   (map-get? YieldSourceReputation source)))
        (new-count (+ (get contribution-count current-data) u1))
        (new-total (+ (* (get average-contribution current-data) (get contribution-count current-data)) amount))
        (new-average (/ new-total new-count))
        (blocks-since (- stacks-block-height (get last-contribution-block current-data)))
        (new-consistency (calculate-consistency-score new-count blocks-since))
        (new-reputation (+ (/ amount u10) new-consistency)))
    (begin
      (map-set YieldSourceReputation source
        {
          reputation-score: new-reputation,
          contribution-count: new-count,
          last-contribution-block: stacks-block-height,
          average-contribution: new-average,
          consistency-score: new-consistency
        })
      (var-set total-reputation-points (+ (var-get total-reputation-points) new-reputation))
      true)))

(define-public (record-yield-contribution (amount uint))
  (begin
    (update-reputation tx-sender amount)
    (ok true)))

(define-read-only (get-source-reputation (source principal))
  (map-get? YieldSourceReputation source))

(define-read-only (get-reputation-rank (source principal))
  (match (map-get? YieldSourceReputation source)
    source-data
    (let ((score (get reputation-score source-data))
          (total-points (var-get total-reputation-points)))
      {
        reputation-score: score,
        percentage-of-total: (if (> total-points u0) (/ (* score u10000) total-points) u0),
        reliability-rating: (if (>= (get consistency-score source-data) u100) "excellent" 
                            (if (>= (get consistency-score source-data) u50) "good" "fair"))
      })
    {reputation-score: u0, percentage-of-total: u0, reliability-rating: "unranked"}))

(define-read-only (get-top-contributors (limit uint))
  (ok {
    total-tracked-sources: (var-get leaderboard-size),
    total-reputation-points: (var-get total-reputation-points)
  }))