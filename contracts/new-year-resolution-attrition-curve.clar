;; title: new-year-resolution-attrition-curve
;; version: 1.0.0
;; summary: Forecasts drop-off by week three with confounding brunch variables
;; description: Tracks New Year's resolutions, monitors weekly attendance patterns,
;; analyzes external factors (brunch invitations, weather, Netflix), and predicts
;; long-term commitment sustainability with attrition curve modeling.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-week (err u205))
(define-constant err-resolution-ended (err u206))

;; Maximum weeks to track (52 weeks = 1 year)
(define-constant max-weeks u52)

;; Sustainability score thresholds
(define-constant excellent-threshold u80)
(define-constant good-threshold u60)
(define-constant fair-threshold u40)

;; Confounding factor impact values (penalty points)
(define-constant brunch-penalty u5)
(define-constant weather-penalty u3)
(define-constant netflix-penalty u4)
(define-constant holiday-penalty u6)
(define-constant work-penalty u2)

;; Data Variables
(define-data-var resolution-id-nonce uint u0)
(define-data-var week-record-nonce uint u0)
(define-data-var total-resolutions uint u0)
(define-data-var total-active-resolutions uint u0)

;; Data Maps

;; Resolution tracking: stores New Year's resolution commitments
(define-map resolutions
  { resolution-id: uint }
  {
    member: principal,
    description: (string-ascii 128),
    start-date: uint,
    target-frequency: uint,
    current-week: uint,
    total-attendance: uint,
    total-missed: uint,
    is-active: bool,
    end-date: uint
  }
)

;; Weekly records: detailed week-by-week tracking
(define-map weekly-records
  { resolution-id: uint, week-number: uint }
  {
    actual-visits: uint,
    target-visits: uint,
    confounding-factors: (list 10 (string-ascii 32)),
    factor-count: uint,
    adherence-percentage: uint,
    timestamp: uint
  }
)

;; Member resolution mapping
(define-map member-resolutions
  { member: principal }
  {
    total-resolutions: uint,
    active-resolutions: uint,
    completed-resolutions: uint,
    average-duration-weeks: uint,
    best-streak: uint
  }
)

;; Attrition analysis cache
(define-map attrition-analysis
  { resolution-id: uint }
  {
    attrition-velocity: uint,
    predicted-dropout-week: uint,
    sustainability-score: uint,
    last-updated: uint
  }
)

;; Public Functions

;; Start a new resolution
(define-public (start-resolution
    (description (string-ascii 128))
    (target-frequency uint))
  (let
    (
      (new-id (+ (var-get resolution-id-nonce) u1))
      (current-time stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> target-frequency u0) err-invalid-input)
    (asserts! (<= target-frequency u7) err-invalid-input)
    
    ;; Create resolution record
    (map-set resolutions
      { resolution-id: new-id }
      {
        member: tx-sender,
        description: description,
        start-date: current-time,
        target-frequency: target-frequency,
        current-week: u0,
        total-attendance: u0,
        total-missed: u0,
        is-active: true,
        end-date: u0
      }
    )
    
    ;; Update member resolution stats
    (match (map-get? member-resolutions { member: tx-sender })
      existing-stats
        (map-set member-resolutions
          { member: tx-sender }
          (merge existing-stats {
            total-resolutions: (+ (get total-resolutions existing-stats) u1),
            active-resolutions: (+ (get active-resolutions existing-stats) u1)
          })
        )
      ;; Create new member stats
      (map-set member-resolutions
        { member: tx-sender }
        {
          total-resolutions: u1,
          active-resolutions: u1,
          completed-resolutions: u0,
          average-duration-weeks: u0,
          best-streak: u0
        }
      )
    )
    
    ;; Increment counters
    (var-set resolution-id-nonce new-id)
    (var-set total-resolutions (+ (var-get total-resolutions) u1))
    (var-set total-active-resolutions (+ (var-get total-active-resolutions) u1))
    
    (ok new-id)
  )
)

