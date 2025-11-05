;; Roommate Approval AB Tester
;; A smart contract for managing and optimizing home automation routines
;; through democratic roommate voting and A/B testing feedback

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-ROUTINE-NOT-FOUND (err u201))
(define-constant ERR-ALREADY-VOTED (err u202))
(define-constant ERR-NOT-REGISTERED (err u203))
(define-constant ERR-ALREADY-REGISTERED (err u204))
(define-constant ERR-INVALID-PARAMETERS (err u205))
(define-constant ERR-NOT-INITIALIZED (err u206))
(define-constant ERR-ROUTINE-ALREADY-EXISTS (err u207))

;; Minimum approval percentage required (60%)
(define-constant MIN-APPROVAL-PERCENTAGE u60)

;; Data Variables
(define-data-var contract-initialized bool false)
(define-data-var routine-counter uint u0)
(define-data-var total-roommates uint u0)
(define-data-var contract-owner principal tx-sender)

;; Data Maps

;; Store registered roommates
(define-map roommates
  { roommate: principal }
  {
    registered-at: uint,
    total-votes: uint,
    positive-votes: uint,
    negative-votes: uint,
    is-active: bool
  }
)

;; Store automation routines
(define-map routines
  { routine-id: uint }
  {
    name: (string-ascii 64),
    description: (string-ascii 256),
    creator: principal,
    created-at: uint,
    total-votes: uint,
    approval-votes: uint,
    disapproval-votes: uint,
    is-active: bool,
    is-approved: bool,
    variant-type: (string-ascii 32),
    feedback-count: uint,
    positive-feedback: uint,
    negative-feedback: uint
  }
)

;; Track individual votes
(define-map routine-votes
  { routine-id: uint, voter: principal }
  {
    has-voted: bool,
    approved: bool,
    voted-at: uint
  }
)

;; Store feedback entries
(define-map routine-feedback
  { routine-id: uint, feedback-id: uint }
  {
    roommate: principal,
    sentiment-score: uint,
    comment: (string-ascii 256),
    timestamp: uint
  }
)

;; Track feedback counters per routine
(define-map feedback-counters
  { routine-id: uint }
  { count: uint }
)

;; Private Functions

(define-private (calculate-approval-rate (approvals uint) (total uint))
  (if (is-eq total u0)
    u0
    (/ (* approvals u100) total)
  )
)

(define-private (check-approval-threshold (routine-id uint))
  (let
    (
      (routine (unwrap! (map-get? routines { routine-id: routine-id }) false))
      (total-votes (get total-votes routine))
      (approval-votes (get approval-votes routine))
      (approval-rate (calculate-approval-rate approval-votes total-votes))
    )
    (and
      (>= total-votes (/ (var-get total-roommates) u2))
      (>= approval-rate MIN-APPROVAL-PERCENTAGE)
    )
  )
)

(define-private (update-routine-status (routine-id uint))
  (let
    (
      (routine (unwrap! (map-get? routines { routine-id: routine-id }) false))
      (is-approved (check-approval-threshold routine-id))
    )
    (map-set routines
      { routine-id: routine-id }
      (merge routine { is-approved: is-approved })
    )
    true
  )
)

;; Public Functions

(define-public (initialize)
  (begin
    (asserts! (not (var-get contract-initialized)) ERR-NOT-AUTHORIZED)
    (var-set contract-initialized true)
    (var-set contract-owner tx-sender)
    ;; Auto-register the contract owner as first roommate
    (map-set roommates
      { roommate: tx-sender }
      {
        registered-at: stacks-block-height,
        total-votes: u0,
        positive-votes: u0,
        negative-votes: u0,
        is-active: true
      }
    )
    (var-set total-roommates u1)
    (ok true)
  )
)

(define-public (register-roommate (roommate principal))
  (let
    (
      (existing (map-get? roommates { roommate: roommate }))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (is-none existing) ERR-ALREADY-REGISTERED)
    
    (map-set roommates
      { roommate: roommate }
      {
        registered-at: stacks-block-height,
        total-votes: u0,
        positive-votes: u0,
        negative-votes: u0,
        is-active: true
      }
    )
    
    (var-set total-roommates (+ (var-get total-roommates) u1))
    (ok true)
  )
)

(define-public (deactivate-roommate (roommate principal))
  (let
    (
      (roommate-data (unwrap! (map-get? roommates { roommate: roommate }) ERR-NOT-REGISTERED))
    )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    
    (map-set roommates
      { roommate: roommate }
      (merge roommate-data { is-active: false })
    )
    
    (var-set total-roommates (- (var-get total-roommates) u1))
    (ok true)
  )
)

(define-public (create-routine
  (name (string-ascii 64))
  (description (string-ascii 256))
  (variant-type (string-ascii 32))
)
  (let
    (
      (routine-id (+ (var-get routine-counter) u1))
      (roommate-data (unwrap! (map-get? roommates { roommate: tx-sender }) ERR-NOT-REGISTERED))
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (get is-active roommate-data) ERR-NOT-AUTHORIZED)
    
    (map-set routines
      { routine-id: routine-id }
      {
        name: name,
        description: description,
        creator: tx-sender,
        created-at: stacks-block-height,
        total-votes: u0,
        approval-votes: u0,
        disapproval-votes: u0,
        is-active: true,
        is-approved: false,
        variant-type: variant-type,
        feedback-count: u0,
        positive-feedback: u0,
        negative-feedback: u0
      }
    )
    
    (map-set feedback-counters { routine-id: routine-id } { count: u0 })
    (var-set routine-counter routine-id)
    (ok routine-id)
  )
)

