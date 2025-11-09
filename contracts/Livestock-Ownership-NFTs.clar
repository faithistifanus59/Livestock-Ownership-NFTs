(define-non-fungible-token livestock uint)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-listing-not-found (err u102))
(define-constant err-token-not-found (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-invalid-percentage (err u105))
(define-constant err-already-co-investor (err u106))

(define-constant err-invalid-parents (err u107))
(define-constant err-self-breeding (err u108))
(define-constant err-offspring-exists (err u109))

(define-constant err-invalid-metric-value (err u111))
(define-constant err-performance-not-found (err u112))

(define-constant err-invalid-premium (err u113))
(define-constant err-no-active-policy (err u114))
(define-constant err-claim-threshold-not-met (err u115))
(define-constant err-insufficient-pool (err u116))


(define-data-var insurance-pool uint u0)
(define-data-var platform-fee-percentage uint u5)

(define-data-var token-id-nonce uint u1)

(define-map livestock-metadata
  uint
  {
    breed: (string-ascii 50),
    age: uint,
    health-score: uint,
    weight: uint,
    location: (string-ascii 100),
    vaccination-date: uint,
    created-at: uint
  }
)

(define-map co-investments
  {token-id: uint, investor: principal}
  {percentage: uint, invested-amount: uint}
)

(define-map investment-totals
  uint
  {total-investors: uint, total-investment: uint}
)

(define-map livestock-for-sale
  uint
  {price: uint, seller: principal}
)

(define-public (mint-livestock 
  (breed (string-ascii 50))
  (age uint)
  (health-score uint)
  (weight uint)
  (location (string-ascii 100))
  (vaccination-date uint)
  (recipient principal))
  (let ((token-id (var-get token-id-nonce)))
    (try! (nft-mint? livestock token-id recipient))
    (map-set livestock-metadata token-id {
      breed: breed,
      age: age,
      health-score: health-score,
      weight: weight,
      location: location,
      vaccination-date: vaccination-date,
      created-at: stacks-block-height
    })
    (var-set token-id-nonce (+ token-id u1))
    (ok token-id)
  )
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender sender) err-not-token-owner)
    (nft-transfer? livestock token-id sender recipient)
  )
)

(define-public (list-for-sale (token-id uint) (price uint))
  (let ((owner (unwrap! (nft-get-owner? livestock token-id) err-token-not-found)))
    (asserts! (is-eq tx-sender owner) err-not-token-owner)
    (map-set livestock-for-sale token-id {price: price, seller: owner})
    (ok true)
  )
)

(define-public (remove-listing (token-id uint))
  (let ((owner (unwrap! (nft-get-owner? livestock token-id) err-token-not-found)))
    (asserts! (is-eq tx-sender owner) err-not-token-owner)
    (map-delete livestock-for-sale token-id)
    (ok true)
  )
)

(define-public (buy-livestock (token-id uint))
  (let (
    (listing (unwrap! (map-get? livestock-for-sale token-id) err-listing-not-found))
    (price (get price listing))
    (seller (get seller listing))
  )
    (try! (stx-transfer? price tx-sender seller))
    (try! (nft-transfer? livestock token-id seller tx-sender))
    (map-delete livestock-for-sale token-id)
    (ok true)
  )
)

(define-public (invest-in-livestock (token-id uint) (percentage uint))
  (let (
    (owner (unwrap! (nft-get-owner? livestock token-id) err-token-not-found))
    (investment-amount (/ (* (stx-get-balance tx-sender) percentage) u100))
    (existing-investment (map-get? co-investments {token-id: token-id, investor: tx-sender}))
  )
    (asserts! (and (> percentage u0) (<= percentage u50)) err-invalid-percentage)
    (asserts! (is-none existing-investment) err-already-co-investor)
    (try! (stx-transfer? investment-amount tx-sender owner))
    (map-set co-investments {token-id: token-id, investor: tx-sender} 
      {percentage: percentage, invested-amount: investment-amount})
    (let ((current-totals (default-to {total-investors: u0, total-investment: u0} 
                                    (map-get? investment-totals token-id))))
      (map-set investment-totals token-id {
        total-investors: (+ (get total-investors current-totals) u1),
        total-investment: (+ (get total-investment current-totals) investment-amount)
      })
    )
    (ok true)
  )
)

(define-public (update-health-score (token-id uint) (new-health-score uint))
  (let ((owner (unwrap! (nft-get-owner? livestock token-id) err-token-not-found))
        (current-metadata (unwrap! (map-get? livestock-metadata token-id) err-token-not-found)))
    (asserts! (is-eq tx-sender owner) err-not-token-owner)
    (map-set livestock-metadata token-id (merge current-metadata {health-score: new-health-score}))
    (ok true)
  )
)

