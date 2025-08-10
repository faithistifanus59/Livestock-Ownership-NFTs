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