;; Record weekly attendance
(define-public (record-week
    (resolution-id uint)
    (actual-visits uint)
    (confounding-factors (list 10 (string-ascii 32))))
  (let
    (
      (resolution-data (unwrap! (map-get? resolutions { resolution-id: resolution-id }) err-not-found))
      (current-time stacks-block-height)
      (next-week (+ (get current-week resolution-data) u1))
      (target-visits (get target-frequency resolution-data))
      (adherence (if (> target-visits u0)
                   (/ (* actual-visits u100) target-visits)
                   u0))
      (factor-count (len confounding-factors))
    )
    ;; Validate
    (asserts! (is-eq (get member resolution-data) tx-sender) err-unauthorized)
    (asserts! (get is-active resolution-data) err-resolution-ended)
    (asserts! (<= next-week max-weeks) err-invalid-week)
    (asserts! (<= actual-visits target-visits) err-invalid-input)
    
    ;; Record weekly data
    (map-set weekly-records
      { resolution-id: resolution-id, week-number: next-week }
      {
        actual-visits: actual-visits,
        target-visits: target-visits,
        confounding-factors: confounding-factors,
        factor-count: factor-count,
        adherence-percentage: adherence,
        timestamp: current-time
      }
    )
    
    ;; Update resolution data
    (map-set resolutions
      { resolution-id: resolution-id }
      (merge resolution-data {
        current-week: next-week,
        total-attendance: (+ (get total-attendance resolution-data) actual-visits),
        total-missed: (+ (get total-missed resolution-data) (- target-visits actual-visits))
      })
    )
    
    ;; Update attrition analysis
    (try! (update-attrition-analysis resolution-id))
    
    (ok next-week)
  )
)

;; End a resolution
(define-public (end-resolution (resolution-id uint))
  (let
    (
      (resolution-data (unwrap! (map-get? resolutions { resolution-id: resolution-id }) err-not-found))
      (current-time stacks-block-height)
    )
    ;; Validate
    (asserts! (is-eq (get member resolution-data) tx-sender) err-unauthorized)
    (asserts! (get is-active resolution-data) err-resolution-ended)
    
    ;; Update resolution
    (map-set resolutions
      { resolution-id: resolution-id }
      (merge resolution-data {
        is-active: false,
        end-date: current-time
      })
    )
    
    ;; Update member stats
    (match (map-get? member-resolutions { member: tx-sender })
      member-stats
        (map-set member-resolutions
          { member: tx-sender }
          (merge member-stats {
            active-resolutions: (- (get active-resolutions member-stats) u1),
            completed-resolutions: (+ (get completed-resolutions member-stats) u1)
          })
        )
      true
    )
    
    ;; Update global counter
    (var-set total-active-resolutions (- (var-get total-active-resolutions) u1))
    
    (ok true)
  )
)

