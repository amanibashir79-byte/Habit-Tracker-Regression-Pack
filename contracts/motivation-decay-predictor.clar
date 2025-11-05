;; Motivation Decay Predictor
;; Estimates the half-life of good intentions per Monday

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var total-records uint u0)
(define-data-var baseline-decay-rate uint u50) ;; 50% decay per week

;; Data Maps
(define-map user-motivation-data
  { user: principal }
  {
    initial-motivation: uint,
    current-motivation: uint,
    last-monday: uint,
    streak-count: uint,
    total-entries: uint,
    average-decay: uint
  }
)

(define-map motivation-history
  { user: principal, entry-id: uint }
  {
    motivation-level: uint,
    timestamp: uint,
    day-of-week: uint,
    notes: (string-ascii 256)
  }
)

(define-map weekly-predictions
  { user: principal, week-number: uint }
  {
    predicted-motivation: uint,
    actual-motivation: uint,
    accuracy-score: uint,
    half-life-days: uint
  }
)

(define-map decay-factors
  { factor-id: uint }
  {
    factor-name: (string-ascii 64),
    decay-multiplier: uint,
    is-active: bool
  }
)

;; Private Functions
(define-private (calculate-decay-rate (initial uint) (current uint) (days-elapsed uint))
  (if (or (is-eq days-elapsed u0) (is-eq initial u0))
    u0
    (/ (* (- initial current) u100) initial)
  )
)

(define-private (calculate-half-life (decay-rate uint))
  (if (is-eq decay-rate u0)
    u999
    (/ u693 decay-rate) ;; Using approximation: t_half = ln(2) / decay_constant
  )
)

(define-private (get-week-number (timestamp uint))
  (/ timestamp u604800) ;; 604800 seconds in a week
)

(define-private (is-monday (day-of-week uint))
  (is-eq day-of-week u1)
)

(define-private (apply-monday-boost (motivation uint))
  (+ motivation (/ motivation u10)) ;; 10% boost on Mondays
)

(define-private (calculate-predicted-motivation (initial uint) (weeks-elapsed uint) (decay-rate uint))
  (let
    (
      (decay-factor (/ decay-rate u100))
      (remaining-factor (- u100 decay-factor))
    )
    (/ (* initial (pow remaining-factor weeks-elapsed)) u100)
  )
)

;; Read-only Functions
(define-read-only (get-user-data (user principal))
  (map-get? user-motivation-data { user: user })
)

(define-read-only (get-motivation-history (user principal) (entry-id uint))
  (map-get? motivation-history { user: user, entry-id: entry-id })
)

(define-read-only (get-weekly-prediction (user principal) (week-number uint))
  (map-get? weekly-predictions { user: user, week-number: week-number })
)

(define-read-only (get-decay-factor (factor-id uint))
  (map-get? decay-factors { factor-id: factor-id })
)

(define-read-only (get-baseline-decay-rate)
  (ok (var-get baseline-decay-rate))
)

(define-read-only (get-total-users)
  (ok (var-get total-users))
)

(define-read-only (get-total-records)
  (ok (var-get total-records))
)

(define-read-only (calculate-current-motivation (user principal))
  (match (get-user-data user)
    user-data
    (let
      (
        (weeks-since-monday (get-week-number (- stacks-block-height (get last-monday user-data))))
        (decay-rate (get average-decay user-data))
      )
      (ok (calculate-predicted-motivation (get current-motivation user-data) weeks-since-monday decay-rate))
    )
    (err err-not-found)
  )
)

(define-read-only (estimate-half-life (user principal))
  (match (get-user-data user)
    user-data
    (ok (calculate-half-life (get average-decay user-data)))
    (err err-not-found)
  )
)

;; Public Functions
(define-public (initialize-user (initial-motivation uint))
  (let
    (
      (user tx-sender)
    )
    (asserts! (> initial-motivation u0) err-invalid-input)
    (asserts! (is-none (get-user-data user)) err-already-exists)
    (map-set user-motivation-data
      { user: user }
      {
        initial-motivation: initial-motivation,
        current-motivation: initial-motivation,
        last-monday: stacks-block-height,
        streak-count: u0,
        total-entries: u0,
        average-decay: (var-get baseline-decay-rate)
      }
    )
    (var-set total-users (+ (var-get total-users) u1))
    (ok true)
  )
)

(define-public (record-motivation (motivation-level uint) (day-of-week uint) (notes (string-ascii 256)))
  (let
    (
      (user tx-sender)
      (user-data (unwrap! (get-user-data user) err-not-found))
      (entry-id (get total-entries user-data))
    )
    (asserts! (<= motivation-level u100) err-invalid-input)
    (asserts! (<= day-of-week u7) err-invalid-input)
    
    ;; Store history entry
    (map-set motivation-history
      { user: user, entry-id: entry-id }
      {
        motivation-level: motivation-level,
        timestamp: stacks-block-height,
        day-of-week: day-of-week,
        notes: notes
      }
    )
    
    ;; Update user data
    (map-set user-motivation-data
      { user: user }
      (merge user-data {
        current-motivation: motivation-level,
        last-monday: (if (is-monday day-of-week) stacks-block-height (get last-monday user-data)),
        total-entries: (+ entry-id u1)
      })
    )
    
    (var-set total-records (+ (var-get total-records) u1))
    (ok entry-id)
  )
)

(define-public (update-decay-average (new-decay uint))
  (let
    (
      (user tx-sender)
      (user-data (unwrap! (get-user-data user) err-not-found))
    )
    (asserts! (<= new-decay u100) err-invalid-input)
    (map-set user-motivation-data
      { user: user }
      (merge user-data { average-decay: new-decay })
    )
    (ok true)
  )
)

(define-public (create-weekly-prediction (week-number uint) (predicted-motivation uint))
  (let
    (
      (user tx-sender)
    )
    (asserts! (is-some (get-user-data user)) err-not-found)
    (asserts! (<= predicted-motivation u100) err-invalid-input)
    (map-set weekly-predictions
      { user: user, week-number: week-number }
      {
        predicted-motivation: predicted-motivation,
        actual-motivation: u0,
        accuracy-score: u0,
        half-life-days: u0
      }
    )
    (ok true)
  )
)

(define-public (update-prediction-accuracy (week-number uint) (actual-motivation uint))
  (let
    (
      (user tx-sender)
      (prediction (unwrap! (get-weekly-prediction user week-number) err-not-found))
      (predicted (get predicted-motivation prediction))
      (difference (if (> actual-motivation predicted)
                    (- actual-motivation predicted)
                    (- predicted actual-motivation)))
      (accuracy (- u100 (/ (* difference u100) predicted)))
    )
    (map-set weekly-predictions
      { user: user, week-number: week-number }
      (merge prediction {
        actual-motivation: actual-motivation,
        accuracy-score: accuracy
      })
    )
    (ok accuracy)
  )
)

;; Admin Functions
(define-public (set-baseline-decay-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-rate u100) err-invalid-input)
    (var-set baseline-decay-rate new-rate)
    (ok true)
  )
)

(define-public (add-decay-factor (factor-id uint) (factor-name (string-ascii 64)) (multiplier uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set decay-factors
      { factor-id: factor-id }
      {
        factor-name: factor-name,
        decay-multiplier: multiplier,
        is-active: true
      }
    )
    (ok true)
  )
)

(define-public (toggle-decay-factor (factor-id uint))
  (let
    (
      (factor (unwrap! (get-decay-factor factor-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set decay-factors
      { factor-id: factor-id }
      (merge factor { is-active: (not (get is-active factor)) })
    )
    (ok true)
  )
)

;; title: motivation-decay-predictor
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

