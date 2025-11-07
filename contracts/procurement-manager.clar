;; Procurement Manager Contract
;; Manages government procurement bid submissions, evaluations, contract awards, and payments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-deadline-passed (err u106))
(define-constant err-bid-exists (err u107))
(define-constant err-invalid-score (err u108))
(define-constant err-no-bids (err u109))
(define-constant err-milestone-incomplete (err u110))
(define-constant err-payment-failed (err u111))

;; Data Variables
(define-data-var procurement-request-nonce uint u0)
(define-data-var bid-nonce uint u0)
(define-data-var contract-nonce uint u0)
(define-data-var milestone-nonce uint u0)

;; Data Maps

;; Procurement Requests
(define-map procurement-requests
    { request-id: uint }
    {
        agency: principal,
        budget: uint,
        description: (string-ascii 500),
        deadline: uint,
        status: (string-ascii 20),
        created-at: uint
    }
)

;; Bid Submissions
(define-map bids
    { bid-id: uint }
    {
        request-id: uint,
        vendor: principal,
        amount: uint,
        proposal: (string-ascii 500),
        submitted-at: uint,
        status: (string-ascii 20),
        evaluation-score: uint
    }
)

;; Track vendor bids per request
(define-map vendor-request-bids
    { vendor: principal, request-id: uint }
    { bid-id: uint }
)

;; Contracts Awarded
(define-map contracts
    { contract-id: uint }
    {
        request-id: uint,
        vendor: principal,
        amount: uint,
        start-block: uint,
        milestones-total: uint,
        milestones-completed: uint,
        status: (string-ascii 20),
        awarded-at: uint
    }
)

;; Milestones
(define-map milestones
    { milestone-id: uint }
    {
        contract-id: uint,
        milestone-number: uint,
        description: (string-ascii 200),
        payment-amount: uint,
        completed: bool,
        verified: bool,
        completed-at: uint,
        verified-by: (optional principal)
    }
)

;; Performance Records
(define-map vendor-performance
    { vendor: principal, contract-id: uint }
    {
        rating: uint,
        on-time: bool,
        quality-score: uint,
        notes: (string-ascii 300)
    }
)

;; Authorized Evaluators
(define-map evaluators
    { evaluator: principal }
    { authorized: bool }
)

;; Admin functions

(define-public (add-evaluator (evaluator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set evaluators { evaluator: evaluator } { authorized: true }))
    )
)

(define-public (remove-evaluator (evaluator principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set evaluators { evaluator: evaluator } { authorized: false }))
    )
)

;; Read-only functions

(define-read-only (is-evaluator (evaluator principal))
    (default-to false (get authorized (map-get? evaluators { evaluator: evaluator })))
)

(define-read-only (get-procurement-request (request-id uint))
    (map-get? procurement-requests { request-id: request-id })
)

(define-read-only (get-bid (bid-id uint))
    (map-get? bids { bid-id: bid-id })
)

(define-read-only (get-contract (contract-id uint))
    (map-get? contracts { contract-id: contract-id })
)

(define-read-only (get-milestone (milestone-id uint))
    (map-get? milestones { milestone-id: milestone-id })
)

(define-read-only (get-vendor-performance (vendor principal) (contract-id uint))
    (map-get? vendor-performance { vendor: vendor, contract-id: contract-id })
)

(define-read-only (get-vendor-bid (vendor principal) (request-id uint))
    (map-get? vendor-request-bids { vendor: vendor, request-id: request-id })
)

;; Public functions

;; Create Procurement Request
(define-public (create-procurement-request (budget uint) (description (string-ascii 500)) (deadline uint))
    (let
        (
            (request-id (+ (var-get procurement-request-nonce) u1))
        )
        (asserts! (> budget u0) err-invalid-amount)
        (asserts! (> deadline block-height) err-deadline-passed)
        (map-set procurement-requests
            { request-id: request-id }
            {
                agency: tx-sender,
                budget: budget,
                description: description,
                deadline: deadline,
                status: "open",
                created-at: block-height
            }
        )
        (var-set procurement-request-nonce request-id)
        (ok request-id)
    )
)

;; Submit Bid
(define-public (submit-bid (request-id uint) (amount uint) (proposal (string-ascii 500)))
    (let
        (
            (bid-id (+ (var-get bid-nonce) u1))
            (request (unwrap! (map-get? procurement-requests { request-id: request-id }) err-not-found))
            (existing-bid (map-get? vendor-request-bids { vendor: tx-sender, request-id: request-id }))
        )
        (asserts! (is-none existing-bid) err-bid-exists)
        (asserts! (is-eq (get status request) "open") err-invalid-status)
        (asserts! (<= block-height (get deadline request)) err-deadline-passed)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (<= amount (get budget request)) err-invalid-amount)
        (map-set bids
            { bid-id: bid-id }
            {
                request-id: request-id,
                vendor: tx-sender,
                amount: amount,
                proposal: proposal,
                submitted-at: block-height,
                status: "submitted",
                evaluation-score: u0
            }
        )
        (map-set vendor-request-bids
            { vendor: tx-sender, request-id: request-id }
            { bid-id: bid-id }
        )
        (var-set bid-nonce bid-id)
        (ok bid-id)
    )
)

