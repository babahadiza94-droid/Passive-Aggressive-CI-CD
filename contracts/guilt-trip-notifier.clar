;; Guilt-Trip Notifier - Reminds you about abandoned code and forgotten branches
;; A passive-aggressive notification system for technical debt tracking

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))

;; Data Variables
(define-data-var branch-counter uint u0)
(define-data-var notification-counter uint u0)
(define-data-var total-guilt-accumulated uint u0)
(define-data-var reminder-interval uint u144) ;; Default: ~1 day in blocks

;; Unmerged branch tracking
(define-map abandoned-branches
  { branch-id: uint }
  {
    developer: principal,
    branch-name: (string-utf8 200),
    description: (string-utf8 500),
    created-at: uint,
    last-reminder: uint,
    reminder-count: uint,
    priority-level: uint,
    acknowledged: bool,
    guilt-score: uint
  }
)

;; Developer guilt statistics
(define-map developer-guilt
  { developer: principal }
  {
    total-abandoned-branches: uint,
    total-guilt-score: uint,
    longest-abandoned-duration: uint,
    acknowledgment-rate: uint,
    last-cleanup: uint,
    notification-preference: (string-ascii 20)
  }
)

;; Notification history
(define-map notification-log
  { notification-id: uint }
  {
    branch-id: uint,
    developer: principal,
    message: (string-utf8 500),
    guilt-level: uint,
    sent-at: uint,
    acknowledged: bool
  }
)

;; Branch tags for categorization
(define-map branch-tags
  { branch-id: uint, tag: (string-utf8 50) }
  { applied: bool }
)

;; Guilt milestones tracking
(define-map guilt-milestones
  { developer: principal, milestone: (string-utf8 100) }
  {
    reached: bool,
    reached-at: uint,
    guilt-threshold: uint
  }
)

;; Public Functions

;; Record an abandoned branch
(define-public (record-branch
  (branch-name (string-utf8 200))
  (description (string-utf8 500))
  (priority-level uint))
  (let
    (
      (branch-id (+ (var-get branch-counter) u1))
      (current-time burn-block-height)
      (initial-guilt (calculate-initial-guilt priority-level))
    )
    ;; Validate priority level (1-10)
    (asserts! (and (>= priority-level u1) (<= priority-level u10)) err-invalid-input)
    
    ;; Store the branch
    (map-set abandoned-branches
      { branch-id: branch-id }
      {
        developer: tx-sender,
        branch-name: branch-name,
        description: description,
        created-at: current-time,
        last-reminder: current-time,
        reminder-count: u0,
        priority-level: priority-level,
        acknowledged: false,
        guilt-score: initial-guilt
      }
    )
    
    ;; Update counters
    (var-set branch-counter branch-id)
    
    ;; Update developer guilt
    (update-developer-guilt tx-sender initial-guilt current-time)
    
    ;; Send initial notification
    (try! (send-guilt-notification branch-id))
    
    (ok branch-id)
  )
)

;; Acknowledge a branch reminder
(define-public (acknowledge-branch (branch-id uint))
  (let
    (
      (branch (unwrap! (map-get? abandoned-branches { branch-id: branch-id }) err-not-found))
      (current-time burn-block-height)
    )
    ;; Only the developer can acknowledge their own branch
    (asserts! (is-eq tx-sender (get developer branch)) err-unauthorized)
    (asserts! (not (get acknowledged branch)) err-already-exists)
    
    ;; Mark as acknowledged
    (map-set abandoned-branches
      { branch-id: branch-id }
      (merge branch { acknowledged: true })
    )
    
    ;; Update acknowledgment rate
    (update-acknowledgment-rate tx-sender)
    
    (ok true)
  )
)

;; Mark branch as merged (removes from tracking)
(define-public (mark-merged (branch-id uint))
  (let
    (
      (branch (unwrap! (map-get? abandoned-branches { branch-id: branch-id }) err-not-found))
    )
    ;; Only the developer can mark their branch as merged
    (asserts! (is-eq tx-sender (get developer branch)) err-unauthorized)
    
    ;; Delete the branch record
    (map-delete abandoned-branches { branch-id: branch-id })
    
    ;; Reduce guilt score
    (reduce-guilt-for-cleanup tx-sender (get guilt-score branch))
    
    (ok true)
  )
)

