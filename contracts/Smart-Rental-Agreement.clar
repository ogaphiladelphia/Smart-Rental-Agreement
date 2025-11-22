(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_ALREADY_EXISTS (err u101))
(define-constant ERR_NOT_FOUND (err u102))
(define-constant ERR_INVALID_AMOUNT (err u103))
(define-constant ERR_LEASE_EXPIRED (err u104))
(define-constant ERR_LEASE_NOT_STARTED (err u105))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u106))
(define-constant ERR_LEASE_ALREADY_TERMINATED (err u107))
(define-constant ERR_DEPOSIT_NOT_PAID (err u108))
(define-constant ERR_RENT_OVERDUE (err u109))
(define-constant ERR_REQUEST_NOT_FOUND (err u110))
(define-constant ERR_REQUEST_ALREADY_COMPLETED (err u111))
(define-constant ERR_INSPECTION_EXISTS (err u112))
(define-constant ERR_INSPECTION_NOT_FOUND (err u113))
(define-constant ERR_INVALID_RATING (err u114))

(define-map rental-agreements
    { agreement-id: uint }
    {
        landlord: principal,
        tenant: principal,
        rent-amount: uint,
        security-deposit: uint,
        lease-start: uint,
        lease-end: uint,
        deposit-paid: bool,
        terminated: bool,
        created-at: uint,
    }
)

(define-map rent-payments
    {
        agreement-id: uint,
        month: uint,
        year: uint,
    }
    {
        amount: uint,
        paid-at: uint,
        late-fee: uint,
    }
)

(define-map deposit-refunds
    { agreement-id: uint }
    {
        amount: uint,
        deductions: uint,
        refunded: bool,
        refund-reason: (string-ascii 256),
    }
)

(define-map agreement-disputes
    { agreement-id: uint }
    {
        raised-by: principal,
        dispute-type: (string-ascii 64),
        description: (string-ascii 512),
        resolved: bool,
        resolution: (string-ascii 512),
    }
)

(define-map maintenance-requests
    {
        agreement-id: uint,
        request-id: uint,
    }
    {
        requested-by: principal,
        issue-type: (string-ascii 64),
        description: (string-ascii 512),
        priority: (string-ascii 16),
        status: (string-ascii 16),
        created-at: uint,
        completed-at: uint,
        landlord-response: (string-ascii 512),
    }
)

(define-map property-inspections
    {
        agreement-id: uint,
        inspection-id: uint,
    }
    {
        inspector: principal,
        inspection-type: (string-ascii 32),
        overall-rating: uint,
        room-ratings: (list 10 {
            room: (string-ascii 32),
            rating: uint,
        }),
        damages-found: (string-ascii 1024),
        photo-hashes: (list 20 (string-ascii 64)),
        inspection-date: uint,
        notes: (string-ascii 512),
    }
)

(define-data-var next-agreement-id uint u1)
(define-data-var next-request-id uint u1)
(define-data-var next-inspection-id uint u1)

(define-read-only (get-agreement (agreement-id uint))
    (map-get? rental-agreements { agreement-id: agreement-id })
)

(define-read-only (get-rent-payment
        (agreement-id uint)
        (month uint)
        (year uint)
    )
    (map-get? rent-payments {
        agreement-id: agreement-id,
        month: month,
        year: year,
    })
)

(define-read-only (get-deposit-refund (agreement-id uint))
    (map-get? deposit-refunds { agreement-id: agreement-id })
)

(define-read-only (get-dispute (agreement-id uint))
    (map-get? agreement-disputes { agreement-id: agreement-id })
)

(define-read-only (get-maintenance-request
        (agreement-id uint)
        (request-id uint)
    )
    (map-get? maintenance-requests {
        agreement-id: agreement-id,
        request-id: request-id,
    })
)

(define-read-only (get-inspection
        (agreement-id uint)
        (inspection-id uint)
    )
    (map-get? property-inspections {
        agreement-id: agreement-id,
        inspection-id: inspection-id,
    })
)

(define-read-only (is-lease-active (agreement-id uint))
    (match (get-agreement agreement-id)
        agreement (let (
                (current-block stacks-block-height)
                (lease-start (get lease-start agreement))
                (lease-end (get lease-end agreement))
                (terminated (get terminated agreement))
            )
            (and
                (>= current-block lease-start)
                (<= current-block lease-end)
                (not terminated)
            )
        )
        false
    )
)

