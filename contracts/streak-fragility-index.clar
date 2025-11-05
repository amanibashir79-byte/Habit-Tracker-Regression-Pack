;; Streak Fragility Index
;; Quantifies the risk of losing momentum to a single donut

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-streak-broken (err u103))
(define-constant err-already-exists (err u104))
(define-constant max-fragility-score u100)

;; Data Variables
(define-data-var total-streaks uint u0)
(define-data-var total-breaks uint u0)
(define-data-var global-fragility-index uint u50)

;; Data Maps
(define-map streak-data
  { user: principal }
  {
    current-streak: uint,
    longest-streak: uint,
    total-breaks: uint,
    fragility-score: uint,
    risk-level: uint,
    last-activity: uint,
    creation-time: uint
  }
)

(define-map temptation-events
  { user: principal, event-id: uint }
  {
    temptation-type: (string-ascii 128),
    severity: uint,
    resisted: bool,
    impact-score: uint,
    timestamp: uint,
    notes: (string-ascii 256)
  }
)

(define-map break-history
  { user: principal, break-id: uint }
  {
    streak-length: uint,
    break-reason: (string-ascii 256),
    recovery-time: uint,
    timestamp: uint
  }
)

(define-map risk-factors
  { factor-id: uint }
  {
    factor-name: (string-ascii 128),
    base-risk: uint,
    multiplier: uint,
    category: (string-ascii 64)
  }
)

(define-map user-vulnerabilities
  { user: principal, vulnerability-id: uint }
  {
    factor-id: uint,
    personal-multiplier: uint,
    occurrences: uint,
    last-occurrence: uint
  }
)

;; Private Functions
(define-private (calculate-fragility (streak-length uint) (breaks uint) (temptations uint))
  (let
    (
      (streak-factor (if (> streak-length u0) (/ u1000 streak-length) u100))
      (break-factor (* breaks u5))
      (temptation-factor (* temptations u3))
      (total-score (+ streak-factor (+ break-factor temptation-factor)))
    )
    (if (> total-score max-fragility-score)
      max-fragility-score
      total-score
    )
  )
)

(define-private (calculate-risk-level (fragility-score uint))
  (if (>= fragility-score u75)
    u5 ;; Critical
    (if (>= fragility-score u60)
      u4 ;; High
      (if (>= fragility-score u40)
        u3 ;; Medium
        (if (>= fragility-score u20)
          u2 ;; Low
          u1 ;; Minimal
        )
      )
    )
  )
)

(define-private (calculate-impact-score (severity uint) (resisted bool))
  (if resisted
    (/ severity u2) ;; Reduced impact if resisted
    severity ;; Full impact if not resisted
  )
)

(define-private (update-fragility-score (user principal) (new-impact uint))
  (match (map-get? streak-data { user: user })
    data
    (let
      (
        (current-score (get fragility-score data))
        (adjusted-score (+ current-score new-impact))
        (final-score (if (> adjusted-score max-fragility-score) max-fragility-score adjusted-score))
      )
      (ok final-score)
    )
    (err err-not-found)
  )
)

(define-private (days-since-last-activity (last-activity uint))
  (if (>= stacks-block-height last-activity)
    (/ (- stacks-block-height last-activity) u144) ;; Assuming ~144 blocks per day
    u0
  )
)

;; Read-only Functions
(define-read-only (get-streak-data (user principal))
  (map-get? streak-data { user: user })
)

(define-read-only (get-temptation-event (user principal) (event-id uint))
  (map-get? temptation-events { user: user, event-id: event-id })
)

(define-read-only (get-break-history (user principal) (break-id uint))
  (map-get? break-history { user: user, break-id: break-id })
)

(define-read-only (get-risk-factor (factor-id uint))
  (map-get? risk-factors { factor-id: factor-id })
)

(define-read-only (get-user-vulnerability (user principal) (vulnerability-id uint))
  (map-get? user-vulnerabilities { user: user, vulnerability-id: vulnerability-id })
)

(define-read-only (get-global-fragility-index)
  (ok (var-get global-fragility-index))
)

(define-read-only (get-total-streaks)
  (ok (var-get total-streaks))
)

(define-read-only (get-total-breaks)
  (ok (var-get total-breaks))
)

(define-read-only (calculate-current-risk (user principal))
  (match (get-streak-data user)
    data
    (let
      (
        (days-inactive (days-since-last-activity (get last-activity data)))
        (inactivity-penalty (* days-inactive u2))
        (base-fragility (get fragility-score data))
        (total-risk (+ base-fragility inactivity-penalty))
      )
      (ok (if (> total-risk max-fragility-score) max-fragility-score total-risk))
    )
    (err err-not-found)
  )
)

(define-read-only (is-streak-at-risk (user principal))
  (match (calculate-current-risk user)
    risk
    (ok (>= risk u60))
    error
    (err error)
  )
)

