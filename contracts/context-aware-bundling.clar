;; title: context-aware-bundling
;; version: 1.0.0
;; summary: Groups habits with similar triggers and rewards to maximize adherence
;; description: This contract enables intelligent habit bundling based on contextual triggers,
;; temporal patterns, and reward mechanisms. Users can create habit stacks that leverage
;; similar contexts to improve adherence rates.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-HABIT-NOT-FOUND (err u101))
(define-constant ERR-BUNDLE-NOT-FOUND (err u102))
(define-constant ERR-INVALID-TRIGGER (err u103))
(define-constant ERR-INVALID-REWARD (err u104))
(define-constant ERR-ALREADY-EXISTS (err u105))
(define-constant ERR-EMPTY-NAME (err u106))
(define-constant ERR-BUNDLE-FULL (err u107))

;; Trigger type constants
(define-constant TRIGGER-TIME u1)
(define-constant TRIGGER-LOCATION u2)
(define-constant TRIGGER-EMOTION u3)
(define-constant TRIGGER-EVENT u4)

;; Reward type constants
(define-constant REWARD-INTRINSIC u1)
(define-constant REWARD-EXTRINSIC u2)
(define-constant REWARD-SOCIAL u3)

;; Maximum habits per bundle
(define-constant MAX-HABITS-PER-BUNDLE u10)

;; Data variables
(define-data-var next-habit-id uint u1)
(define-data-var next-bundle-id uint u1)

;; Data maps

;; Stores individual habit information
(define-map habits
  { habit-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    trigger-type: uint,
    trigger-value: (string-ascii 100),
    reward-type: uint,
    reward-value: (string-ascii 100),
    created-at: uint,
    active: bool
  }
)

;; Stores habit bundle information
(define-map bundles
  { bundle-id: uint }
  {
    owner: principal,
    name: (string-ascii 50),
    trigger-type: uint,
    reward-type: uint,
    habit-count: uint,
    created-at: uint,
    active: bool
  }
)

;; Maps habits to bundles
(define-map habit-bundle-mapping
  { habit-id: uint }
  { bundle-id: uint }
)

;; Maps bundles to habits (for iteration)
(define-map bundle-habits
  { bundle-id: uint, index: uint }
  { habit-id: uint }
)

;; User habit count tracking
(define-map user-habit-count
  { owner: principal }
  { count: uint }
)

;; User bundle count tracking
(define-map user-bundle-count
  { owner: principal }
  { count: uint }
)

;; Public functions

;; Create a new habit
(define-public (create-habit (name (string-ascii 50)) (trigger-type uint) (trigger-value (string-ascii 100)) (reward-type uint) (reward-value (string-ascii 100)))
  (let
    (
      (habit-id (var-get next-habit-id))
      (caller tx-sender)
    )
    ;; Validate inputs
    (asserts! (> (len name) u0) ERR-EMPTY-NAME)
    (asserts! (or (is-eq trigger-type TRIGGER-TIME) (is-eq trigger-type TRIGGER-LOCATION) (is-eq trigger-type TRIGGER-EMOTION) (is-eq trigger-type TRIGGER-EVENT)) ERR-INVALID-TRIGGER)
    (asserts! (or (is-eq reward-type REWARD-INTRINSIC) (is-eq reward-type REWARD-EXTRINSIC) (is-eq reward-type REWARD-SOCIAL)) ERR-INVALID-REWARD)
    
    ;; Create habit
    (map-set habits
      { habit-id: habit-id }
      {
        owner: caller,
        name: name,
        trigger-type: trigger-type,
        trigger-value: trigger-value,
        reward-type: reward-type,
        reward-value: reward-value,
        created-at: stacks-block-height,
        active: true
      }
    )
    
    ;; Update user habit count
    (map-set user-habit-count
      { owner: caller }
      { count: (+ (get-user-habit-count caller) u1) }
    )
    
    ;; Increment habit ID
    (var-set next-habit-id (+ habit-id u1))
    
    (ok habit-id)
  )
)