(define-public (update-weight (token-id uint) (new-weight uint))
  (let ((owner (unwrap! (nft-get-owner? livestock token-id) err-token-not-found))
        (current-metadata (unwrap! (map-get? livestock-metadata token-id) err-token-not-found)))
    (asserts! (is-eq tx-sender owner) err-not-token-owner)
    (map-set livestock-metadata token-id (merge current-metadata {weight: new-weight}))
    (ok true)
  )
)

(define-public (update-vaccination-date (token-id uint) (new-vaccination-date uint))
  (let ((owner (unwrap! (nft-get-owner? livestock token-id) err-token-not-found))
        (current-metadata (unwrap! (map-get? livestock-metadata token-id) err-token-not-found)))
    (asserts! (is-eq tx-sender owner) err-not-token-owner)
    (map-set livestock-metadata token-id (merge current-metadata {vaccination-date: new-vaccination-date}))
    (ok true)
  )
)

(define-read-only (get-livestock-metadata (token-id uint))
  (map-get? livestock-metadata token-id)
)

(define-read-only (get-livestock-owner (token-id uint))
  (nft-get-owner? livestock token-id)
)

(define-read-only (get-listing-details (token-id uint))
  (map-get? livestock-for-sale token-id)
)

(define-read-only (get-co-investment (token-id uint) (investor principal))
  (map-get? co-investments {token-id: token-id, investor: investor})
)

(define-read-only (get-investment-totals (token-id uint))
  (map-get? investment-totals token-id)
)

(define-read-only (get-last-token-id)
  (- (var-get token-id-nonce) u1)
)

(define-read-only (get-token-uri (token-id uint))
  (ok none)
)


(define-map breeding-history
  uint
  {
    sire-id: (optional uint),
    dam-id: (optional uint),
    breeding-date: uint,
    recorded-by: principal
  }
)

(define-map offspring-registry
  {sire-id: uint, dam-id: uint}
  (list 50 uint)
)

(define-public (record-breeding 
  (offspring-id uint)
  (sire-id (optional uint))
  (dam-id (optional uint))
  (breeding-date uint))
  (let (
    (offspring-owner (unwrap! (nft-get-owner? livestock offspring-id) err-token-not-found))
    (existing-record (map-get? breeding-history offspring-id))
  )
    (asserts! (is-eq tx-sender offspring-owner) err-not-token-owner)
    (asserts! (is-none existing-record) err-offspring-exists)
    
    (match sire-id
      some-sire 
        (begin
          (unwrap! (nft-get-owner? livestock some-sire) err-invalid-parents)
          (asserts! (not (is-eq some-sire offspring-id)) err-self-breeding)
        )
      true
    )
    
    (match dam-id
      some-dam 
        (begin
          (unwrap! (nft-get-owner? livestock some-dam) err-invalid-parents)
          (asserts! (not (is-eq some-dam offspring-id)) err-self-breeding)
        )
      true
    )
    
    (map-set breeding-history offspring-id {
      sire-id: sire-id,
      dam-id: dam-id,
      breeding-date: breeding-date,
      recorded-by: tx-sender
    })
    
    (if (and (is-some sire-id) (is-some dam-id))
      (let (
        (sire (unwrap-panic sire-id))
        (dam (unwrap-panic dam-id))
        (current-offspring (default-to (list) 
          (map-get? offspring-registry {sire-id: sire, dam-id: dam})))
      )
        (map-set offspring-registry {sire-id: sire, dam-id: dam}
          (unwrap! (as-max-len? (append current-offspring offspring-id) u50) 
                   (err u110)))
      )
      true
    )
    (ok true)
  )
)

(define-read-only (get-breeding-history (token-id uint))
  (map-get? breeding-history token-id)
)

(define-read-only (get-offspring (sire-id uint) (dam-id uint))
  (map-get? offspring-registry {sire-id: sire-id, dam-id: dam-id})
)

(define-read-only (get-siblings (token-id uint))
  (match (map-get? breeding-history token-id)
    some-record
      (match (get sire-id some-record)
        some-sire
          (match (get dam-id some-record)
            some-dam (map-get? offspring-registry {sire-id: some-sire, dam-id: some-dam})
            none
          )
        none
      )
    none
  )
)


(define-map performance-records
  {token-id: uint, record-id: uint}
  {
    metric-type: (string-ascii 20),
    value: uint,
    unit: (string-ascii 10),
    recorded-date: uint,
    notes: (string-ascii 100)
  }
)

(define-map performance-counters
  uint
  uint
)

(define-map performance-analytics
  {token-id: uint, metric-type: (string-ascii 20)}
  {
    total-records: uint,
    sum-values: uint,
    min-value: uint,
    max-value: uint,
    last-updated: uint
  }
)