;; Update attrition analysis for a resolution
(define-public (update-attrition-analysis (resolution-id uint))
  (let
    (
      (resolution-data (unwrap! (map-get? resolutions { resolution-id: resolution-id }) err-not-found))
      (current-week (get current-week resolution-data))
      (total-expected (* (get target-frequency resolution-data) current-week))
      (total-actual (get total-attendance resolution-data))
      (attrition-vel (if (> total-expected u0)
                       (- u100 (/ (* total-actual u100) total-expected))
                       u0))
      (sustainability (if (> total-expected u0)
                        (/ (* total-actual u100) total-expected)
                        u100))
      (predicted-dropout (if (> attrition-vel u10)
                          (+ current-week (/ u100 attrition-vel))
                          max-weeks))
    )
    ;; Store analysis
    (map-set attrition-analysis
      { resolution-id: resolution-id }
      {
        attrition-velocity: attrition-vel,
        predicted-dropout-week: predicted-dropout,
        sustainability-score: sustainability,
        last-updated: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get resolution details
(define-read-only (get-resolution (resolution-id uint))
  (map-get? resolutions { resolution-id: resolution-id })
)

;; Get weekly record
(define-read-only (get-week-record (resolution-id uint) (week-number uint))
  (map-get? weekly-records { resolution-id: resolution-id, week-number: week-number })
)

;; Get member resolution stats
(define-read-only (get-member-stats (member principal))
  (map-get? member-resolutions { member: member })
)

;; Get attrition analysis
(define-read-only (get-attrition-data (resolution-id uint))
  (map-get? attrition-analysis { resolution-id: resolution-id })
)

;; Calculate overall adherence rate
(define-read-only (calculate-adherence-rate (resolution-id uint))
  (match (map-get? resolutions { resolution-id: resolution-id })
    resolution-data
      (let
        (
          (current-week (get current-week resolution-data))
          (total-expected (* (get target-frequency resolution-data) current-week))
          (total-actual (get total-attendance resolution-data))
        )
        (if (> total-expected u0)
          (ok (/ (* total-actual u100) total-expected))
          (ok u0)
        )
      )
    err-not-found
  )
)

;; Get sustainability rating
(define-read-only (get-sustainability-rating (resolution-id uint))
  (match (map-get? attrition-analysis { resolution-id: resolution-id })
    analysis
      (let
        (
          (score (get sustainability-score analysis))
        )
        (ok (if (>= score excellent-threshold)
              "excellent"
              (if (>= score good-threshold)
                "good"
                (if (>= score fair-threshold)
                  "fair"
                  "poor"))))
      )
    err-not-found
  )
)

;; Calculate resolution half-life (week where adherence drops to 50%)
(define-read-only (calculate-half-life (resolution-id uint))
  (match (map-get? resolutions { resolution-id: resolution-id })
    resolution-data
      (let
        (
          (current-week (get current-week resolution-data))
          (adherence-rate (unwrap! (calculate-adherence-rate resolution-id) err-not-found))
        )
        (if (< adherence-rate u50)
          ;; Already below 50%
          (ok current-week)
          ;; Estimate based on current attrition
          (match (map-get? attrition-analysis { resolution-id: resolution-id })
            analysis
              (let
                (
                  (attrition-vel (get attrition-velocity analysis))
                  (weeks-to-half (if (> attrition-vel u0)
                                   (/ (- adherence-rate u50) attrition-vel)
                                   max-weeks))
                )
                (ok (+ current-week weeks-to-half))
              )
            (ok max-weeks)
          )
        )
      )
    err-not-found
  )
)

;; Analyze confounding factor impact
(define-read-only (get-confounding-impact (resolution-id uint) (week-number uint))
  (match (map-get? weekly-records { resolution-id: resolution-id, week-number: week-number })
    week-data
      (ok {
        factors: (get confounding-factors week-data),
        factor-count: (get factor-count week-data),
        estimated-impact: (* (get factor-count week-data) u3),
        adherence-affected: (get adherence-percentage week-data)
      })
    err-not-found
  )
)

;; Get comprehensive resolution analysis
(define-read-only (get-full-analysis (resolution-id uint))
  (match (map-get? resolutions { resolution-id: resolution-id })
    resolution-data
      (let
        (
          (adherence (unwrap! (calculate-adherence-rate resolution-id) err-not-found))
          (half-life (unwrap! (calculate-half-life resolution-id) err-not-found))
          (attrition (map-get? attrition-analysis { resolution-id: resolution-id }))
          (rating (unwrap! (get-sustainability-rating resolution-id) err-not-found))
        )
        (ok {
          resolution-id: resolution-id,
          current-week: (get current-week resolution-data),
          adherence-rate: adherence,
          half-life-week: half-life,
          sustainability-rating: rating,
          total-attendance: (get total-attendance resolution-data),
          total-missed: (get total-missed resolution-data),
          is-active: (get is-active resolution-data),
          attrition-velocity: (default-to u0 (get attrition-velocity attrition)),
          predicted-dropout: (default-to max-weeks (get predicted-dropout-week attrition))
        })
      )
    err-not-found
  )
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-resolutions: (var-get total-resolutions),
    active-resolutions: (var-get total-active-resolutions),
    completed-resolutions: (- (var-get total-resolutions) (var-get total-active-resolutions))
  })
)

;; Private Functions

;; Helper to calculate weekly streak
(define-private (calculate-streak (resolution-id uint) (up-to-week uint))
  (let
    (
      (resolution-data (unwrap! (map-get? resolutions { resolution-id: resolution-id }) u0))
    )
    ;; Simplified streak calculation - would iterate through weeks in production
    u0
  )
)

