;; title: leggings-per-visit-depreciation-model
;; version: 1.0.0
;; summary: Calculates cost-per-squat including laundry procrastination
;; description: Tracks equipment purchases, gym visits, and calculates the true cost
;; of fitness by factoring in depreciation and laundry-induced wear and tear.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-zero-division (err u105))

;; Base depreciation rate per day (1% = 100, so 0.5% = 50)
(define-constant base-depreciation-rate u50)

;; Laundry procrastination multiplier (100 = 1x, 150 = 1.5x)
(define-constant laundry-multiplier-base u100)

;; Data Variables
(define-data-var equipment-id-nonce uint u0)
(define-data-var visit-id-nonce uint u0)
(define-data-var total-members uint u0)

;; Data Maps

;; Equipment tracking: stores all gym equipment purchases
(define-map equipment
  { equipment-id: uint }
  {
    owner: principal,
    name: (string-ascii 64),
    purchase-cost: uint,
    purchase-date: uint,
    expected-lifespan-days: uint,
    laundry-delay-factor: uint,
    current-depreciation: uint,
    is-active: bool
  }
)

;; Visit records: tracks each gym visit
(define-map visits
  { visit-id: uint }
  {
    member: principal,
    timestamp: uint,
    duration-minutes: uint,
    equipment-used: (list 10 uint),
    exercise-count: uint
  }
)

;; Member statistics: aggregated stats per member
(define-map member-stats
  { member: principal }
  {
    total-visits: uint,
    total-equipment-cost: uint,
    total-exercise-count: uint,
    first-visit-date: uint,
    last-visit-date: uint,
    equipment-count: uint
  }
)

;; Member equipment ownership mapping
(define-map member-equipment
  { member: principal, equipment-id: uint }
  { owned: bool }
)

;; Public Functions

;; Add new equipment purchase
(define-public (add-equipment 
    (name (string-ascii 64))
    (purchase-cost uint)
    (expected-lifespan-days uint)
    (laundry-delay-factor uint))
  (let
    (
      (new-id (+ (var-get equipment-id-nonce) u1))
      (current-time stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> purchase-cost u0) err-invalid-input)
    (asserts! (> expected-lifespan-days u0) err-invalid-input)
    (asserts! (<= laundry-delay-factor u500) err-invalid-input)
    
    ;; Store equipment data
    (map-set equipment
      { equipment-id: new-id }
      {
        owner: tx-sender,
        name: name,
        purchase-cost: purchase-cost,
        purchase-date: current-time,
        expected-lifespan-days: expected-lifespan-days,
        laundry-delay-factor: laundry-delay-factor,
        current-depreciation: u0,
        is-active: true
      }
    )
    
    ;; Mark equipment ownership
    (map-set member-equipment
      { member: tx-sender, equipment-id: new-id }
      { owned: true }
    )
    
    ;; Update member stats
    (match (map-get? member-stats { member: tx-sender })
      existing-stats
        (map-set member-stats
          { member: tx-sender }
          (merge existing-stats {
            total-equipment-cost: (+ (get total-equipment-cost existing-stats) purchase-cost),
            equipment-count: (+ (get equipment-count existing-stats) u1)
          })
        )
      ;; Create new member stats if not exists
      (map-set member-stats
        { member: tx-sender }
        {
          total-visits: u0,
          total-equipment-cost: purchase-cost,
          total-exercise-count: u0,
          first-visit-date: u0,
          last-visit-date: u0,
          equipment-count: u1
        }
      )
    )
    
    ;; Increment nonce
    (var-set equipment-id-nonce new-id)
    
    (ok new-id)
  )
)

;; Log a gym visit
(define-public (log-visit
    (duration-minutes uint)
    (equipment-used (list 10 uint))
    (exercise-count uint))
  (let
    (
      (new-visit-id (+ (var-get visit-id-nonce) u1))
      (current-time stacks-block-height)
    )
    ;; Validate inputs
    (asserts! (> duration-minutes u0) err-invalid-input)
    (asserts! (> exercise-count u0) err-invalid-input)
    
    ;; Store visit record
    (map-set visits
      { visit-id: new-visit-id }
      {
        member: tx-sender,
        timestamp: current-time,
        duration-minutes: duration-minutes,
        equipment-used: equipment-used,
        exercise-count: exercise-count
      }
    )
    
    ;; Update member stats
    (match (map-get? member-stats { member: tx-sender })
      existing-stats
        (map-set member-stats
          { member: tx-sender }
          (merge existing-stats {
            total-visits: (+ (get total-visits existing-stats) u1),
            total-exercise-count: (+ (get total-exercise-count existing-stats) exercise-count),
            last-visit-date: current-time,
            first-visit-date: (if (is-eq (get first-visit-date existing-stats) u0)
                                current-time
                                (get first-visit-date existing-stats))
          })
        )
      ;; Create new stats if member doesn't exist
      (map-set member-stats
        { member: tx-sender }
        {
          total-visits: u1,
          total-equipment-cost: u0,
          total-exercise-count: exercise-count,
          first-visit-date: current-time,
          last-visit-date: current-time,
          equipment-count: u0
        }
      )
    )
    
    ;; Update equipment depreciation for used items
    (map update-equipment-depreciation equipment-used)
    
    ;; Increment visit nonce
    (var-set visit-id-nonce new-visit-id)
    
    (ok new-visit-id)
  )
)