(define-public (log-performance 
  (token-id uint)
  (metric-type (string-ascii 20))
  (value uint)
  (unit (string-ascii 10))
  (notes (string-ascii 100)))
  (let (
    (owner (unwrap! (nft-get-owner? livestock token-id) err-token-not-found))
    (record-id (default-to u0 (map-get? performance-counters token-id)))
    (current-analytics (map-get? performance-analytics {token-id: token-id, metric-type: metric-type}))
  )
    (asserts! (is-eq tx-sender owner) err-not-token-owner)
    (asserts! (> value u0) err-invalid-metric-value)
    
    (map-set performance-records {token-id: token-id, record-id: record-id} {
      metric-type: metric-type,
      value: value,
      unit: unit,
      recorded-date: stacks-block-height,
      notes: notes
    })
    
    (map-set performance-counters token-id (+ record-id u1))
    
    (match current-analytics
      some-analytics
        (map-set performance-analytics {token-id: token-id, metric-type: metric-type} {
          total-records: (+ (get total-records some-analytics) u1),
          sum-values: (+ (get sum-values some-analytics) value),
          min-value: (if (< value (get min-value some-analytics)) value (get min-value some-analytics)),
          max-value: (if (> value (get max-value some-analytics)) value (get max-value some-analytics)),
          last-updated: stacks-block-height
        })
      (map-set performance-analytics {token-id: token-id, metric-type: metric-type} {
        total-records: u1,
        sum-values: value,
        min-value: value,
        max-value: value,
        last-updated: stacks-block-height
      })
    )
    (ok record-id)
  )
)

(define-read-only (get-performance-record (token-id uint) (record-id uint))
  (map-get? performance-records {token-id: token-id, record-id: record-id})
)

(define-read-only (get-performance-analytics (token-id uint) (metric-type (string-ascii 20)))
  (map-get? performance-analytics {token-id: token-id, metric-type: metric-type})
)

(define-read-only (calculate-performance-average (token-id uint) (metric-type (string-ascii 20)))
  (match (map-get? performance-analytics {token-id: token-id, metric-type: metric-type})
    some-analytics 
      (if (> (get total-records some-analytics) u0)
        (ok (/ (get sum-values some-analytics) (get total-records some-analytics)))
        (err err-performance-not-found))
    (err err-performance-not-found)
  )
)

(define-read-only (get-performance-range (token-id uint) (metric-type (string-ascii 20)))
  (match (map-get? performance-analytics {token-id: token-id, metric-type: metric-type})
    some-analytics 
      (ok {min: (get min-value some-analytics), max: (get max-value some-analytics)})
    (err err-performance-not-found)
  )
)

(define-map insurance-policies
  {token-id: uint, policy-holder: principal}
  {
    coverage-amount: uint,
    premium-paid: uint,
    start-block: uint,
    expiry-block: uint,
    is-active: bool
  }
)

(define-map insurance-claims
  {token-id: uint, claim-id: uint}
  {
    claimer: principal,
    amount: uint,
    health-score-at-claim: uint,
    claim-block: uint,
    approved: bool
  }
)

(define-map claim-counters uint uint)

