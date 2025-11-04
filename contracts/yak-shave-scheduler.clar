;; yak-shave-scheduler
;; Queues grooming operations before any compile
;; A sophisticated task queuing and scheduling system for managing preparatory operations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-priority (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-task-completed (err u105))
(define-constant err-invalid-deadline (err u106))
(define-constant err-invalid-status (err u107))

;; Priority levels
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-critical u4)

;; Task status
(define-constant status-pending u1)
(define-constant status-in-progress u2)
(define-constant status-completed u3)
(define-constant status-blocked u4)

;; Data Variables
(define-data-var task-counter uint u0)
(define-data-var total-tasks-completed uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map tasks
  { task-id: uint }
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    priority: uint,
    status: uint,
    created-at: uint,
    deadline: uint,
    completed-at: uint,
    assignee: (optional principal),
    dependencies: (list 5 uint)
  }
)

(define-map task-queue
  { priority: uint, position: uint }
  { task-id: uint }
)

(define-map user-tasks
  { user: principal }
  {
    created-count: uint,
    completed-count: uint,
    active-tasks: (list 20 uint)
  }
)

(define-map queue-positions
  { priority: uint }
  { next-position: uint }
)

;; Private Functions

(define-private (is-valid-priority (priority uint))
  (and (>= priority priority-low) (<= priority priority-critical))
)

(define-private (is-valid-status (status uint))
  (and (>= status status-pending) (<= status status-blocked))
)

(define-private (get-next-queue-position (priority uint))
  (default-to u0 (get next-position (map-get? queue-positions { priority: priority })))
)

(define-private (increment-queue-position (priority uint))
  (let ((current-pos (get-next-queue-position priority)))
    (map-set queue-positions
      { priority: priority }
      { next-position: (+ current-pos u1) }
    )
    current-pos
  )
)

(define-private (update-user-task-count (user principal) (increment bool))
  (let (
    (user-data (default-to 
      { created-count: u0, completed-count: u0, active-tasks: (list) }
      (map-get? user-tasks { user: user })
    ))
  )
    (if increment
      (map-set user-tasks
        { user: user }
        (merge user-data { created-count: (+ (get created-count user-data) u1) })
      )
      (map-set user-tasks
        { user: user }
        (merge user-data { completed-count: (+ (get completed-count user-data) u1) })
      )
    )
  )
)

(define-private (add-to-active-tasks (user principal) (task-id uint))
  (let (
    (user-data (default-to 
      { created-count: u0, completed-count: u0, active-tasks: (list) }
      (map-get? user-tasks { user: user })
    ))
    (current-tasks (get active-tasks user-data))
  )
    (map-set user-tasks
      { user: user }
      (merge user-data { active-tasks: (unwrap-panic (as-max-len? (append current-tasks task-id) u20)) })
    )
  )
)

;; Read-only Functions

(define-read-only (get-task (task-id uint))
  (map-get? tasks { task-id: task-id })
)

(define-read-only (get-task-counter)
  (var-get task-counter)
)

(define-read-only (get-total-completed)
  (var-get total-tasks-completed)
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

(define-read-only (get-user-stats (user principal))
  (map-get? user-tasks { user: user })
)

(define-read-only (get-queue-task (priority uint) (position uint))
  (map-get? task-queue { priority: priority, position: position })
)

(define-read-only (get-queue-length (priority uint))
  (get-next-queue-position priority)
)

(define-read-only (is-task-completed (task-id uint))
  (match (get-task task-id)
    task-data (is-eq (get status task-data) status-completed)
    false
  )
)

(define-read-only (can-start-task (task-id uint))
  (match (get-task task-id)
    task-data (and 
      (is-eq (get status task-data) status-pending)
      (not (var-get contract-paused))
    )
    false
  )
)

;; Public Functions

(define-public (create-task 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (priority uint)
  (deadline uint)
  (dependencies (list 5 uint))
)
  (let (
    (task-id (+ (var-get task-counter) u1))
    (queue-pos (increment-queue-position priority))
  )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (is-valid-priority priority) err-invalid-priority)
    (asserts! (> deadline stacks-block-height) err-invalid-deadline)
    
    (map-set tasks
      { task-id: task-id }
      {
        creator: tx-sender,
        title: title,
        description: description,
        priority: priority,
        status: status-pending,
        created-at: stacks-block-height,
        deadline: deadline,
        completed-at: u0,
        assignee: none,
        dependencies: dependencies
      }
    )
    
    (map-set task-queue
      { priority: priority, position: queue-pos }
      { task-id: task-id }
    )
    
    (update-user-task-count tx-sender true)
    (add-to-active-tasks tx-sender task-id)
    (var-set task-counter task-id)
    
    (ok task-id)
  )
)

