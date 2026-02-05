;; title: perfect-code-syndrome-timer
;; version: 1.0.0
;; summary: Logs time spent on perfectionism while features remain unshipped
;; description: Tracks debates, bikeshedding, and refactoring time to measure efficiency ratios between polish and delivery

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u200))
(define-constant err-session-not-found (err u201))
(define-constant err-session-already-active (err u202))
(define-constant err-session-not-active (err u203))
(define-constant err-invalid-time (err u204))
(define-constant err-feature-not-found (err u205))
(define-constant max-activity-length u500)
(define-constant max-feature-length u500)
(define-constant seconds-per-hour u3600)
(define-constant productivity-threshold u7200) ;; 2 hours

;; data vars
;;
(define-data-var session-counter uint u0)
(define-data-var feature-counter uint u0)
(define-data-var total-perfectionism-time uint u0)
(define-data-var total-sessions uint u0)

;; data maps
;;
;; Main session storage
(define-map sessions
  uint
  {
    activity: (string-ascii 500),
    feature: (string-ascii 500),
    time-spent: uint,
    developer: principal,
    started-at: uint,
    ended-at: (optional uint),
    is-active: bool,
    session-type: (string-ascii 50)
  }
)

;; Track active sessions by developer
(define-map active-sessions
  principal
  (optional uint)
)

;; Track all sessions by developer
(define-map developer-sessions
  principal
  (list 100 uint)
)

;; Track developer statistics
(define-map developer-stats
  principal
  {
    total-time-spent: uint,
    total-sessions: uint,
    average-session-time: uint,
    longest-session: uint,
    total-features-delayed: uint,
    productivity-score: uint
  }
)

;; Track unshipped features
(define-map unshipped-features
  uint
  {
    feature-name: (string-ascii 500),
    total-perfectionism-time: uint,
    session-count: uint,
    developer: principal,
    created-at: uint,
    is-shipped: bool,
    shipped-at: (optional uint)
  }
)

;; Map features to sessions
(define-map feature-sessions
  (string-ascii 500)
  (list 50 uint)
)

;; Track session type distribution
(define-map session-type-stats
  (string-ascii 50)
  {
    count: uint,
    total-time: uint
  }
)

;; public functions
;;

;; Start a new perfectionism session
(define-public (start-session (activity (string-ascii 500)) (feature (string-ascii 500)) (session-type (string-ascii 50)))
  (let
    (
      (session-id (+ (var-get session-counter) u1))
      (developer tx-sender)
      (current-time stacks-block-height)
    )
    ;; Check if developer already has an active session
    (asserts! (is-none (map-get? active-sessions developer)) err-session-already-active)
    
    ;; Create the session
    (map-set sessions session-id
      {
        activity: activity,
        feature: feature,
        time-spent: u0,
        developer: developer,
        started-at: current-time,
        ended-at: none,
        is-active: true,
        session-type: session-type
      }
    )
    
    ;; Mark session as active for developer
    (map-set active-sessions developer (some session-id))
    
    ;; Update session counter
    (var-set session-counter session-id)
    
    ;; Add to developer sessions
    (update-developer-session-list developer session-id)
    
    ;; Track feature if not exists
    (register-unshipped-feature feature developer current-time)
    
    (ok session-id)
  )
)

;; End a perfectionism session and record time
(define-public (end-session (session-id uint) (time-spent uint))
  (let
    (
      (session (unwrap! (map-get? sessions session-id) err-session-not-found))
      (developer tx-sender)
      (current-time stacks-block-height)
    )
    ;; Verify the caller is the session owner
    (asserts! (is-eq developer (get developer session)) err-unauthorized)
    
    ;; Verify session is active
    (asserts! (get is-active session) err-session-not-active)
    
    ;; Validate time spent
    (asserts! (> time-spent u0) err-invalid-time)
    
    ;; Update session
    (map-set sessions session-id
      (merge session {
        time-spent: time-spent,
        ended-at: (some current-time),
        is-active: false
      })
    )
    
    ;; Clear active session for developer
    (map-set active-sessions developer none)
    
    ;; Update global stats
    (var-set total-perfectionism-time (+ (var-get total-perfectionism-time) time-spent))
    (var-set total-sessions (+ (var-get total-sessions) u1))
    
    ;; Update developer stats
    (update-developer-statistics developer time-spent)
    
    ;; Update feature time
    (update-feature-time (get feature session) time-spent)
    
    ;; Update session type stats
    (update-session-type-statistics (get session-type session) time-spent)
    
    (ok true)
  )
)

;; Cancel an active session
(define-public (cancel-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? sessions session-id) err-session-not-found))
      (developer tx-sender)
    )
    ;; Verify the caller is the session owner
    (asserts! (is-eq developer (get developer session)) err-unauthorized)
    
    ;; Verify session is active
    (asserts! (get is-active session) err-session-not-active)
    
    ;; Update session
    (map-set sessions session-id
      (merge session {
        is-active: false,
        ended-at: (some stacks-block-height)
      })
    )
    
    ;; Clear active session for developer
    (map-set active-sessions developer none)
    
    (ok true)
  )
)