;; Send a guilt-trip notification
(define-public (send-guilt-notification (branch-id uint))
  (let
    (
      (branch (unwrap! (map-get? abandoned-branches { branch-id: branch-id }) err-not-found))
      (notification-id (+ (var-get notification-counter) u1))
      (current-time burn-block-height)
      (age (- current-time (get created-at branch)))
      (guilt-message (generate-guilt-message age (get priority-level branch)))
      (guilt-level (calculate-guilt-level age (get priority-level branch)))
    )
    ;; Store notification
    (map-set notification-log
      { notification-id: notification-id }
      {
        branch-id: branch-id,
        developer: (get developer branch),
        message: guilt-message,
        guilt-level: guilt-level,
        sent-at: current-time,
        acknowledged: false
      }
    )
    
    ;; Update counters
    (var-set notification-counter notification-id)
    
    ;; Update branch reminder count
    (map-set abandoned-branches
      { branch-id: branch-id }
      (merge branch 
        { 
          last-reminder: current-time,
          reminder-count: (+ (get reminder-count branch) u1),
          guilt-score: guilt-level
        }
      )
    )
    
    ;; Update total guilt
    (var-set total-guilt-accumulated (+ (var-get total-guilt-accumulated) guilt-level))
    
    (ok notification-id)
  )
)

;; Tag a branch with a category
(define-public (tag-branch (branch-id uint) (tag (string-utf8 50)))
  (let
    (
      (branch (unwrap! (map-get? abandoned-branches { branch-id: branch-id }) err-not-found))
    )
    ;; Only the developer can tag their branch
    (asserts! (is-eq tx-sender (get developer branch)) err-unauthorized)
    
    (map-set branch-tags
      { branch-id: branch-id, tag: tag }
      { applied: true }
    )
    
    (ok true)
  )
)

;; Update notification preferences
(define-public (set-notification-preference (preference (string-ascii 20)))
  (let
    (
      (current-guilt (default-to
        { total-abandoned-branches: u0, total-guilt-score: u0, longest-abandoned-duration: u0, acknowledgment-rate: u100, last-cleanup: u0, notification-preference: "aggressive" }
        (map-get? developer-guilt { developer: tx-sender })
      ))
    )
    (map-set developer-guilt
      { developer: tx-sender }
      (merge current-guilt { notification-preference: preference })
    )
    
    (ok true)
  )
)

;; Private Functions

;; Calculate initial guilt based on priority
(define-private (calculate-initial-guilt (priority uint))
  (* priority u5)
)

;; Calculate guilt level based on age and priority
(define-private (calculate-guilt-level (age uint) (priority uint))
  (let
    (
      (age-factor (if (> age u1000) u3 (if (> age u500) u2 u1)))
      (base-guilt (* priority u10))
    )
    (* base-guilt age-factor)
  )
)

;; Generate guilt message based on age
(define-private (generate-guilt-message (age uint) (priority uint))
  (if (> age u1000)
    u"Remember that branch from months ago? Still waiting..."
    (if (> age u500)
      u"Your branch is getting lonely. Maybe give it some attention?"
      u"Don't forget about this branch!"
    )
  )
)

;; Update developer guilt statistics
(define-private (update-developer-guilt (developer principal) (guilt-points uint) (timestamp uint))
  (let
    (
      (current-guilt (default-to
        { total-abandoned-branches: u0, total-guilt-score: u0, longest-abandoned-duration: u0, acknowledgment-rate: u100, last-cleanup: u0, notification-preference: "aggressive" }
        (map-get? developer-guilt { developer: developer })
      ))
    )
    (map-set developer-guilt
      { developer: developer }
      {
        total-abandoned-branches: (+ (get total-abandoned-branches current-guilt) u1),
        total-guilt-score: (+ (get total-guilt-score current-guilt) guilt-points),
        longest-abandoned-duration: (get longest-abandoned-duration current-guilt),
        acknowledgment-rate: (get acknowledgment-rate current-guilt),
        last-cleanup: timestamp,
        notification-preference: (get notification-preference current-guilt)
      }
    )
    
    ;; Check for milestones
    (check-guilt-milestones developer (+ (get total-guilt-score current-guilt) guilt-points))
  )
)