;; Evaluate Bid
(define-public (evaluate-bid (bid-id uint) (score uint) (notes (string-ascii 300)))
    (let
        (
            (bid (unwrap! (map-get? bids { bid-id: bid-id }) err-not-found))
        )
        (asserts! (or (is-eq tx-sender contract-owner) (is-evaluator tx-sender)) err-unauthorized)
        (asserts! (is-eq (get status bid) "submitted") err-invalid-status)
        (asserts! (<= score u100) err-invalid-score)
        (map-set bids
            { bid-id: bid-id }
            (merge bid { evaluation-score: score, status: "evaluated" })
        )
        (ok true)
    )
)

;; Award Contract
(define-public (award-contract (request-id uint) (winning-bid-id uint) (milestones-total uint))
    (let
        (
            (contract-id (+ (var-get contract-nonce) u1))
            (request (unwrap! (map-get? procurement-requests { request-id: request-id }) err-not-found))
            (bid (unwrap! (map-get? bids { bid-id: winning-bid-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get agency request)) err-unauthorized)
        (asserts! (is-eq (get status request) "open") err-invalid-status)
        (asserts! (is-eq (get status bid) "evaluated") err-invalid-status)
        (asserts! (is-eq (get request-id bid) request-id) err-not-found)
        (asserts! (> milestones-total u0) err-invalid-amount)
        (map-set contracts
            { contract-id: contract-id }
            {
                request-id: request-id,
                vendor: (get vendor bid),
                amount: (get amount bid),
                start-block: block-height,
                milestones-total: milestones-total,
                milestones-completed: u0,
                status: "active",
                awarded-at: block-height
            }
        )
        (map-set bids
            { bid-id: winning-bid-id }
            (merge bid { status: "awarded" })
        )
        (map-set procurement-requests
            { request-id: request-id }
            (merge request { status: "awarded" })
        )
        (var-set contract-nonce contract-id)
        (ok contract-id)
    )
)

;; Create Milestone
(define-public (create-milestone (contract-id uint) (milestone-number uint) (description (string-ascii 200)) (payment-amount uint))
    (let
        (
            (milestone-id (+ (var-get milestone-nonce) u1))
            (contract-data (unwrap! (map-get? contracts { contract-id: contract-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (get status contract-data) "active") err-invalid-status)
        (asserts! (<= milestone-number (get milestones-total contract-data)) err-invalid-amount)
        (map-set milestones
            { milestone-id: milestone-id }
            {
                contract-id: contract-id,
                milestone-number: milestone-number,
                description: description,
                payment-amount: payment-amount,
                completed: false,
                verified: false,
                completed-at: u0,
                verified-by: none
            }
        )
        (var-set milestone-nonce milestone-id)
        (ok milestone-id)
    )
)

;; Complete Milestone (by vendor)
(define-public (complete-milestone (milestone-id uint))
    (let
        (
            (milestone-data (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
            (contract-data (unwrap! (map-get? contracts { contract-id: (get contract-id milestone-data) }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get vendor contract-data)) err-unauthorized)
        (asserts! (not (get completed milestone-data)) err-invalid-status)
        (map-set milestones
            { milestone-id: milestone-id }
            (merge milestone-data { completed: true, completed-at: block-height })
        )
        (ok true)
    )
)

;; Verify and Process Milestone Payment
(define-public (verify-and-pay-milestone (milestone-id uint))
    (let
        (
            (milestone-data (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-not-found))
            (contract-data (unwrap! (map-get? contracts { contract-id: (get contract-id milestone-data) }) err-not-found))
            (request (unwrap! (map-get? procurement-requests { request-id: (get request-id contract-data) }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get agency request)) err-unauthorized)
        (asserts! (get completed milestone-data) err-milestone-incomplete)
        (asserts! (not (get verified milestone-data)) err-invalid-status)
        (try! (stx-transfer? (get payment-amount milestone-data) tx-sender (get vendor contract-data)))
        (map-set milestones
            { milestone-id: milestone-id }
            (merge milestone-data { verified: true, verified-by: (some tx-sender) })
        )
        (map-set contracts
            { contract-id: (get contract-id milestone-data) }
            (merge contract-data { milestones-completed: (+ (get milestones-completed contract-data) u1) })
        )
        (ok true)
    )
)

;; Record Vendor Performance
(define-public (record-performance (vendor principal) (contract-id uint) (rating uint) (on-time bool) (quality-score uint) (notes (string-ascii 300)))
    (let
        (
            (contract-data (unwrap! (map-get? contracts { contract-id: contract-id }) err-not-found))
            (request (unwrap! (map-get? procurement-requests { request-id: (get request-id contract-data) }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get agency request)) err-unauthorized)
        (asserts! (is-eq vendor (get vendor contract-data)) err-unauthorized)
        (asserts! (<= rating u100) err-invalid-score)
        (asserts! (<= quality-score u100) err-invalid-score)
        (map-set vendor-performance
            { vendor: vendor, contract-id: contract-id }
            {
                rating: rating,
                on-time: on-time,
                quality-score: quality-score,
                notes: notes
            }
        )
        (ok true)
    )
)

;; Close Contract
(define-public (close-contract (contract-id uint))
    (let
        (
            (contract-data (unwrap! (map-get? contracts { contract-id: contract-id }) err-not-found))
            (request (unwrap! (map-get? procurement-requests { request-id: (get request-id contract-data) }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get agency request)) err-unauthorized)
        (asserts! (is-eq (get status contract-data) "active") err-invalid-status)
        (asserts! (is-eq (get milestones-completed contract-data) (get milestones-total contract-data)) err-milestone-incomplete)
        (map-set contracts
            { contract-id: contract-id }
            (merge contract-data { status: "completed" })
        )
        (ok true)
    )
)


;; title: procurement-manager
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

