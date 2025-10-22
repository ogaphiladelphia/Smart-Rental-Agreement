;; Property Performance Analytics (independent)
;; Clarity v3

(define-constant ERR-UNAUTHORIZED u100)
(define-constant ERR-NOT-FOUND u101)
(define-constant ERR-ALREADY-REGISTERED u102)
(define-constant ERR-DIV-BY-ZERO u103)
(define-constant ERR-INVALID u104)

(define-constant YEAR_NIGHTS u365)
(define-constant ONE_HUNDRED_PERCENT_BPS u10000)

(define-map properties
  {id: uint}
  {
    owner: principal,
    valuation: uint,               ;; in micro-STX
    nights-available: uint,        ;; total nights in current period
    nights-occupied: uint,         ;; occupied nights in current period
    rent-income: uint,             ;; cumulative rent income in current period (ustx)
    payments-total: uint,
    payments-on-time: uint,
    payments-late: uint
  }
)

(define-read-only (is-owner (id uint) (who principal))
  (match (map-get? properties {id: id})
    record (is-eq who (get owner record))
    false
  )
)

(define-read-only (ensure-exists (id uint))
  (if (is-some (map-get? properties {id: id})) (ok true) (err ERR-NOT-FOUND))
)

(define-public (register-property (id uint) (valuation uint) (nights-available uint))
  (begin
    (if (or (is-some (map-get? properties {id: id})) (is-eq nights-available u0))
      (err ERR-ALREADY-REGISTERED)
      (begin
        (map-set properties
          {id: id}
          {
            owner: tx-sender,
            valuation: valuation,
            nights-available: nights-available,
            nights-occupied: u0,
            rent-income: u0,
            payments-total: u0,
            payments-on-time: u0,
            payments-late: u0
          }
        )
        (ok true)
      )
    )
  )
)

(define-public (update-valuation (id uint) (new-valuation uint))
  (begin
    (try! (ensure-exists id))
    (if (not (is-owner id tx-sender))
      (err ERR-UNAUTHORIZED)
      (begin
        (map-set properties
          {id: id}
          (let ((p (unwrap-panic (map-get? properties {id: id}))))
            {
              owner: (get owner p),
              valuation: new-valuation,
              nights-available: (get nights-available p),
              nights-occupied: (get nights-occupied p),
              rent-income: (get rent-income p),
              payments-total: (get payments-total p),
              payments-on-time: (get payments-on-time p),
              payments-late: (get payments-late p)
            }
          )
        )
        (ok true)
      )
    )
  )
)

(define-public (set-available-nights (id uint) (nights uint))
  (begin
    (try! (ensure-exists id))
    (if (not (is-owner id tx-sender))
      (err ERR-UNAUTHORIZED)
      (let ((p (unwrap-panic (map-get? properties {id: id}))))
        (if (or (is-eq nights u0) (< nights (get nights-occupied p)))
          (err ERR-INVALID)
          (begin
            (map-set properties
              {id: id}
              {
                owner: (get owner p),
                valuation: (get valuation p),
                nights-available: nights,
                nights-occupied: (get nights-occupied p),
                rent-income: (get rent-income p),
                payments-total: (get payments-total p),
                payments-on-time: (get payments-on-time p),
                payments-late: (get payments-late p)
              }
            )
            (ok true)
          )
        )
      )
    )
  )
)

(define-public (record-booking (id uint) (nights uint))
  (begin
    (try! (ensure-exists id))
    (if (not (is-owner id tx-sender))
      (err ERR-UNAUTHORIZED)
      (let ((p (unwrap-panic (map-get? properties {id: id}))))
        (let (
          (new-occupied (+ (get nights-occupied p) nights))
          (available (get nights-available p))
        )
          (if (> new-occupied available)
            (err ERR-INVALID)
            (begin
              (map-set properties
                {id: id}
                {
                  owner: (get owner p),
                  valuation: (get valuation p),
                  nights-available: available,
                  nights-occupied: new-occupied,
                  rent-income: (get rent-income p),
                  payments-total: (get payments-total p),
                  payments-on-time: (get payments-on-time p),
                  payments-late: (get payments-late p)
                }
              )
              (ok true)
            )
          )
        )
      )
    )
  )
)

(define-public (record-payment (id uint) (amount uint) (on-time bool))
  (begin
    (try! (ensure-exists id))
    (if (not (is-owner id tx-sender))
      (err ERR-UNAUTHORIZED)
      (let ((p (unwrap-panic (map-get? properties {id: id}))))
        (map-set properties
          {id: id}
          {
            owner: (get owner p),
            valuation: (get valuation p),
            nights-available: (get nights-available p),
            nights-occupied: (get nights-occupied p),
            rent-income: (+ (get rent-income p) amount),
            payments-total: (+ (get payments-total p) u1),
            payments-on-time: (+ (get payments-on-time p) (if on-time u1 u0)),
            payments-late: (+ (get payments-late p) (if on-time u0 u1))
          }
        )
        (ok true)
      )
    )
  )
)

(define-public (reset-period (id uint))
  (begin
    (try! (ensure-exists id))
    (if (not (is-owner id tx-sender))
      (err ERR-UNAUTHORIZED)
      (let ((p (unwrap-panic (map-get? properties {id: id}))))
        (map-set properties
          {id: id}
          {
            owner: (get owner p),
            valuation: (get valuation p),
            nights-available: u0,
            nights-occupied: u0,
            rent-income: u0,
            payments-total: u0,
            payments-on-time: u0,
            payments-late: u0
          }
        )
        (ok true)
      )
    )
  )
)

(define-read-only (get-property (id uint))
  (map-get? properties {id: id})
)

(define-read-only (calc-occupancy-bps (id uint))
  (match (map-get? properties {id: id})
    p (let ((avail (get nights-available p)))
         (if (is-eq avail u0)
           (err ERR-DIV-BY-ZERO)
           (ok (/ (* (get nights-occupied p) ONE_HUNDRED_PERCENT_BPS) avail))
         )
       )
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (calc-rental-yield-bps (id uint))
  (match (map-get? properties {id: id})
    p (let (
          (avail (get nights-available p))
          (income (get rent-income p))
          (valuation (get valuation p))
        )
        (if (or (is-eq avail u0) (is-eq valuation u0))
          (err ERR-DIV-BY-ZERO)
          (let (
              (annual-income (/ (* income YEAR_NIGHTS) avail))
            )
            (ok (/ (* annual-income ONE_HUNDRED_PERCENT_BPS) valuation))
          )
        )
      )
    (err ERR-NOT-FOUND)
  )
)

(define-read-only (calc-payment-score-bps (id uint))
  (match (map-get? properties {id: id})
    p (let ((total (get payments-total p)))
         (if (is-eq total u0)
           (ok u0)
           (ok (/ (* (get payments-on-time p) ONE_HUNDRED_PERCENT_BPS) total))
         )
       )
    (err ERR-NOT-FOUND)
  )
)