;; Deactivate equipment (mark as no longer in use)
(define-public (deactivate-equipment (equipment-id uint))
  (let
    (
      (equipment-data (unwrap! (map-get? equipment { equipment-id: equipment-id }) err-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner equipment-data) tx-sender) err-unauthorized)
    
    ;; Update equipment status
    (map-set equipment
      { equipment-id: equipment-id }
      (merge equipment-data { is-active: false })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get equipment details
(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment { equipment-id: equipment-id })
)

;; Get visit details
(define-read-only (get-visit (visit-id uint))
  (map-get? visits { visit-id: visit-id })
)

;; Get member statistics
(define-read-only (get-member-stats (member principal))
  (map-get? member-stats { member: member })
)

;; Calculate cost per visit for a member
(define-read-only (calculate-cost-per-visit (member principal))
  (match (map-get? member-stats { member: member })
    stats
      (if (> (get total-visits stats) u0)
        (ok (/ (get total-equipment-cost stats) (get total-visits stats)))
        err-zero-division
      )
    err-not-found
  )
)

;; Calculate cost per exercise/squat for a member
(define-read-only (calculate-cost-per-exercise (member principal))
  (match (map-get? member-stats { member: member })
    stats
      (if (> (get total-exercise-count stats) u0)
        (ok (/ (get total-equipment-cost stats) (get total-exercise-count stats)))
        err-zero-division
      )
    err-not-found
  )
)

;; Calculate equipment depreciation
(define-read-only (calculate-depreciation (equipment-id uint))
  (match (map-get? equipment { equipment-id: equipment-id })
    equip-data
      (let
        (
          (days-elapsed (- stacks-block-height (get purchase-date equip-data)))
          (base-depreciation (/ (* (get purchase-cost equip-data) base-depreciation-rate days-elapsed) u10000))
          (laundry-factor (+ laundry-multiplier-base (get laundry-delay-factor equip-data)))
          (total-depreciation (/ (* base-depreciation laundry-factor) laundry-multiplier-base))
        )
        (ok total-depreciation)
      )
    err-not-found
  )
)

;; Get current equipment value (original cost - depreciation)
(define-read-only (get-equipment-current-value (equipment-id uint))
  (match (map-get? equipment { equipment-id: equipment-id })
    equip-data
      (match (calculate-depreciation equipment-id)
        depreciation
          (let
            (
              (purchase-cost (get purchase-cost equip-data))
              (current-value (if (> purchase-cost depreciation)
                              (- purchase-cost depreciation)
                              u0))
            )
            (ok current-value)
          )
        error-val (err error-val)
      )
    err-not-found
  )
)

;; Check if member owns equipment
(define-read-only (member-owns-equipment (member principal) (equipment-id uint))
  (default-to false (get owned (map-get? member-equipment { member: member, equipment-id: equipment-id })))
)

;; Get ROI analysis for member
(define-read-only (get-roi-analysis (member principal))
  (match (map-get? member-stats { member: member })
    stats
      (ok {
        total-spent: (get total-equipment-cost stats),
        total-visits: (get total-visits stats),
        total-exercises: (get total-exercise-count stats),
        cost-per-visit: (if (> (get total-visits stats) u0)
                          (/ (get total-equipment-cost stats) (get total-visits stats))
                          u0),
        cost-per-exercise: (if (> (get total-exercise-count stats) u0)
                            (/ (get total-equipment-cost stats) (get total-exercise-count stats))
                            u0),
        equipment-owned: (get equipment-count stats),
        days-active: (if (> (get first-visit-date stats) u0)
                      (- (get last-visit-date stats) (get first-visit-date stats))
                      u0)
      })
    err-not-found
  )
)

;; Private Functions

;; Helper function to update equipment depreciation after use
(define-private (update-equipment-depreciation (equipment-id uint))
  (match (map-get? equipment { equipment-id: equipment-id })
    equip-data
      (match (calculate-depreciation equipment-id)
        new-depreciation
          (begin
            (map-set equipment
              { equipment-id: equipment-id }
              (merge equip-data { current-depreciation: new-depreciation })
            )
            true
          )
        error-val false
      )
    false
  )
)