;; Update acknowledgment rate
(define-private (update-acknowledgment-rate (developer principal))
  (let
    (
      (current-guilt (unwrap-panic (map-get? developer-guilt { developer: developer })))
      (new-rate (+ (get acknowledgment-rate current-guilt) u5))
    )
    (map-set developer-guilt
      { developer: developer }
      (merge current-guilt { acknowledgment-rate: (if (> new-rate u100) u100 new-rate) })
    )
  )
)

;; Reduce guilt when cleaning up
(define-private (reduce-guilt-for-cleanup (developer principal) (guilt-reduction uint))
  (let
    (
      (current-guilt (unwrap-panic (map-get? developer-guilt { developer: developer })))
      (new-guilt (if (> (get total-guilt-score current-guilt) guilt-reduction)
                    (- (get total-guilt-score current-guilt) guilt-reduction)
                    u0))
    )
    (map-set developer-guilt
      { developer: developer }
      (merge current-guilt { total-guilt-score: new-guilt })
    )
  )
)

;; Check and record guilt milestones
(define-private (check-guilt-milestones (developer principal) (total-guilt uint))
  (let
    (
      (current-height burn-block-height)
    )
    (begin
      (if (>= total-guilt u100)
        (map-set guilt-milestones
          { developer: developer, milestone: u"Guilt Novice" }
          { reached: true, reached-at: current-height, guilt-threshold: u100 }
        )
        true
      )
      (if (>= total-guilt u500)
        (map-set guilt-milestones
          { developer: developer, milestone: u"Guilt Enthusiast" }
          { reached: true, reached-at: current-height, guilt-threshold: u500 }
        )
        true
      )
      (if (>= total-guilt u1000)
        (map-set guilt-milestones
          { developer: developer, milestone: u"Guilt Master" }
          { reached: true, reached-at: current-height, guilt-threshold: u1000 }
        )
        true
      )
    )
  )
)

;; Read-only Functions

;; Get branch details
(define-read-only (get-branch (branch-id uint))
  (ok (map-get? abandoned-branches { branch-id: branch-id }))
)

;; Get developer guilt stats
(define-read-only (get-developer-guilt-stats (developer principal))
  (ok (map-get? developer-guilt { developer: developer }))
)

;; Get notification details
(define-read-only (get-notification (notification-id uint))
  (ok (map-get? notification-log { notification-id: notification-id }))
)

;; Get total abandoned branches
(define-read-only (get-total-branches)
  (ok (var-get branch-counter))
)

;; Get total guilt accumulated
(define-read-only (get-total-guilt)
  (ok (var-get total-guilt-accumulated))
)

;; Check if branch has a specific tag
(define-read-only (has-tag (branch-id uint) (tag (string-utf8 50)))
  (ok (map-get? branch-tags { branch-id: branch-id, tag: tag }))
)

;; Get guilt milestone status
(define-read-only (get-milestone (developer principal) (milestone (string-utf8 100)))
  (ok (map-get? guilt-milestones { developer: developer, milestone: milestone }))
)

;; Calculate developer's guilt rank
(define-read-only (get-guilt-rank (developer principal))
  (let
    (
      (stats (map-get? developer-guilt { developer: developer }))
    )
    (match stats
      guilt-data
        (let ((guilt (get total-guilt-score guilt-data)))
          (ok (if (< guilt u50) u"Innocent"
              (if (< guilt u200) u"Mildly Guilty"
              (if (< guilt u500) u"Guilty"
              (if (< guilt u1000) u"Very Guilty"
              u"Drowning in Guilt")))))
        )
      (ok u"Guilt-Free")
    )
  )
)

;; Get current reminder interval
(define-read-only (get-reminder-interval)
  (ok (var-get reminder-interval))
)

