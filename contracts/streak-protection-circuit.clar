;; title: streak-protection-circuit
;; version: 1.0.0
;; summary: Temporarily suspends conflicting habits during lapses to protect long-term progress
;; description: This contract provides streak protection mechanisms by managing habit conflicts
;; and providing grace periods during temporary lapses. It helps users maintain long-term
;; adherence by intelligently suspending conflicting habits and tracking recovery progress.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-STREAK-NOT-FOUND (err u201))
(define-constant ERR-PROTECTION-NOT-FOUND (err u202))
(define-constant ERR-INVALID-GRACE-PERIOD (err u203))
(define-constant ERR-ALREADY-PROTECTED (err u204))
(define-constant ERR-NOT-IN-LAPSE (err u205))
(define-constant ERR-ALREADY-ACTIVE (err u206))
(define-constant ERR-EMPTY-NAME (err u207))

;; Status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-IN-LAPSE u2)
(define-constant STATUS-PROTECTED u3)
(define-constant STATUS-SUSPENDED u4)

;; Time constants (in blocks)
(define-constant DEFAULT-GRACE-PERIOD u144) ;; ~1 day
(define-constant MAX-GRACE-PERIOD u1008) ;; ~1 week
(define-constant MIN-GRACE-PERIOD u6) ;; ~1 hour

;; Data variables
(define-data-var next-streak-id uint u1)
(define-data-var next-protection-id uint u1)

;; Data maps

;; Stores streak information for habits
(define-map streaks
  { streak-id: uint }
  {
    owner: principal,
    habit-name: (string-ascii 50),
    current-streak: uint,
    longest-streak: uint,
    last-check-in: uint,
    status: uint,
    lapse-count: uint,
    total-check-ins: uint,
    created-at: uint
  }
)

;; Stores protection settings for streaks
(define-map protections
  { protection-id: uint }
  {
    owner: principal,
    streak-id: uint,
    grace-period: uint,
    protected-until: uint,
    lapse-started-at: uint,
    conflicting-habits: (list 5 uint),
    active: bool,
    created-at: uint
  }
)

;; Maps streaks to their active protection
(define-map streak-protection-mapping
  { streak-id: uint }
  { protection-id: uint }
)

;; Tracks suspended habits during protection
(define-map suspended-habits
  { protection-id: uint, habit-index: uint }
  { habit-id: uint, suspended-at: uint }
)

;; User streak count
(define-map user-streak-count
  { owner: principal }
  { count: uint }
)

;; User protection count
(define-map user-protection-count
  { owner: principal }
  { count: uint }
)

;; Public functions

;; Create a new streak tracker
(define-public (create-streak (habit-name (string-ascii 50)))
  (let
    (
      (streak-id (var-get next-streak-id))
      (caller tx-sender)
    )
    ;; Validate inputs
    (asserts! (> (len habit-name) u0) ERR-EMPTY-NAME)
    
    ;; Create streak
    (map-set streaks
      { streak-id: streak-id }
      {
        owner: caller,
        habit-name: habit-name,
        current-streak: u0,
        longest-streak: u0,
        last-check-in: stacks-block-height,
        status: STATUS-ACTIVE,
        lapse-count: u0,
        total-check-ins: u0,
        created-at: stacks-block-height
      }
    )
    
    ;; Update user streak count
    (map-set user-streak-count
      { owner: caller }
      { count: (+ (get-user-streak-count caller) u1) }
    )
    
    ;; Increment streak ID
    (var-set next-streak-id (+ streak-id u1))
    
    (ok streak-id)
  )
)

;; Check in to maintain streak
(define-public (check-in (streak-id uint))
  (let
    (
      (streak (unwrap! (map-get? streaks { streak-id: streak-id }) ERR-STREAK-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner streak) caller) ERR-NOT-AUTHORIZED)
    
    ;; Update streak
    (map-set streaks
      { streak-id: streak-id }
      (merge streak {
        current-streak: (+ (get current-streak streak) u1),
        longest-streak: (if (> (+ (get current-streak streak) u1) (get longest-streak streak))
          (+ (get current-streak streak) u1)
          (get longest-streak streak)
        ),
        last-check-in: stacks-block-height,
        total-check-ins: (+ (get total-check-ins streak) u1),
        status: STATUS-ACTIVE
      })
    )
    
    (ok true)
  )
)

;; Record a lapse in the habit
(define-public (record-lapse (streak-id uint))
  (let
    (
      (streak (unwrap! (map-get? streaks { streak-id: streak-id }) ERR-STREAK-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner streak) caller) ERR-NOT-AUTHORIZED)
    
    ;; Update streak status
    (map-set streaks
      { streak-id: streak-id }
      (merge streak {
        status: STATUS-IN-LAPSE,
        lapse-count: (+ (get lapse-count streak) u1),
        current-streak: u0
      })
    )
    
    (ok true)
  )
)

