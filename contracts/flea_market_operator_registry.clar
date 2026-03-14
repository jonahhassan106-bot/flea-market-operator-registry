;; title: flea_market_operator_registry
;; version: 1.0.0
;; summary: Smart contract for Flea Market Operator Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u403)
(define-constant ERR-ALREADY-REGISTERED u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var operator-count uint u0)
(define-data-var registration-fee uint u5000000)

(define-map operators
  { operator-id: uint }
  {
    address: principal,
    name: (string-ascii 100),
    location: (string-ascii 200),
    registered-at: uint,
    active: bool,
    license-number: (string-ascii 50)
  }
)

(define-map operator-by-address
  { address: principal }
  { operator-id: uint }
)

(define-map market-slots
  { operator-id: uint }
  {
    slot-count: uint,
    available-slots: uint,
    daily-rate: uint
  }
)

(define-public (register-operator (name (string-ascii 100)) (location (string-ascii 200)) (license (string-ascii 50)))
  (let ((operator-id (+ (var-get operator-count) u1)))
    (if (is-some (map-get? operator-by-address { address: tx-sender }))
      (err ERR-ALREADY-REGISTERED)
      (begin
        (map-set operators
          { operator-id: operator-id }
          {
            address: tx-sender,
            name: name,
            location: location,
            registered-at: burn-block-height,
            active: true,
            license-number: license
          }
        )
        (map-set operator-by-address
          { address: tx-sender }
          { operator-id: operator-id }
        )
        (var-set operator-count operator-id)
        (ok operator-id)
      )
    )
  )
)

(define-public (deactivate-operator (operator-id uint))
  (match (map-get? operators { operator-id: operator-id })
    operator (if (is-eq (get address operator) tx-sender)
      (begin
        (map-set operators
          { operator-id: operator-id }
          (merge operator { active: false })
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (update-market-slots (operator-id uint) (slot-count uint) (daily-rate uint))
  (match (map-get? operators { operator-id: operator-id })
    operator (if (is-eq (get address operator) tx-sender)
      (begin
        (map-set market-slots
          { operator-id: operator-id }
          {
            slot-count: slot-count,
            available-slots: slot-count,
            daily-rate: daily-rate
          }
        )
        (ok true)
      )
      (err ERR-UNAUTHORIZED)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-public (book-market-slot (operator-id uint))
  (match (map-get? market-slots { operator-id: operator-id })
    slots (if (> (get available-slots slots) u0)
      (begin
        (map-set market-slots
          { operator-id: operator-id }
          (merge slots { available-slots: (- (get available-slots slots) u1) })
        )
        (ok true)
      )
      (err u503)
    )
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-operator-info (operator-id uint))
  (map-get? operators { operator-id: operator-id })
)

(define-read-only (get-operator-by-address (address principal))
  (match (map-get? operator-by-address { address: address })
    result (map-get? operators { operator-id: (get operator-id result) })
    none
  )
)

(define-read-only (get-available-slots (operator-id uint))
  (match (map-get? market-slots { operator-id: operator-id })
    slots (ok (get available-slots slots))
    (err ERR-NOT-FOUND)
  )
)