(define-public (create-maintenance-request
        (agreement-id uint)
        (issue-type (string-ascii 64))
        (description (string-ascii 512))
        (priority (string-ascii 16))
    )
    (match (get-agreement agreement-id)
        agreement (let (
                (tenant (get tenant agreement))
                (request-id (var-get next-request-id))
                (current-block stacks-block-height)
            )
            (asserts! (is-eq tx-sender tenant) ERR_NOT_AUTHORIZED)
            (asserts! (is-lease-active agreement-id) ERR_LEASE_EXPIRED)

            (map-set maintenance-requests {
                agreement-id: agreement-id,
                request-id: request-id,
            } {
                requested-by: tx-sender,
                issue-type: issue-type,
                description: description,
                priority: priority,
                status: "pending",
                created-at: current-block,
                completed-at: u0,
                landlord-response: "",
            })

            (var-set next-request-id (+ request-id u1))
            (ok request-id)
        )
        ERR_NOT_FOUND
    )
)

(define-public (respond-to-maintenance-request
        (agreement-id uint)
        (request-id uint)
        (response (string-ascii 512))
        (new-status (string-ascii 16))
    )
    (match (get-agreement agreement-id)
        agreement (let (
                (landlord (get landlord agreement))
                (request-exists (get-maintenance-request agreement-id request-id))
            )
            (asserts! (is-eq tx-sender landlord) ERR_NOT_AUTHORIZED)
            (asserts! (is-some request-exists) ERR_REQUEST_NOT_FOUND)

            (match request-exists
                request (let (
                        (current-status (get status request))
                        (current-block stacks-block-height)
                        (completed-at (if (is-eq new-status "completed")
                            current-block
                            u0
                        ))
                    )
                    (asserts! (not (is-eq current-status "completed"))
                        ERR_REQUEST_ALREADY_COMPLETED
                    )

                    (map-set maintenance-requests {
                        agreement-id: agreement-id,
                        request-id: request-id,
                    }
                        (merge request {
                            status: new-status,
                            completed-at: completed-at,
                            landlord-response: response,
                        })
                    )

                    (ok true)
                )
                ERR_REQUEST_NOT_FOUND
            )
        )
        ERR_NOT_FOUND
    )
)

(define-read-only (calculate-late-fee
        (rent-amount uint)
        (days-late uint)
    )
    (if (<= days-late u0)
        u0
        (/ (* rent-amount days-late) u100)
    )
)

(define-read-only (get-current-month-year)
    (let (
            (current-block stacks-block-height)
            (blocks-per-month u4320)
            (months-since-genesis (/ current-block blocks-per-month))
        )
        {
            month: (+ (mod months-since-genesis u12) u1),
            year: (+ (/ months-since-genesis u12) u2021),
        }
    )
)