;; Create a new bundle
(define-public (create-bundle (name (string-ascii 50)) (trigger-type uint) (reward-type uint))
  (let
    (
      (bundle-id (var-get next-bundle-id))
      (caller tx-sender)
    )
    ;; Validate inputs
    (asserts! (> (len name) u0) ERR-EMPTY-NAME)
    (asserts! (or (is-eq trigger-type TRIGGER-TIME) (is-eq trigger-type TRIGGER-LOCATION) (is-eq trigger-type TRIGGER-EMOTION) (is-eq trigger-type TRIGGER-EVENT)) ERR-INVALID-TRIGGER)
    (asserts! (or (is-eq reward-type REWARD-INTRINSIC) (is-eq reward-type REWARD-EXTRINSIC) (is-eq reward-type REWARD-SOCIAL)) ERR-INVALID-REWARD)
    
    ;; Create bundle
    (map-set bundles
      { bundle-id: bundle-id }
      {
        owner: caller,
        name: name,
        trigger-type: trigger-type,
        reward-type: reward-type,
        habit-count: u0,
        created-at: stacks-block-height,
        active: true
      }
    )
    
    ;; Update user bundle count
    (map-set user-bundle-count
      { owner: caller }
      { count: (+ (get-user-bundle-count caller) u1) }
    )
    
    ;; Increment bundle ID
    (var-set next-bundle-id (+ bundle-id u1))
    
    (ok bundle-id)
  )
)

;; Add a habit to a bundle
(define-public (add-habit-to-bundle (habit-id uint) (bundle-id uint))
  (let
    (
      (habit (unwrap! (map-get? habits { habit-id: habit-id }) ERR-HABIT-NOT-FOUND))
      (bundle (unwrap! (map-get? bundles { bundle-id: bundle-id }) ERR-BUNDLE-NOT-FOUND))
      (caller tx-sender)
    )
    ;; Verify ownership
    (asserts! (is-eq (get owner habit) caller) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get owner bundle) caller) ERR-NOT-AUTHORIZED)
    
    ;; Check bundle capacity
    (asserts! (< (get habit-count bundle) MAX-HABITS-PER-BUNDLE) ERR-BUNDLE-FULL)
    
    ;; Check trigger and reward compatibility
    (asserts! (is-eq (get trigger-type habit) (get trigger-type bundle)) ERR-INVALID-TRIGGER)
    (asserts! (is-eq (get reward-type habit) (get reward-type bundle)) ERR-INVALID-REWARD)
    
    ;; Map habit to bundle
    (map-set habit-bundle-mapping
      { habit-id: habit-id }
      { bundle-id: bundle-id }
    )
    
    ;; Add habit to bundle habits list
    (map-set bundle-habits
      { bundle-id: bundle-id, index: (get habit-count bundle) }
      { habit-id: habit-id }
    )
    
    ;; Update bundle habit count
    (map-set bundles
      { bundle-id: bundle-id }
      (merge bundle { habit-count: (+ (get habit-count bundle) u1) })
    )
    
    (ok true)
  )
)

;; Deactivate a habit
(define-public (deactivate-habit (habit-id uint))
  (let
    (
      (habit (unwrap! (map-get? habits { habit-id: habit-id }) ERR-HABIT-NOT-FOUND))
    )
    (asserts! (is-eq (get owner habit) tx-sender) ERR-NOT-AUTHORIZED)
    (map-set habits
      { habit-id: habit-id }
      (merge habit { active: false })
    )
    (ok true)
  )
)

;; Deactivate a bundle
(define-public (deactivate-bundle (bundle-id uint))
  (let
    (
      (bundle (unwrap! (map-get? bundles { bundle-id: bundle-id }) ERR-BUNDLE-NOT-FOUND))
    )
    (asserts! (is-eq (get owner bundle) tx-sender) ERR-NOT-AUTHORIZED)
    (map-set bundles
      { bundle-id: bundle-id }
      (merge bundle { active: false })
    )
    (ok true)
  )
)

;; Read-only functions

;; Get habit details
(define-read-only (get-habit (habit-id uint))
  (map-get? habits { habit-id: habit-id })
)

;; Get bundle details
(define-read-only (get-bundle (bundle-id uint))
  (map-get? bundles { bundle-id: bundle-id })
)

;; Get bundle for a habit
(define-read-only (get-habit-bundle (habit-id uint))
  (map-get? habit-bundle-mapping { habit-id: habit-id })
)

;; Get habit in bundle at index
(define-read-only (get-bundle-habit-at-index (bundle-id uint) (index uint))
  (map-get? bundle-habits { bundle-id: bundle-id, index: index })
)

;; Get user habit count
(define-read-only (get-user-habit-count (owner principal))
  (default-to u0 (get count (map-get? user-habit-count { owner: owner })))
)

;; Get user bundle count
(define-read-only (get-user-bundle-count (owner principal))
  (default-to u0 (get count (map-get? user-bundle-count { owner: owner })))
)

;; Check if habit is compatible with bundle
(define-read-only (is-habit-compatible (habit-id uint) (bundle-id uint))
  (match (map-get? habits { habit-id: habit-id })
    habit (match (map-get? bundles { bundle-id: bundle-id })
      bundle (and
        (is-eq (get trigger-type habit) (get trigger-type bundle))
        (is-eq (get reward-type habit) (get reward-type bundle))
      )
      false
    )
    false
  )
)

