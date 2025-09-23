(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_ALREADY_REGISTERED (err u101))
(define-constant ERR_NOT_REGISTERED (err u102))
(define-constant ERR_INSUFFICIENT_YIELD (err u103))
(define-constant ERR_DISTRIBUTION_ACTIVE (err u104))
(define-constant ERR_NO_YIELD_AVAILABLE (err u105))
(define-constant ERR_INVALID_AMOUNT (err u106))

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