(define-public (purchase-insurance (token-id uint) (coverage-amount uint) (duration-blocks uint))
  (let (
    (owner (unwrap! (nft-get-owner? livestock token-id) err-token-not-found))
    (premium (/ (* coverage-amount u10) u100))
    (platform-fee (/ (* premium (var-get platform-fee-percentage)) u100))
    (pool-contribution (- premium platform-fee))
  )
    (asserts! (is-eq tx-sender owner) err-not-token-owner)
    (asserts! (> coverage-amount u0) err-invalid-premium)
    (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
    (var-set insurance-pool (+ (var-get insurance-pool) pool-contribution))
    (map-set insurance-policies {token-id: token-id, policy-holder: tx-sender} {
      coverage-amount: coverage-amount,
      premium-paid: premium,
      start-block: stacks-block-height,
      expiry-block: (+ stacks-block-height duration-blocks),
      is-active: true
    })
    (ok true)
  )
)

(define-public (file-insurance-claim (token-id uint))
  (let (
    (metadata (unwrap! (map-get? livestock-metadata token-id) err-token-not-found))
    (policy (unwrap! (map-get? insurance-policies {token-id: token-id, policy-holder: tx-sender}) 
                     err-no-active-policy))
    (health-score (get health-score metadata))
    (coverage (get coverage-amount policy))
    (claim-id (default-to u0 (map-get? claim-counters token-id)))
    (payout (if (<= health-score u30) coverage (/ (* coverage health-score) u100)))
  )
    (asserts! (get is-active policy) err-no-active-policy)
    (asserts! (< stacks-block-height (get expiry-block policy)) err-no-active-policy)
    (asserts! (<= health-score u50) err-claim-threshold-not-met)
    (asserts! (>= (var-get insurance-pool) payout) err-insufficient-pool)
    (try! (as-contract (stx-transfer? payout tx-sender tx-sender)))
    (var-set insurance-pool (- (var-get insurance-pool) payout))
    (map-set insurance-claims {token-id: token-id, claim-id: claim-id} {
      claimer: tx-sender,
      amount: payout,
      health-score-at-claim: health-score,
      claim-block: stacks-block-height,
      approved: true
    })
    (map-set claim-counters token-id (+ claim-id u1))
    (map-set insurance-policies {token-id: token-id, policy-holder: tx-sender}
      (merge policy {is-active: false}))
    (ok payout)
  )
)

(define-read-only (get-insurance-policy (token-id uint) (policy-holder principal))
  (map-get? insurance-policies {token-id: token-id, policy-holder: policy-holder})
)

(define-read-only (get-insurance-claim (token-id uint) (claim-id uint))
  (map-get? insurance-claims {token-id: token-id, claim-id: claim-id})
)

(define-read-only (get-pool-balance)
  (ok (var-get insurance-pool))
)

(define-constant err-badge-already-earned (err u117))
(define-constant err-criteria-not-met (err u118))

(define-map livestock-badges
  {token-id: uint, badge-type: (string-ascii 30)}
  {
    earned-at: uint,
    criteria-value: uint,
    awarded-by: principal
  }
)

(define-map badge-counts
  uint
  {
    total-badges: uint,
    excellence-badges: uint,
    longevity-badges: uint,
    breeding-badges: uint,
    health-badges: uint
  }
)

(define-public (award-badge (token-id uint) (badge-type (string-ascii 30)))
  (let (
    (owner (unwrap! (nft-get-owner? livestock token-id) err-token-not-found))
    (metadata (unwrap! (map-get? livestock-metadata token-id) err-token-not-found))
    (existing-badge (map-get? livestock-badges {token-id: token-id, badge-type: badge-type}))
    (current-counts (default-to {total-badges: u0, excellence-badges: u0, longevity-badges: u0, breeding-badges: u0, health-badges: u0}
                                (map-get? badge-counts token-id)))
  )
    (asserts! (is-none existing-badge) err-badge-already-earned)
    
    (let (
      (criteria-met 
        (if (is-eq badge-type "health-champion")
          (>= (get health-score metadata) u90)
          (if (is-eq badge-type "weight-champion")
            (>= (get weight metadata) u800)
            (if (is-eq badge-type "veteran")
              (>= (get age metadata) u60)
              (if (is-eq badge-type "well-maintained")
                (and (>= (get health-score metadata) u75) (< (- stacks-block-height (get vaccination-date metadata)) u500))
                (if (is-eq badge-type "prolific-breeder")
                  (match (get-breeding-history token-id)
                    breeding-record (is-some (get sire-id breeding-record))
                    false)
                  false))))))
      (criteria-value
        (if (is-eq badge-type "health-champion") (get health-score metadata)
          (if (is-eq badge-type "weight-champion") (get weight metadata)
            (if (is-eq badge-type "veteran") (get age metadata)
              (if (is-eq badge-type "well-maintained") (get health-score metadata)
                u1)))))
    )
      (asserts! criteria-met err-criteria-not-met)
      
      (map-set livestock-badges {token-id: token-id, badge-type: badge-type} {
        earned-at: stacks-block-height,
        criteria-value: criteria-value,
        awarded-by: tx-sender
      })
      
      (map-set badge-counts token-id {
        total-badges: (+ (get total-badges current-counts) u1),
        excellence-badges: (+ (get excellence-badges current-counts) 
          (if (or (is-eq badge-type "health-champion") (is-eq badge-type "weight-champion")) u1 u0)),
        longevity-badges: (+ (get longevity-badges current-counts)
          (if (is-eq badge-type "veteran") u1 u0)),
        breeding-badges: (+ (get breeding-badges current-counts)
          (if (is-eq badge-type "prolific-breeder") u1 u0)),
        health-badges: (+ (get health-badges current-counts)
          (if (is-eq badge-type "well-maintained") u1 u0))
      })
      (ok true)
    )
  )
)

(define-read-only (get-badge (token-id uint) (badge-type (string-ascii 30)))
  (map-get? livestock-badges {token-id: token-id, badge-type: badge-type})
)

(define-read-only (get-badge-counts (token-id uint))
  (map-get? badge-counts token-id)
)

(define-read-only (has-badge (token-id uint) (badge-type (string-ascii 30)))
  (is-some (map-get? livestock-badges {token-id: token-id, badge-type: badge-type}))
)