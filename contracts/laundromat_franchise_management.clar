;; title: laundromat_franchise_management
;; version: 1.0.0
;; summary: Smart contract for Laundromat Franchise Management

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-INSUFFICIENT-BALANCE u402)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var next-franchise-id uint u0)
(define-data-var total-revenue uint u0)

(define-map franchises
  { franchise-id: uint }
  {
    owner: principal,
    location: (string-ascii 100),
    status: (string-ascii 20),
    monthly-revenue: uint,
    machines-count: uint,
    created-at: uint,
    last-updated: uint
  }
)

(define-map franchise-balances
  { franchise-id: uint }
  { balance: uint }
)

(define-map machine-maintenance
  { machine-id: uint }
  {
    franchise-id: uint,
    last-service: uint,
    service-cost: uint,
    status: (string-ascii 20)
  }
)

(define-public (register-franchise (location (string-ascii 100)) (machine-count uint))
  (let
    (
      (franchise-id (var-get next-franchise-id))
    )
    (if (is-eq machine-count u0)
      (err ERR-INVALID-INPUT)
      (begin
        (map-set franchises
          { franchise-id: franchise-id }
          {
            owner: tx-sender,
            location: location,
            status: "active",
            monthly-revenue: u0,
            machines-count: machine-count,
            created-at: burn-block-height,
            last-updated: burn-block-height
          }
        )
        (map-set franchise-balances
          { franchise-id: franchise-id }
          { balance: u0 }
        )
        (var-set next-franchise-id (+ franchise-id u1))
        (ok franchise-id)
      )
    )
  )
)

(define-public (record-revenue (franchise-id uint) (amount uint))
  (let
    (
      (franchise (map-get? franchises { franchise-id: franchise-id }))
    )
    (match franchise
      franchise-data
      (if (is-eq (get owner franchise-data) tx-sender)
        (begin
          (map-set franchises
            { franchise-id: franchise-id }
            (merge franchise-data
              {
                monthly-revenue: (+ (get monthly-revenue franchise-data) amount),
                last-updated: burn-block-height
              }
            )
          )
          (var-set total-revenue (+ (var-get total-revenue) amount))
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (schedule-maintenance (machine-id uint) (franchise-id uint) (cost uint))
  (let
    (
      (franchise (map-get? franchises { franchise-id: franchise-id }))
    )
    (match franchise
      franchise-data
      (if (is-eq (get owner franchise-data) tx-sender)
        (begin
          (map-set machine-maintenance
            { machine-id: machine-id }
            {
              franchise-id: franchise-id,
              last-service: burn-block-height,
              service-cost: cost,
              status: "scheduled"
            }
          )
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (suspend-franchise (franchise-id uint))
  (let
    (
      (franchise (map-get? franchises { franchise-id: franchise-id }))
    )
    (if (is-eq tx-sender CONTRACT-OWNER)
      (match franchise
        franchise-data
        (begin
          (map-set franchises
            { franchise-id: franchise-id }
            (merge franchise-data { status: "suspended", last-updated: burn-block-height })
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
      (err ERR-UNAUTHORIZED)
    )
  )
)

(define-public (deposit-to-franchise (franchise-id uint) (amount uint))
  (let
    (
      (balance-data (map-get? franchise-balances { franchise-id: franchise-id }))
    )
    (match balance-data
      current-balance
      (begin
        (map-set franchise-balances
          { franchise-id: franchise-id }
          { balance: (+ (get balance current-balance) amount) }
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-franchise-details (franchise-id uint))
  (map-get? franchises { franchise-id: franchise-id })
)

(define-read-only (get-franchise-balance (franchise-id uint))
  (map-get? franchise-balances { franchise-id: franchise-id })
)

(define-read-only (get-total-revenue)
  (ok (var-get total-revenue))
)
