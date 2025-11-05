;; Motion False Positive Forecaster
;; A smart contract for tracking and predicting motion sensor false positives
;; Particularly useful for identifying patterns like shadows triggering sensors at 2am

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-EVENT-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-CLASSIFIED (err u102))
(define-constant ERR-INVALID-PARAMETERS (err u103))
(define-constant ERR-NOT-INITIALIZED (err u104))

;; Data Variables
(define-data-var contract-initialized bool false)
(define-data-var event-counter uint u0)
(define-data-var total-events uint u0)
(define-data-var true-positive-count uint u0)
(define-data-var false-positive-count uint u0)
(define-data-var contract-owner principal tx-sender)

;; Data Maps
;; Store motion detection events
(define-map motion-events
  { event-id: uint }
  {
    timestamp: uint,
    location: (string-ascii 64),
    sensor-id: (string-ascii 32),
    confidence-score: uint,
    is-classified: bool,
    is-true-positive: bool,
    classifier: (optional principal),
    hour-of-day: uint
  }
)

;; Store hourly statistics
(define-map hourly-stats
  { hour: uint }
  {
    total: uint,
    false-positives: uint,
    true-positives: uint
  }
)

;; Store authorized classifiers
(define-map authorized-classifiers
  { classifier: principal }
  { authorized: bool }
)

;; Store sensor reliability data
(define-map sensor-reliability
  { sensor-id: (string-ascii 32) }
  {
    total-events: uint,
    false-positives: uint,
    reliability-score: uint
  }
)

;; Private Functions

(define-private (calculate-reliability-score (total uint) (false-pos uint))
  (if (is-eq total u0)
    u100
    (let
      (
        (accuracy (/ (* (- total false-pos) u100) total))
      )
      accuracy
    )
  )
)

(define-private (update-hourly-stats (hour uint) (is-false-positive bool))
  (let
    (
      (current-stats (default-to 
        { total: u0, false-positives: u0, true-positives: u0 }
        (map-get? hourly-stats { hour: hour })
      ))
    )
    (map-set hourly-stats
      { hour: hour }
      {
        total: (+ (get total current-stats) u1),
        false-positives: (if is-false-positive 
          (+ (get false-positives current-stats) u1)
          (get false-positives current-stats)
        ),
        true-positives: (if (not is-false-positive)
          (+ (get true-positives current-stats) u1)
          (get true-positives current-stats)
        )
      }
    )
  )
)

(define-private (update-sensor-reliability (sensor-id (string-ascii 32)) (is-false-positive bool))
  (let
    (
      (current-data (default-to
        { total-events: u0, false-positives: u0, reliability-score: u100 }
        (map-get? sensor-reliability { sensor-id: sensor-id })
      ))
      (new-total (+ (get total-events current-data) u1))
      (new-false-pos (if is-false-positive
        (+ (get false-positives current-data) u1)
        (get false-positives current-data)
      ))
    )
    (map-set sensor-reliability
      { sensor-id: sensor-id }
      {
        total-events: new-total,
        false-positives: new-false-pos,
        reliability-score: (calculate-reliability-score new-total new-false-pos)
      }
    )
  )
)

;; Public Functions

(define-public (initialize)
  (begin
    (asserts! (not (var-get contract-initialized)) ERR-NOT-AUTHORIZED)
    (var-set contract-initialized true)
    (var-set contract-owner tx-sender)
    (map-set authorized-classifiers { classifier: tx-sender } { authorized: true })
    (ok true)
  )
)

(define-public (add-authorized-classifier (classifier principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (map-set authorized-classifiers { classifier: classifier } { authorized: true })
    (ok true)
  )
)

(define-public (remove-authorized-classifier (classifier principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (map-set authorized-classifiers { classifier: classifier } { authorized: false })
    (ok true)
  )
)

(define-public (log-motion-event 
  (location (string-ascii 64))
  (sensor-id (string-ascii 32))
  (confidence-score uint)
  (hour-of-day uint)
)
  (let
    (
      (event-id (+ (var-get event-counter) u1))
      (current-time stacks-block-height)
    )
    (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
    (asserts! (<= hour-of-day u23) ERR-INVALID-PARAMETERS)
    (asserts! (<= confidence-score u100) ERR-INVALID-PARAMETERS)
    
    (map-set motion-events
      { event-id: event-id }
      {
        timestamp: current-time,
        location: location,
        sensor-id: sensor-id,
        confidence-score: confidence-score,
        is-classified: false,
        is-true-positive: false,
        classifier: none,
        hour-of-day: hour-of-day
      }
    )
    
    (var-set event-counter event-id)
    (var-set total-events (+ (var-get total-events) u1))
    (ok event-id)
  )
)

(define-public (classify-event (event-id uint) (is-true-positive bool))
  (let
    (
      (event (unwrap! (map-get? motion-events { event-id: event-id }) ERR-EVENT-NOT-FOUND))
      (is-authorized (default-to false (get authorized (map-get? authorized-classifiers { classifier: tx-sender }))))
    )
    (asserts! is-authorized ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-classified event)) ERR-ALREADY-CLASSIFIED)
    
    (map-set motion-events
      { event-id: event-id }
      (merge event {
        is-classified: true,
        is-true-positive: is-true-positive,
        classifier: (some tx-sender)
      })
    )
    
    (if is-true-positive
      (var-set true-positive-count (+ (var-get true-positive-count) u1))
      (var-set false-positive-count (+ (var-get false-positive-count) u1))
    )
    
    (update-hourly-stats (get hour-of-day event) (not is-true-positive))
    (update-sensor-reliability (get sensor-id event) (not is-true-positive))
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-event-details (event-id uint))
  (map-get? motion-events { event-id: event-id })
)

(define-read-only (get-accuracy-stats)
  (let
    (
      (total (var-get total-events))
      (true-pos (var-get true-positive-count))
      (false-pos (var-get false-positive-count))
      (classified (+ true-pos false-pos))
    )
    (ok {
      total-events: total,
      classified-events: classified,
      true-positives: true-pos,
      false-positives: false-pos,
      accuracy-rate: (if (> classified u0)
        (/ (* true-pos u100) classified)
        u0
      ),
      false-positive-rate: (if (> classified u0)
        (/ (* false-pos u100) classified)
        u0
      )
    })
  )
)

(define-read-only (get-hourly-stats (hour uint))
  (map-get? hourly-stats { hour: hour })
)

(define-read-only (get-sensor-reliability (sensor-id (string-ascii 32)))
  (map-get? sensor-reliability { sensor-id: sensor-id })
)

(define-read-only (is-classifier-authorized (classifier principal))
  (default-to false (get authorized (map-get? authorized-classifiers { classifier: classifier })))
)

(define-read-only (get-total-events)
  (ok (var-get total-events))
)

(define-read-only (get-event-counter)
  (ok (var-get event-counter))
)

(define-read-only (get-contract-owner)
  (ok (var-get contract-owner))
)

(define-read-only (is-initialized)
  (ok (var-get contract-initialized))
)

;; title: motion-false-positive-forecaster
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

