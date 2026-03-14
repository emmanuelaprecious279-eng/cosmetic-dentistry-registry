;; title: cosmetic_dentistry_registry
;; version: 1.0.0
;; summary: Smart contract for Cosmetic Dentistry Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var registry-owner principal tx-sender)
(define-data-var total-dentists uint u0)

(define-map dentists
  { dentist-id: uint }
  {
    address: principal,
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    specialization: (string-ascii 100),
    rating: uint,
    review-count: uint,
    registration-block: uint,
    is-active: bool
  }
)

(define-map patient-reviews
  { review-id: uint }
  {
    dentist-id: uint,
    patient: principal,
    rating: uint,
    review-text: (string-ascii 500),
    timestamp: uint
  }
)

(define-map dentist-by-address
  { address: principal }
  { dentist-id: uint }
)

(define-read-only (get-dentist (dentist-id uint))
  (map-get? dentists { dentist-id: dentist-id })
)

(define-read-only (get-dentist-by-address (address principal))
  (match (map-get? dentist-by-address { address: address })
    dentist-info (ok dentist-info)
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (get-total-dentists)
  (ok (var-get total-dentists))
)

(define-public (register-dentist (name (string-ascii 100)) (license-number (string-ascii 50)) (specialization (string-ascii 100)))
  (let
    (
      (new-id (+ (var-get total-dentists) u1))
      (caller tx-sender)
    )
    (match (map-get? dentist-by-address { address: caller })
      existing (err ERR-ALREADY-EXISTS)
      (begin
        (map-set dentists
          { dentist-id: new-id }
          {
            address: caller,
            name: name,
            license-number: license-number,
            specialization: specialization,
            rating: u0,
            review-count: u0,
            registration-block: burn-block-height,
            is-active: true
          }
        )
        (map-set dentist-by-address { address: caller } { dentist-id: new-id })
        (var-set total-dentists new-id)
        (ok new-id)
      )
    )
  )
)

(define-public (submit-review (dentist-id uint) (rating uint) (review-text (string-ascii 500)))
  (let
    (
      (review-id (+ (var-get total-dentists) burn-block-height))
    )
    (if (or (< rating u1) (> rating u5))
      (err ERR-INVALID-INPUT)
      (match (map-get? dentists { dentist-id: dentist-id })
        dentist-info
        (begin
          (map-set patient-reviews
            { review-id: review-id }
            {
              dentist-id: dentist-id,
              patient: tx-sender,
              rating: rating,
              review-text: review-text,
              timestamp: burn-block-height
            }
          )
          (ok review-id)
        )
        (err ERR-NOT-FOUND)
      )
    )
  )
)

(define-public (update-dentist-status (dentist-id uint) (is-active bool))
  (let ((caller tx-sender))
    (if (not (is-eq caller (var-get registry-owner)))
      (err ERR-UNAUTHORIZED)
      (match (map-get? dentists { dentist-id: dentist-id })
        dentist-info
        (begin
          (map-set dentists
            { dentist-id: dentist-id }
            (merge dentist-info { is-active: is-active })
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
    )
  )
)

(define-public (deregister-dentist (dentist-id uint))
  (let ((caller tx-sender))
    (match (map-get? dentists { dentist-id: dentist-id })
      dentist-info
      (if (not (is-eq caller (get address dentist-info)))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set dentists
            { dentist-id: dentist-id }
            (merge dentist-info { is-active: false })
          )
          (ok true)
        )
      )
      (err ERR-NOT-FOUND)
    )
  )
)