;; Mark a feature as shipped
(define-public (ship-feature (feature-id uint))
  (let
    (
      (feature (unwrap! (map-get? unshipped-features feature-id) err-feature-not-found))
      (developer tx-sender)
    )
    ;; Verify the caller is the feature owner
    (asserts! (is-eq developer (get developer feature)) err-unauthorized)
    
    ;; Update feature status
    (map-set unshipped-features feature-id
      (merge feature {
        is-shipped: true,
        shipped-at: (some stacks-block-height)
      })
    )
    
    (ok true)
  )
)

;; read only functions
;;

;; Get session details by ID
(define-read-only (get-session (session-id uint))
  (map-get? sessions session-id)
)

;; Get developer's active session
(define-read-only (get-active-session (developer principal))
  (map-get? active-sessions developer)
)

;; Get all sessions for a developer
(define-read-only (get-developer-sessions (developer principal))
  (default-to (list) (map-get? developer-sessions developer))
)

;; Get developer statistics
(define-read-only (get-developer-stats (developer principal))
  (map-get? developer-stats developer)
)

;; Get unshipped feature details
(define-read-only (get-unshipped-feature (feature-id uint))
  (map-get? unshipped-features feature-id)
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-time: (var-get total-perfectionism-time),
    total-sessions: (var-get total-sessions),
    average-session-time: (if (> (var-get total-sessions) u0)
                            (/ (var-get total-perfectionism-time) (var-get total-sessions))
                            u0)
  })
)

;; Get session type statistics
(define-read-only (get-session-type-stats (session-type (string-ascii 50)))
  (map-get? session-type-stats session-type)
)

;; Calculate productivity score for developer
(define-read-only (calculate-productivity-score (developer principal))
  (match (map-get? developer-stats developer)
    stats
      (let
        (
          (avg-time (get average-session-time stats))
          (dev-total-sessions (get total-sessions stats))
        )
        (ok (if (<= avg-time productivity-threshold)
          u100 ;; High productivity
          (if (<= avg-time (* productivity-threshold u2))
            u50 ;; Medium productivity
            u25 ;; Low productivity
          )
        ))
      )
    (ok u0)
  )
)

;; Get session counter
(define-read-only (get-session-counter)
  (ok (var-get session-counter))
)

;; Get feature counter
(define-read-only (get-feature-counter)
  (ok (var-get feature-counter))
)

;; Check if developer has active session
(define-read-only (has-active-session (developer principal))
  (is-some (map-get? active-sessions developer))
)

;; private functions
;;

;; Update developer session list
(define-private (update-developer-session-list (developer principal) (session-id uint))
  (let
    (
      (current-sessions (default-to (list) (map-get? developer-sessions developer)))
    )
    (map-set developer-sessions developer
      (unwrap-panic (as-max-len? (append current-sessions session-id) u100))
    )
  )
)

;; Register unshipped feature
(define-private (register-unshipped-feature (feature-name (string-ascii 500)) (developer principal) (current-time uint))
  (let
    (
      (feature-id (+ (var-get feature-counter) u1))
    )
    ;; Only create if feature doesn't exist for this developer
    (map-set unshipped-features feature-id
      {
        feature-name: feature-name,
        total-perfectionism-time: u0,
        session-count: u0,
        developer: developer,
        created-at: current-time,
        is-shipped: false,
        shipped-at: none
      }
    )
    (var-set feature-counter feature-id)
  )
)

;; Update developer statistics
(define-private (update-developer-statistics (developer principal) (time-spent uint))
  (let
    (
      (current-stats (default-to
        { total-time-spent: u0, total-sessions: u0, average-session-time: u0, longest-session: u0, total-features-delayed: u0, productivity-score: u0 }
        (map-get? developer-stats developer)
      ))
      (new-total-time (+ (get total-time-spent current-stats) time-spent))
      (new-total-sessions (+ (get total-sessions current-stats) u1))
      (new-longest (if (> time-spent (get longest-session current-stats)) time-spent (get longest-session current-stats)))
    )
    (map-set developer-stats developer
      {
        total-time-spent: new-total-time,
        total-sessions: new-total-sessions,
        average-session-time: (/ new-total-time new-total-sessions),
        longest-session: new-longest,
        total-features-delayed: (get total-features-delayed current-stats),
        productivity-score: (get productivity-score current-stats)
      }
    )
  )
)

;; Update feature time
(define-private (update-feature-time (feature-name (string-ascii 500)) (time-spent uint))
  (let
    (
      (feature-id (var-get feature-counter))
    )
    (match (map-get? unshipped-features feature-id)
      feature
        (map-set unshipped-features feature-id
          (merge feature {
            total-perfectionism-time: (+ (get total-perfectionism-time feature) time-spent),
            session-count: (+ (get session-count feature) u1)
          })
        )
      true
    )
  )
)

;; Update session type statistics
(define-private (update-session-type-statistics (session-type (string-ascii 50)) (time-spent uint))
  (let
    (
      (current-stats (default-to
        { count: u0, total-time: u0 }
        (map-get? session-type-stats session-type)
      ))
    )
    (map-set session-type-stats session-type
      {
        count: (+ (get count current-stats) u1),
        total-time: (+ (get total-time current-stats) time-spent)
      }
    )
  )
)