;; Public Functions
(define-public (initialize-streak)
  (let
    (
      (user tx-sender)
    )
    (asserts! (is-none (get-streak-data user)) err-already-exists)
    (map-set streak-data
      { user: user }
      {
        current-streak: u0,
        longest-streak: u0,
        total-breaks: u0,
        fragility-score: u0,
        risk-level: u1,
        last-activity: stacks-block-height,
        creation-time: stacks-block-height
      }
    )
    (var-set total-streaks (+ (var-get total-streaks) u1))
    (ok true)
  )
)

(define-public (increment-streak)
  (let
    (
      (user tx-sender)
      (data (unwrap! (get-streak-data user) err-not-found))
      (new-streak (+ (get current-streak data) u1))
      (new-longest (if (> new-streak (get longest-streak data)) new-streak (get longest-streak data)))
      ;; Decrease fragility as streak grows
      (new-fragility (if (> (get fragility-score data) u5) (- (get fragility-score data) u2) u0))
    )
    (map-set streak-data
      { user: user }
      (merge data {
        current-streak: new-streak,
        longest-streak: new-longest,
        fragility-score: new-fragility,
        risk-level: (calculate-risk-level new-fragility),
        last-activity: stacks-block-height
      })
    )
    (ok new-streak)
  )
)

(define-public (break-streak (reason (string-ascii 256)))
  (let
    (
      (user tx-sender)
      (data (unwrap! (get-streak-data user) err-not-found))
      (break-id (get total-breaks data))
    )
    ;; Record break history
    (map-set break-history
      { user: user, break-id: break-id }
      {
        streak-length: (get current-streak data),
        break-reason: reason,
        recovery-time: u0,
        timestamp: stacks-block-height
      }
    )
    
    ;; Update streak data
    (map-set streak-data
      { user: user }
      (merge data {
        current-streak: u0,
        total-breaks: (+ break-id u1),
        fragility-score: max-fragility-score,
        risk-level: u5,
        last-activity: stacks-block-height
      })
    )
    
    (var-set total-breaks (+ (var-get total-breaks) u1))
    (ok true)
  )
)

(define-public (record-temptation (temptation-type (string-ascii 128)) (severity uint) (resisted bool) (notes (string-ascii 256)))
  (let
    (
      (user tx-sender)
      (data (unwrap! (get-streak-data user) err-not-found))
      (event-id (get current-streak data))
      (impact (calculate-impact-score severity resisted))
      (new-fragility-result (unwrap! (update-fragility-score user impact) err-not-found))
    )
    (asserts! (<= severity u100) err-invalid-input)
    
    ;; Record temptation event
    (map-set temptation-events
      { user: user, event-id: event-id }
      {
        temptation-type: temptation-type,
        severity: severity,
        resisted: resisted,
        impact-score: impact,
        timestamp: stacks-block-height,
        notes: notes
      }
    )
    
    ;; Update fragility score
    (map-set streak-data
      { user: user }
      (merge data {
        fragility-score: new-fragility-result,
        risk-level: (calculate-risk-level new-fragility-result),
        last-activity: stacks-block-height
      })
    )
    
    (ok impact)
  )
)

(define-public (add-vulnerability (vulnerability-id uint) (factor-id uint) (personal-multiplier uint))
  (let
    (
      (user tx-sender)
    )
    (asserts! (is-some (get-streak-data user)) err-not-found)
    (asserts! (<= personal-multiplier u200) err-invalid-input)
    (map-set user-vulnerabilities
      { user: user, vulnerability-id: vulnerability-id }
      {
        factor-id: factor-id,
        personal-multiplier: personal-multiplier,
        occurrences: u0,
        last-occurrence: u0
      }
    )
    (ok true)
  )
)

(define-public (update-vulnerability-occurrence (vulnerability-id uint))
  (let
    (
      (user tx-sender)
      (vulnerability (unwrap! (get-user-vulnerability user vulnerability-id) err-not-found))
    )
    (map-set user-vulnerabilities
      { user: user, vulnerability-id: vulnerability-id }
      (merge vulnerability {
        occurrences: (+ (get occurrences vulnerability) u1),
        last-occurrence: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Admin Functions
(define-public (set-global-fragility-index (new-index uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-index max-fragility-score) err-invalid-input)
    (var-set global-fragility-index new-index)
    (ok true)
  )
)

(define-public (add-risk-factor (factor-id uint) (factor-name (string-ascii 128)) (base-risk uint) (multiplier uint) (category (string-ascii 64)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= base-risk max-fragility-score) err-invalid-input)
    (map-set risk-factors
      { factor-id: factor-id }
      {
        factor-name: factor-name,
        base-risk: base-risk,
        multiplier: multiplier,
        category: category
      }
    )
    (ok true)
  )
)

(define-public (reset-streak-data (user principal))
  (let
    (
      (data (unwrap! (get-streak-data user) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set streak-data
      { user: user }
      (merge data {
        current-streak: u0,
        fragility-score: u0,
        risk-level: u1
      })
    )
    (ok true)
  )
)

;; title: streak-fragility-index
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

