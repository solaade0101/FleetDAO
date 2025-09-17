;; FleetDAO - Decentralized Fleet Insurance DAO
;; Commercial vehicle owners pool resources and vote on claims

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-insufficient-funds (err u102))
(define-constant err-claim-not-found (err u103))
(define-constant err-already-voted (err u104))
(define-constant err-voting-ended (err u105))
(define-constant err-claim-not-approved (err u106))
(define-constant err-already-member (err u107))
(define-constant err-invalid-amount (err u108))
;; Added new error constants for input validation
(define-constant err-invalid-description (err u109))
(define-constant err-amount-too-large (err u110))
(define-constant err-invalid-period (err u111))

;; Data Variables
(define-data-var total-pool-funds uint u0)
(define-data-var next-claim-id uint u1)
(define-data-var minimum-contribution uint u1000000) ;; 1 STX minimum
(define-data-var voting-period uint u144) ;; ~24 hours in blocks

;; Data Maps
(define-map members principal 
  {
    contribution: uint,
    joined-at: uint,
    active: bool
  })

(define-map claims uint
  {
    claimant: principal,
    amount: uint,
    description: (string-ascii 500),
    votes-for: uint,
    votes-against: uint,
    created-at: uint,
    voting-ends: uint,
    status: (string-ascii 20) ;; "pending", "approved", "rejected", "paid"
  })

(define-map claim-votes {claim-id: uint, voter: principal} bool)

;; Read-only functions
(define-read-only (get-pool-balance)
  (var-get total-pool-funds))

(define-read-only (get-member-info (member principal))
  (map-get? members member))

(define-read-only (is-member (address principal))
  (match (map-get? members address)
    member-data (get active member-data)
    false))

(define-read-only (get-claim (claim-id uint))
  (map-get? claims claim-id))

(define-read-only (get-minimum-contribution)
  (var-get minimum-contribution))

(define-read-only (has-voted (claim-id uint) (voter principal))
  (is-some (map-get? claim-votes {claim-id: claim-id, voter: voter})))

(define-read-only (get-voting-period)
  (var-get voting-period))

;; Public functions
(define-public (join-dao)
  (let ((existing-member (map-get? members tx-sender)))
    (if (is-some existing-member)
      err-already-member
      (begin
        (map-set members tx-sender {
          contribution: u0,
          joined-at: block-height,
          active: true
        })
        (ok true)))))

(define-public (contribute (amount uint))
  (let ((member-data (unwrap! (map-get? members tx-sender) err-not-member)))
    (if (< amount (var-get minimum-contribution))
      err-invalid-amount
      (begin
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set members tx-sender (merge member-data {
          contribution: (+ (get contribution member-data) amount)
        }))
        (var-set total-pool-funds (+ (var-get total-pool-funds) amount))
        (ok true)))))

(define-public (submit-claim (amount uint) (description (string-ascii 500)))
  (let ((claim-id (var-get next-claim-id))
        (member-data (unwrap! (map-get? members tx-sender) err-not-member)))
    (if (not (get active member-data))
      err-not-member
      ;; Added input validation for amount and description
      (if (is-eq amount u0)
        err-invalid-amount
        (if (> amount (var-get total-pool-funds))
          err-amount-too-large
          (if (is-eq (len description) u0)
            err-invalid-description
            (begin
              (map-set claims claim-id {
                claimant: tx-sender,
                amount: amount,
                description: description,
                votes-for: u0,
                votes-against: u0,
                created-at: block-height,
                voting-ends: (+ block-height (var-get voting-period)),
                status: "pending"
              })
              (var-set next-claim-id (+ claim-id u1))
              (ok claim-id))))))))

(define-public (vote-on-claim (claim-id uint) (vote-for bool))
  (let ((claim-data (unwrap! (map-get? claims claim-id) err-claim-not-found))
        (member-data (unwrap! (map-get? members tx-sender) err-not-member)))
    (if (not (get active member-data))
      err-not-member
      (if (> block-height (get voting-ends claim-data))
        err-voting-ended
        (if (has-voted claim-id tx-sender)
          err-already-voted
          ;; Added explicit validation for vote-for boolean parameter
          (let ((validated-vote (if (is-eq vote-for true) true false)))
            (begin
              (map-set claim-votes {claim-id: claim-id, voter: tx-sender} validated-vote)
              (if validated-vote
                (map-set claims claim-id (merge claim-data {
                  votes-for: (+ (get votes-for claim-data) u1)
                }))
                (map-set claims claim-id (merge claim-data {
                  votes-against: (+ (get votes-against claim-data) u1)
                })))
              (ok true))))))))

(define-public (finalize-claim (claim-id uint))
  (let ((claim-data (unwrap! (map-get? claims claim-id) err-claim-not-found)))
    (if (< block-height (get voting-ends claim-data))
      err-voting-ended
      (if (not (is-eq (get status claim-data) "pending"))
        (ok false)
        (let ((votes-for (get votes-for claim-data))
              (votes-against (get votes-against claim-data)))
          (if (> votes-for votes-against)
            (begin
              (map-set claims claim-id (merge claim-data {status: "approved"}))
              (ok true))
            (begin
              (map-set claims claim-id (merge claim-data {status: "rejected"}))
              (ok false))))))))

(define-public (payout-claim (claim-id uint))
  (let ((claim-data (unwrap! (map-get? claims claim-id) err-claim-not-found)))
    (if (not (is-eq (get status claim-data) "approved"))
      err-claim-not-approved
      (if (< (var-get total-pool-funds) (get amount claim-data))
        err-insufficient-funds
        (begin
          (try! (as-contract (stx-transfer? (get amount claim-data) tx-sender (get claimant claim-data))))
          (var-set total-pool-funds (- (var-get total-pool-funds) (get amount claim-data)))
          (map-set claims claim-id (merge claim-data {status: "paid"}))
          (ok true))))))

;; Admin functions
(define-public (set-minimum-contribution (new-minimum uint))
  (if (is-eq tx-sender contract-owner)
    ;; Added input validation for new-minimum
    (if (is-eq new-minimum u0)
      err-invalid-amount
      (begin
        (var-set minimum-contribution new-minimum)
        (ok true)))
    err-owner-only))

(define-public (set-voting-period (new-period uint))
  (if (is-eq tx-sender contract-owner)
    ;; Added input validation for new-period
    (if (is-eq new-period u0)
      err-invalid-period
      (begin
        (var-set voting-period new-period)
        (ok true)))
    err-owner-only))