(define-public (update-task-priority (task-id uint) (new-priority uint))
  (let (
    (task-data (unwrap! (get-task task-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get creator task-data)) err-unauthorized)
    (asserts! (is-valid-priority new-priority) err-invalid-priority)
    (asserts! (not (is-eq (get status task-data) status-completed)) err-task-completed)
    
    (map-set tasks
      { task-id: task-id }
      (merge task-data { priority: new-priority })
    )
    
    (ok true)
  )
)

(define-public (assign-task (task-id uint) (assignee principal))
  (let (
    (task-data (unwrap! (get-task task-id) err-not-found))
  )
    (asserts! (is-eq tx-sender (get creator task-data)) err-unauthorized)
    (asserts! (is-eq (get status task-data) status-pending) err-invalid-status)
    
    (map-set tasks
      { task-id: task-id }
      (merge task-data { assignee: (some assignee) })
    )
    
    (add-to-active-tasks assignee task-id)
    (ok true)
  )
)

(define-public (start-task (task-id uint))
  (let (
    (task-data (unwrap! (get-task task-id) err-not-found))
  )
    (asserts! (or 
      (is-eq tx-sender (get creator task-data))
      (is-eq (some tx-sender) (get assignee task-data))
    ) err-unauthorized)
    (asserts! (is-eq (get status task-data) status-pending) err-invalid-status)
    
    (map-set tasks
      { task-id: task-id }
      (merge task-data { status: status-in-progress })
    )
    
    (ok true)
  )
)

(define-public (complete-task (task-id uint))
  (let (
    (task-data (unwrap! (get-task task-id) err-not-found))
  )
    (asserts! (or 
      (is-eq tx-sender (get creator task-data))
      (is-eq (some tx-sender) (get assignee task-data))
    ) err-unauthorized)
    (asserts! (is-eq (get status task-data) status-in-progress) err-invalid-status)
    
    (map-set tasks
      { task-id: task-id }
      (merge task-data { 
        status: status-completed,
        completed-at: stacks-block-height
      })
    )
    
    (update-user-task-count tx-sender false)
    (var-set total-tasks-completed (+ (var-get total-tasks-completed) u1))
    
    (ok true)
  )
)

(define-public (block-task (task-id uint))
  (let (
    (task-data (unwrap! (get-task task-id) err-not-found))
  )
    (asserts! (or 
      (is-eq tx-sender (get creator task-data))
      (is-eq (some tx-sender) (get assignee task-data))
    ) err-unauthorized)
    (asserts! (is-eq (get status task-data) status-in-progress) err-invalid-status)
    
    (map-set tasks
      { task-id: task-id }
      (merge task-data { status: status-blocked })
    )
    
    (ok true)
  )
)

(define-public (unblock-task (task-id uint))
  (let (
    (task-data (unwrap! (get-task task-id) err-not-found))
  )
    (asserts! (or 
      (is-eq tx-sender (get creator task-data))
      (is-eq (some tx-sender) (get assignee task-data))
    ) err-unauthorized)
    (asserts! (is-eq (get status task-data) status-blocked) err-invalid-status)
    
    (map-set tasks
      { task-id: task-id }
      (merge task-data { status: status-in-progress })
    )
    
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; title: yak-shave-scheduler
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