;; Create protection for a streak during lapse
(define-public (create-protection (streak-id uint) (grace-period uint) (conflicting-habits (list 5 uint)))
  (let
    (
      (protection-id (var-get next-protection-id))
      (streak (unwrap! (map-get? streaks { streak-id: streak-id }) ERR-STREAK-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner streak) caller) ERR-NOT-AUTHORIZED)
    
    ;; Validate grace period
    (asserts! (and (>= grace-period MIN-GRACE-PERIOD) (<= grace-period MAX-GRACE-PERIOD)) ERR-INVALID-GRACE-PERIOD)
    
    ;; Ensure streak is in lapse
    (asserts! (is-eq (get status streak) STATUS-IN-LAPSE) ERR-NOT-IN-LAPSE)
    
    ;; Create protection
    (map-set protections
      { protection-id: protection-id }
      {
        owner: caller,
        streak-id: streak-id,
        grace-period: grace-period,
        protected-until: (+ stacks-block-height grace-period),
        lapse-started-at: stacks-block-height,
        conflicting-habits: conflicting-habits,
        active: true,
        created-at: stacks-block-height
      }
    )
    
    ;; Map streak to protection
    (map-set streak-protection-mapping
      { streak-id: streak-id }
      { protection-id: protection-id }
    )
    
    ;; Update streak status
    (map-set streaks
      { streak-id: streak-id }
      (merge streak { status: STATUS-PROTECTED })
    )
    
    ;; Update user protection count
    (map-set user-protection-count
      { owner: caller }
      { count: (+ (get-user-protection-count caller) u1) }
    )
    
    ;; Increment protection ID
    (var-set next-protection-id (+ protection-id u1))
    
    (ok protection-id)
  )
)

;; End protection and resume normal tracking
(define-public (end-protection (protection-id uint))
  (let
    (
      (protection (unwrap! (map-get? protections { protection-id: protection-id }) ERR-PROTECTION-NOT-FOUND))
      (streak (unwrap! (map-get? streaks { streak-id: (get streak-id protection) }) ERR-STREAK-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner protection) caller) ERR-NOT-AUTHORIZED)
    
    ;; Deactivate protection
    (map-set protections
      { protection-id: protection-id }
      (merge protection { active: false })
    )
    
    ;; Update streak status
    (map-set streaks
      { streak-id: (get streak-id protection) }
      (merge streak { status: STATUS-ACTIVE })
    )
    
    (ok true)
  )
)

;; Suspend a conflicting habit
(define-public (suspend-habit (protection-id uint) (habit-id uint) (habit-index uint))
  (let
    (
      (protection (unwrap! (map-get? protections { protection-id: protection-id }) ERR-PROTECTION-NOT-FOUND))
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner protection) tx-sender) ERR-NOT-AUTHORIZED)
    
    ;; Record suspension
    (map-set suspended-habits
      { protection-id: protection-id, habit-index: habit-index }
      { habit-id: habit-id, suspended-at: stacks-block-height }
    )
    
    (ok true)
  )
)

;; Read-only functions

;; Get streak details
(define-read-only (get-streak (streak-id uint))
  (map-get? streaks { streak-id: streak-id })
)

;; Get protection details
(define-read-only (get-protection (protection-id uint))
  (map-get? protections { protection-id: protection-id })
)

;; Get protection for a streak
(define-read-only (get-streak-protection (streak-id uint))
  (map-get? streak-protection-mapping { streak-id: streak-id })
)

;; Get suspended habit details
(define-read-only (get-suspended-habit (protection-id uint) (habit-index uint))
  (map-get? suspended-habits { protection-id: protection-id, habit-index: habit-index })
)

;; Get user streak count
(define-read-only (get-user-streak-count (owner principal))
  (default-to u0 (get count (map-get? user-streak-count { owner: owner })))
)

;; Get user protection count
(define-read-only (get-user-protection-count (owner principal))
  (default-to u0 (get count (map-get? user-protection-count { owner: owner })))
)

;; Check if protection is expired
(define-read-only (is-protection-expired (protection-id uint))
  (match (map-get? protections { protection-id: protection-id })
    protection (>= stacks-block-height (get protected-until protection))
    true
  )
)

;; Calculate streak adherence rate
(define-read-only (get-adherence-rate (streak-id uint))
  (match (map-get? streaks { streak-id: streak-id })
    streak (if (> (get total-check-ins streak) u0)
      (/ (* (get longest-streak streak) u100) (+ (get total-check-ins streak) (get lapse-count streak)))
      u0
    )
    u0
  )
)

;; Check if streak is currently protected
(define-read-only (is-streak-protected (streak-id uint))
  (match (map-get? streaks { streak-id: streak-id })
    streak (is-eq (get status streak) STATUS-PROTECTED)
    false
  )
)

