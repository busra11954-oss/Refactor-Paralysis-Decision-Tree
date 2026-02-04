;; title: yak-shaving-depth-tracker
;; version: 1.0.0
;; summary: Tracks the depth of yak shaving - how many layers deep a developer goes when trying to fix something simple
;; description: Records task divergence patterns and calculates metrics on how far developers stray from original goals

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-task-not-found (err u101))
(define-constant err-invalid-depth (err u102))
(define-constant err-invalid-parent (err u103))
(define-constant err-task-already-exists (err u104))
(define-constant max-description-length u500)
(define-constant max-depth u50)

;; data vars
;;
(define-data-var task-counter uint u0)
(define-data-var total-tasks uint u0)
(define-data-var total-depth uint u0)

;; data maps
;;
;; Main task storage
(define-map tasks
  uint
  {
    description: (string-ascii 500),
    depth: uint,
    parent-task: (optional uint),
    developer: principal,
    timestamp: uint,
    is-completed: bool,
    completion-time: (optional uint)
  }
)

;; Track tasks by developer
(define-map developer-tasks
  principal
  (list 100 uint)
)

;; Track developer statistics
(define-map developer-stats
  principal
  {
    total-tasks: uint,
    total-depth: uint,
    average-depth: uint,
    deepest-task: uint,
    completed-tasks: uint
  }
)

;; Track depth distribution
(define-map depth-distribution
  uint
  uint
)

;; public functions
;;

;; Record a new task with its depth and optional parent
(define-public (record-task (description (string-ascii 500)) (depth uint) (parent-task (optional uint)))
  (let
    (
      (task-id (+ (var-get task-counter) u1))
      (developer tx-sender)
      (current-time stacks-block-height)
    )
    ;; Validate depth
    (asserts! (<= depth max-depth) err-invalid-depth)
    
    ;; Validate parent task if provided
    (match parent-task
      parent-id
        (asserts! (is-some (map-get? tasks parent-id)) err-invalid-parent)
      true
    )
    
    ;; Store the task
    (map-set tasks task-id
      {
        description: description,
        depth: depth,
        parent-task: parent-task,
        developer: developer,
        timestamp: current-time,
        is-completed: false,
        completion-time: none
      }
    )
    
    ;; Update task counter
    (var-set task-counter task-id)
    (var-set total-tasks (+ (var-get total-tasks) u1))
    (var-set total-depth (+ (var-get total-depth) depth))
    
    ;; Update developer tasks list
    (update-developer-tasks developer task-id)
    
    ;; Update developer stats
    (update-developer-stats developer depth)
    
    ;; Update depth distribution
    (update-depth-distribution depth)
    
    (ok task-id)
  )
)

;; Mark a task as completed
(define-public (complete-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks task-id) err-task-not-found))
      (developer tx-sender)
    )
    ;; Verify the caller is the task owner
    (asserts! (is-eq developer (get developer task)) err-unauthorized)
    
    ;; Update task completion status
    (map-set tasks task-id
      (merge task {
        is-completed: true,
        completion-time: (some stacks-block-height)
      })
    )
    
    ;; Update developer stats
    (update-completed-tasks developer)
    
    (ok true)
  )
)

;; Update task description
(define-public (update-task-description (task-id uint) (new-description (string-ascii 500)))
  (let
    (
      (task (unwrap! (map-get? tasks task-id) err-task-not-found))
    )
    ;; Verify the caller is the task owner
    (asserts! (is-eq tx-sender (get developer task)) err-unauthorized)
    
    (map-set tasks task-id
      (merge task { description: new-description })
    )
    
    (ok true)
  )
)

;; read only functions
;;

;; Get task details by ID
(define-read-only (get-task (task-id uint))
  (map-get? tasks task-id)
)

;; Get all task IDs for a developer
(define-read-only (get-developer-tasks (developer principal))
  (default-to (list) (map-get? developer-tasks developer))
)

;; Get developer statistics
(define-read-only (get-developer-stats (developer principal))
  (map-get? developer-stats developer)
)

;; Get current task counter
(define-read-only (get-task-counter)
  (ok (var-get task-counter))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-tasks: (var-get total-tasks),
    total-depth: (var-get total-depth),
    average-depth: (if (> (var-get total-tasks) u0)
                     (/ (var-get total-depth) (var-get total-tasks))
                     u0)
  })
)

;; Get depth distribution count
(define-read-only (get-depth-count (depth uint))
  (default-to u0 (map-get? depth-distribution depth))
)

;; Check if task is completed
(define-read-only (is-task-completed (task-id uint))
  (match (map-get? tasks task-id)
    task (ok (get is-completed task))
    err-task-not-found
  )
)

;; Get task chain (trace back to root task)
(define-read-only (get-task-chain (task-id uint))
  (match (map-get? tasks task-id)
    task
      (ok {
        task-id: task-id,
        depth: (get depth task),
        parent-task: (get parent-task task)
      })
    err-task-not-found
  )
)

;; private functions
;;

;; Update developer tasks list
(define-private (update-developer-tasks (developer principal) (task-id uint))
  (let
    (
      (current-tasks (default-to (list) (map-get? developer-tasks developer)))
    )
    (map-set developer-tasks developer
      (unwrap-panic (as-max-len? (append current-tasks task-id) u100))
    )
  )
)

;; Update developer statistics
(define-private (update-developer-stats (developer principal) (depth uint))
  (let
    (
      (current-stats (default-to
        { total-tasks: u0, total-depth: u0, average-depth: u0, deepest-task: u0, completed-tasks: u0 }
        (map-get? developer-stats developer)
      ))
      (new-total-tasks (+ (get total-tasks current-stats) u1))
      (new-total-depth (+ (get total-depth current-stats) depth))
      (new-deepest (if (> depth (get deepest-task current-stats)) depth (get deepest-task current-stats)))
    )
    (map-set developer-stats developer
      {
        total-tasks: new-total-tasks,
        total-depth: new-total-depth,
        average-depth: (/ new-total-depth new-total-tasks),
        deepest-task: new-deepest,
        completed-tasks: (get completed-tasks current-stats)
      }
    )
  )
)

;; Update completed tasks count
(define-private (update-completed-tasks (developer principal))
  (let
    (
      (current-stats (unwrap-panic (map-get? developer-stats developer)))
    )
    (map-set developer-stats developer
      (merge current-stats {
        completed-tasks: (+ (get completed-tasks current-stats) u1)
      })
    )
  )
)

;; Update depth distribution
(define-private (update-depth-distribution (depth uint))
  (let
    (
      (current-count (default-to u0 (map-get? depth-distribution depth)))
    )
    (map-set depth-distribution depth (+ current-count u1))
  )
)