(define-public (create-rental-agreement
        (tenant principal)
        (rent-amount uint)
        (security-deposit uint)
        (lease-duration-blocks uint)
    )
    (let (
            (agreement-id (var-get next-agreement-id))
            (current-block stacks-block-height)
            (lease-end (+ current-block lease-duration-blocks))
        )
        (asserts! (> rent-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (> security-deposit u0) ERR_INVALID_AMOUNT)
        (asserts! (> lease-duration-blocks u0) ERR_INVALID_AMOUNT)
        (asserts! (is-none (get-agreement agreement-id)) ERR_ALREADY_EXISTS)

        (map-set rental-agreements { agreement-id: agreement-id } {
            landlord: tx-sender,
            tenant: tenant,
            rent-amount: rent-amount,
            security-deposit: security-deposit,
            lease-start: current-block,
            lease-end: lease-end,
            deposit-paid: false,
            terminated: false,
            created-at: current-block,
        })

        (var-set next-agreement-id (+ agreement-id u1))
        (ok agreement-id)
    )
)

(define-public (pay-security-deposit (agreement-id uint))
    (match (get-agreement agreement-id)
        agreement (let (
                (tenant (get tenant agreement))
                (deposit-amount (get security-deposit agreement))
                (deposit-paid (get deposit-paid agreement))
            )
            (asserts! (is-eq tx-sender tenant) ERR_NOT_AUTHORIZED)
            (asserts! (not deposit-paid) ERR_ALREADY_EXISTS)

            (try! (stx-transfer? deposit-amount tx-sender (as-contract tx-sender)))

            (map-set rental-agreements { agreement-id: agreement-id }
                (merge agreement { deposit-paid: true })
            )

            (ok true)
        )
        ERR_NOT_FOUND
    )
)

(define-public (pay-rent
        (agreement-id uint)
        (month uint)
        (year uint)
    )
    (match (get-agreement agreement-id)
        agreement (let (
                (tenant (get tenant agreement))
                (landlord (get landlord agreement))
                (rent-amount (get rent-amount agreement))
                (deposit-paid (get deposit-paid agreement))
                (current-month-year (get-current-month-year))
                (current-block stacks-block-height)
                (payment-exists (is-some (get-rent-payment agreement-id month year)))
            )
            (asserts! (is-eq tx-sender tenant) ERR_NOT_AUTHORIZED)
            (asserts! deposit-paid ERR_DEPOSIT_NOT_PAID)
            (asserts! (is-lease-active agreement-id) ERR_LEASE_EXPIRED)
            (asserts! (not payment-exists) ERR_ALREADY_EXISTS)

            (let (
                    (is-current-month (and
                        (is-eq month (get month current-month-year))
                        (is-eq year (get year current-month-year))
                    ))
                    (late-fee (if is-current-month
                        u0
                        (calculate-late-fee rent-amount u5)
                    ))
                    (total-amount (+ rent-amount late-fee))
                )
                (try! (stx-transfer? total-amount tx-sender landlord))

                (map-set rent-payments {
                    agreement-id: agreement-id,
                    month: month,
                    year: year,
                } {
                    amount: rent-amount,
                    paid-at: current-block,
                    late-fee: late-fee,
                })

                (ok {
                    amount-paid: total-amount,
                    late-fee: late-fee,
                })
            )
        )
        ERR_NOT_FOUND
    )
)

(define-public (terminate-lease (agreement-id uint))
    (match (get-agreement agreement-id)
        agreement (let (
                (landlord (get landlord agreement))
                (tenant (get tenant agreement))
                (terminated (get terminated agreement))
            )
            (asserts! (or (is-eq tx-sender landlord) (is-eq tx-sender tenant))
                ERR_NOT_AUTHORIZED
            )
            (asserts! (not terminated) ERR_LEASE_ALREADY_TERMINATED)

            (map-set rental-agreements { agreement-id: agreement-id }
                (merge agreement { terminated: true })
            )

            (ok true)
        )
        ERR_NOT_FOUND
    )
)

(define-public (refund-deposit
        (agreement-id uint)
        (deduction-amount uint)
        (reason (string-ascii 256))
    )
    (match (get-agreement agreement-id)
        agreement (let (
                (landlord (get landlord agreement))
                (tenant (get tenant agreement))
                (deposit-amount (get security-deposit agreement))
                (terminated (get terminated agreement))
                (refund-exists (is-some (get-deposit-refund agreement-id)))
            )
            (asserts! (is-eq tx-sender landlord) ERR_NOT_AUTHORIZED)
            (asserts! terminated ERR_LEASE_NOT_STARTED)
            (asserts! (not refund-exists) ERR_ALREADY_EXISTS)
            (asserts! (<= deduction-amount deposit-amount) ERR_INVALID_AMOUNT)

            (let ((refund-amount (- deposit-amount deduction-amount)))
                (if (> refund-amount u0)
                    (try! (as-contract (stx-transfer? refund-amount tx-sender tenant)))
                    true
                )

                (map-set deposit-refunds { agreement-id: agreement-id } {
                    amount: refund-amount,
                    deductions: deduction-amount,
                    refunded: true,
                    refund-reason: reason,
                })

                (ok {
                    refunded: refund-amount,
                    deducted: deduction-amount,
                })
            )
        )
        ERR_NOT_FOUND
    )
)

(define-public (raise-dispute
        (agreement-id uint)
        (dispute-type (string-ascii 64))
        (description (string-ascii 512))
    )
    (match (get-agreement agreement-id)
        agreement (let (
                (landlord (get landlord agreement))
                (tenant (get tenant agreement))
                (dispute-exists (is-some (get-dispute agreement-id)))
            )
            (asserts! (or (is-eq tx-sender landlord) (is-eq tx-sender tenant))
                ERR_NOT_AUTHORIZED
            )
            (asserts! (not dispute-exists) ERR_ALREADY_EXISTS)

            (map-set agreement-disputes { agreement-id: agreement-id } {
                raised-by: tx-sender,
                dispute-type: dispute-type,
                description: description,
                resolved: false,
                resolution: "",
            })

            (ok true)
        )
        ERR_NOT_FOUND
    )
)

(define-public (resolve-dispute
        (agreement-id uint)
        (resolution (string-ascii 512))
    )
    (match (get-dispute agreement-id)
        dispute (let ((resolved (get resolved dispute)))
            (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
            (asserts! (not resolved) ERR_ALREADY_EXISTS)

            (map-set agreement-disputes { agreement-id: agreement-id }
                (merge dispute {
                    resolved: true,
                    resolution: resolution,
                })
            )

            (ok true)
        )
        ERR_NOT_FOUND
    )
)

(define-public (extend-lease
        (agreement-id uint)
        (additional-blocks uint)
    )
    (match (get-agreement agreement-id)
        agreement (let (
                (landlord (get landlord agreement))
                (tenant (get tenant agreement))
                (current-lease-end (get lease-end agreement))
                (terminated (get terminated agreement))
            )
            (asserts! (or (is-eq tx-sender landlord) (is-eq tx-sender tenant))
                ERR_NOT_AUTHORIZED
            )
            (asserts! (not terminated) ERR_LEASE_ALREADY_TERMINATED)
            (asserts! (> additional-blocks u0) ERR_INVALID_AMOUNT)

            (map-set rental-agreements { agreement-id: agreement-id }
                (merge agreement { lease-end: (+ current-lease-end additional-blocks) })
            )

            (ok (+ current-lease-end additional-blocks))
        )
        ERR_NOT_FOUND
    )
)

(define-read-only (get-overdue-rent (agreement-id uint))
    (match (get-agreement agreement-id)
        agreement (let (
                (current-month-year (get-current-month-year))
                (current-month (get month current-month-year))
                (current-year (get year current-month-year))
                (payment-exists (is-some (get-rent-payment agreement-id current-month current-year)))
            )
            (if payment-exists
                false
                (is-lease-active agreement-id)
            )
        )
        false
    )
)

(define-read-only (get-agreement-summary (agreement-id uint))
    (match (get-agreement agreement-id)
        agreement (let (
                (landlord (get landlord agreement))
                (tenant (get tenant agreement))
                (rent-amount (get rent-amount agreement))
                (security-deposit (get security-deposit agreement))
                (lease-start (get lease-start agreement))
                (lease-end (get lease-end agreement))
                (deposit-paid (get deposit-paid agreement))
                (terminated (get terminated agreement))
                (is-active (is-lease-active agreement-id))
                (rent-overdue (get-overdue-rent agreement-id))
            )
            (some {
                landlord: landlord,
                tenant: tenant,
                rent-amount: rent-amount,
                security-deposit: security-deposit,
                lease-start: lease-start,
                lease-end: lease-end,
                deposit-paid: deposit-paid,
                terminated: terminated,
                is-active: is-active,
                rent-overdue: rent-overdue,
            })
        )
        none
    )
)

(define-read-only (validate-room-ratings (room-ratings (list 10 {
    room: (string-ascii 32),
    rating: uint,
})))
    (fold validate-single-rating room-ratings true)
)

(define-read-only (validate-single-rating
        (room-rating {
            room: (string-ascii 32),
            rating: uint,
        })
        (valid-so-far bool)
    )
    (and
        valid-so-far
        (<= (get rating room-rating) u10)
        (> (get rating room-rating) u0)
    )
)

(define-public (create-property-inspection
        (agreement-id uint)
        (inspection-type (string-ascii 32))
        (overall-rating uint)
        (room-ratings (list 10 {
            room: (string-ascii 32),
            rating: uint,
        }))
        (damages-found (string-ascii 1024))
        (photo-hashes (list 20 (string-ascii 64)))
        (notes (string-ascii 512))
    )
    (match (get-agreement agreement-id)
        agreement (let (
                (landlord (get landlord agreement))
                (tenant (get tenant agreement))
                (inspection-id (var-get next-inspection-id))
                (current-block stacks-block-height)
                (inspection-exists (is-some (get-inspection agreement-id inspection-id)))
            )
            (asserts! (or (is-eq tx-sender landlord) (is-eq tx-sender tenant))
                ERR_NOT_AUTHORIZED
            )
            (asserts! (not inspection-exists) ERR_INSPECTION_EXISTS)
            (asserts! (and (<= overall-rating u10) (> overall-rating u0))
                ERR_INVALID_RATING
            )
            (asserts! (validate-room-ratings room-ratings) ERR_INVALID_RATING)

            (map-set property-inspections {
                agreement-id: agreement-id,
                inspection-id: inspection-id,
            } {
                inspector: tx-sender,
                inspection-type: inspection-type,
                overall-rating: overall-rating,
                room-ratings: room-ratings,
                damages-found: damages-found,
                photo-hashes: photo-hashes,
                inspection-date: current-block,
                notes: notes,
            })

            (var-set next-inspection-id (+ inspection-id u1))
            (ok inspection-id)
        )
        ERR_NOT_FOUND
    )
)

(define-public (update-inspection-photos
        (agreement-id uint)
        (inspection-id uint)
        (new-photo-hashes (list 20 (string-ascii 64)))
    )
    (match (get-inspection agreement-id inspection-id)
        inspection (let (
                (inspector (get inspector inspection))
                (agreement (unwrap! (get-agreement agreement-id) ERR_NOT_FOUND))
                (landlord (get landlord agreement))
                (tenant (get tenant agreement))
            )
            (asserts!
                (or
                    (is-eq tx-sender inspector)
                    (is-eq tx-sender landlord)
                    (is-eq tx-sender tenant)
                )
                ERR_NOT_AUTHORIZED
            )

            (map-set property-inspections {
                agreement-id: agreement-id,
                inspection-id: inspection-id,
            }
                (merge inspection { photo-hashes: new-photo-hashes })
            )

            (ok true)
        )
        ERR_INSPECTION_NOT_FOUND
    )
)