(define-public (vote-on-routine (routine-id uint) (approve bool))
  (let
    (
      (routine (unwrap! (map-get? routines { routine-id: routine-id }) ERR-ROUTINE-NOT-FOUND))
      (roommate-data (unwrap! (map-get? roommates { roommate: tx-sender }) ERR-NOT-REGISTERED))
      (existing-vote (map-get? routine-votes { routine-id: routine-id, voter: tx-sender }))
    )
    (asserts! (get is-active roommate-data) ERR-NOT-AUTHORIZED)
    (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
    (asserts! (get is-active routine) ERR-ROUTINE-NOT-FOUND)
    
    ;; Record the vote
    (map-set routine-votes
      { routine-id: routine-id, voter: tx-sender }
      {
        has-voted: true,
        approved: approve,
        voted-at: stacks-block-height
      }
    )
    
    ;; Update routine vote counts
    (map-set routines
      { routine-id: routine-id }
      (merge routine {
        total-votes: (+ (get total-votes routine) u1),
        approval-votes: (if approve
          (+ (get approval-votes routine) u1)
          (get approval-votes routine)
        ),
        disapproval-votes: (if (not approve)
          (+ (get disapproval-votes routine) u1)
          (get disapproval-votes routine)
        )
      })
    )
    
    ;; Update roommate stats
    (map-set roommates
      { roommate: tx-sender }
      (merge roommate-data {
        total-votes: (+ (get total-votes roommate-data) u1),
        positive-votes: (if approve
          (+ (get positive-votes roommate-data) u1)
          (get positive-votes roommate-data)
        ),
        negative-votes: (if (not approve)
          (+ (get negative-votes roommate-data) u1)
          (get negative-votes roommate-data)
        )
      })
    )
    
    (update-routine-status routine-id)
    (ok true)
  )
)

(define-public (submit-feedback
  (routine-id uint)
  (sentiment-score uint)
  (comment (string-ascii 256))
)
  (let
    (
      (routine (unwrap! (map-get? routines { routine-id: routine-id }) ERR-ROUTINE-NOT-FOUND))
      (roommate-data (unwrap! (map-get? roommates { roommate: tx-sender }) ERR-NOT-REGISTERED))
      (feedback-counter (default-to { count: u0 } (map-get? feedback-counters { routine-id: routine-id })))
      (feedback-id (+ (get count feedback-counter) u1))
    )
    (asserts! (get is-active roommate-data) ERR-NOT-AUTHORIZED)
    (asserts! (<= sentiment-score u100) ERR-INVALID-PARAMETERS)
    
    ;; Store feedback
    (map-set routine-feedback
      { routine-id: routine-id, feedback-id: feedback-id }
      {
        roommate: tx-sender,
        sentiment-score: sentiment-score,
        comment: comment,
        timestamp: stacks-block-height
      }
    )
    
    ;; Update feedback counter
    (map-set feedback-counters
      { routine-id: routine-id }
      { count: feedback-id }
    )
    
    ;; Update routine feedback stats
    (map-set routines
      { routine-id: routine-id }
      (merge routine {
        feedback-count: (+ (get feedback-count routine) u1),
        positive-feedback: (if (>= sentiment-score u50)
          (+ (get positive-feedback routine) u1)
          (get positive-feedback routine)
        ),
        negative-feedback: (if (< sentiment-score u50)
          (+ (get negative-feedback routine) u1)
          (get negative-feedback routine)
        )
      })
    )
    
    (ok feedback-id)
  )
)

;; Read-only Functions

(define-read-only (get-routine-details (routine-id uint))
  (map-get? routines { routine-id: routine-id })
)

(define-read-only (get-roommate-info (roommate principal))
  (map-get? roommates { roommate: roommate })
)

(define-read-only (get-vote-status (routine-id uint) (voter principal))
  (map-get? routine-votes { routine-id: routine-id, voter: voter })
)

(define-read-only (get-feedback (routine-id uint) (feedback-id uint))
  (map-get? routine-feedback { routine-id: routine-id, feedback-id: feedback-id })
)

(define-read-only (get-routine-status (routine-id uint))
  (let
    (
      (routine (map-get? routines { routine-id: routine-id }))
    )
    (match routine
      routine-data
      (ok {
        is-active: (get is-active routine-data),
        is-approved: (get is-approved routine-data),
        total-votes: (get total-votes routine-data),
        approval-votes: (get approval-votes routine-data),
        approval-rate: (calculate-approval-rate 
          (get approval-votes routine-data)
          (get total-votes routine-data)
        )
      })
      ERR-ROUTINE-NOT-FOUND
    )
  )
)

(define-read-only (get-total-roommates)
  (ok (var-get total-roommates))
)

(define-read-only (get-routine-counter)
  (ok (var-get routine-counter))
)

(define-read-only (get-contract-owner)
  (ok (var-get contract-owner))
)

(define-read-only (is-initialized)
  (ok (var-get contract-initialized))
)

(define-read-only (is-roommate-registered (roommate principal))
  (is-some (map-get? roommates { roommate: roommate }))
)

;; title: roommate-approval-ab-tester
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

