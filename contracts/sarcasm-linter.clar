;; Sarcasm Linter - A condescending code review system on the blockchain
;; Leaves passive-aggressive comments and tracks developer snark scores

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var review-counter uint u0)
(define-data-var badge-counter uint u0)
(define-data-var total-snark-issued uint u0)

;; Review structure - stores the condescending commentary
(define-map reviews
  { review-id: uint }
  {
    reviewer: principal,
    developer: principal,
    commit-hash: (string-ascii 40),
    file-path: (string-utf8 256),
    line-number: uint,
    sarcastic-comment: (string-utf8 500),
    snark-level: uint,
    timestamp: uint,
    resolved: bool
  }
)

;; Developer statistics - how much snark they've accumulated
(define-map developer-stats
  { developer: principal }
  {
    total-reviews-received: uint,
    total-snark-points: uint,
    badges-earned: uint,
    reputation-score: uint,
    last-review-time: uint
  }
)

;; Reviewer statistics - how much snark they've dished out
(define-map reviewer-stats
  { reviewer: principal }
  {
    total-reviews-given: uint,
    total-snark-given: uint,
    most-sarcastic-comment-id: uint,
    review-count-this-month: uint
  }
)

;; Badge definitions - earned through various code quality achievements
(define-map snark-badges
  { badge-id: uint }
  {
    badge-name: (string-utf8 100),
    description: (string-utf8 256),
    snark-threshold: uint,
    awarded-to: principal,
    awarded-at: uint
  }
)

;; Track which developers have which badges
(define-map developer-badge-count
  { developer: principal, badge-type: (string-utf8 100) }
  { count: uint }
)

;; Public Functions

;; Submit a sarcastic code review
(define-public (submit-review 
  (developer principal)
  (commit-hash (string-ascii 40))
  (file-path (string-utf8 256))
  (line-number uint)
  (sarcastic-comment (string-utf8 500))
  (snark-level uint))
  (let
    (
      (review-id (+ (var-get review-counter) u1))
      (current-time burn-block-height)
    )
    ;; Validate snark level is between 1 and 10
    (asserts! (and (>= snark-level u1) (<= snark-level u10)) err-invalid-input)
    
    ;; Store the review
    (map-set reviews
      { review-id: review-id }
      {
        reviewer: tx-sender,
        developer: developer,
        commit-hash: commit-hash,
        file-path: file-path,
        line-number: line-number,
        sarcastic-comment: sarcastic-comment,
        snark-level: snark-level,
        timestamp: current-time,
        resolved: false
      }
    )
    
    ;; Update counters
    (var-set review-counter review-id)
    (var-set total-snark-issued (+ (var-get total-snark-issued) snark-level))
    
    ;; Update developer stats
    (update-developer-stats developer snark-level current-time)
    
    ;; Update reviewer stats
    (update-reviewer-stats tx-sender snark-level review-id)
    
    ;; Check if developer earned a badge
    (try! (check-and-award-badges developer))
    
    (ok review-id)
  )
)

;; Resolve a review (developer acknowledges the snark)
(define-public (resolve-review (review-id uint))
  (let
    (
      (review (unwrap! (map-get? reviews { review-id: review-id }) err-not-found))
      (current-time burn-block-height)
    )
    ;; Only the developer who received the review can resolve it
    (asserts! (is-eq tx-sender (get developer review)) err-unauthorized)
    (asserts! (not (get resolved review)) err-already-exists)
    
    ;; Mark as resolved
    (map-set reviews
      { review-id: review-id }
      (merge review { resolved: true })
    )
    
    (ok true)
  )
)

;; Award a custom snark badge
(define-public (award-badge
  (developer principal)
  (badge-name (string-utf8 100))
  (description (string-utf8 256))
  (snark-threshold uint))
  (let
    (
      (badge-id (+ (var-get badge-counter) u1))
      (current-time burn-block-height)
    )
    ;; Only contract owner can award badges
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Create badge
    (map-set snark-badges
      { badge-id: badge-id }
      {
        badge-name: badge-name,
        description: description,
        snark-threshold: snark-threshold,
        awarded-to: developer,
        awarded-at: current-time
      }
    )
    
    (var-set badge-counter badge-id)
    
    ;; Update developer badge count
    (increment-badge-count developer badge-name)
    
    (ok badge-id)
  )
)

;; Private Functions

;; Update developer statistics
(define-private (update-developer-stats (developer principal) (snark-points uint) (timestamp uint))
  (let
    (
      (current-stats (default-to
        { total-reviews-received: u0, total-snark-points: u0, badges-earned: u0, reputation-score: u0, last-review-time: u0 }
        (map-get? developer-stats { developer: developer })
      ))
    )
    (map-set developer-stats
      { developer: developer }
      {
        total-reviews-received: (+ (get total-reviews-received current-stats) u1),
        total-snark-points: (+ (get total-snark-points current-stats) snark-points),
        badges-earned: (get badges-earned current-stats),
        reputation-score: (calculate-reputation (+ (get total-snark-points current-stats) snark-points)),
        last-review-time: timestamp
      }
    )
  )
)

;; Update reviewer statistics
(define-private (update-reviewer-stats (reviewer principal) (snark-points uint) (review-id uint))
  (let
    (
      (current-stats (default-to
        { total-reviews-given: u0, total-snark-given: u0, most-sarcastic-comment-id: u0, review-count-this-month: u0 }
        (map-get? reviewer-stats { reviewer: reviewer })
      ))
    )
    (map-set reviewer-stats
      { reviewer: reviewer }
      {
        total-reviews-given: (+ (get total-reviews-given current-stats) u1),
        total-snark-given: (+ (get total-snark-given current-stats) snark-points),
        most-sarcastic-comment-id: (if (> snark-points u8) review-id (get most-sarcastic-comment-id current-stats)),
        review-count-this-month: (+ (get review-count-this-month current-stats) u1)
      }
    )
  )
)

;; Calculate reputation score (inverse of snark points)
(define-private (calculate-reputation (total-snark uint))
  (if (<= total-snark u10)
    u100
    (if (<= total-snark u50)
      u75
      (if (<= total-snark u100)
        u50
        u25
      )
    )
  )
)

;; Check and award badges based on milestones
(define-private (check-and-award-badges (developer principal))
  (let
    (
      (stats (unwrap! (map-get? developer-stats { developer: developer }) err-not-found))
      (snark-points (get total-snark-points stats))
    )
    ;; Award badges at certain thresholds
    (begin
      (if (is-eq snark-points u10)
        (match (award-badge developer u"First Blood" u"Received your first 10 snark points" u10)
          success true
          error false
        )
        true
      )
      (if (is-eq snark-points u50)
        (match (award-badge developer u"Snark Magnet" u"Accumulated 50 snark points" u50)
          success true
          error false
        )
        true
      )
      (if (is-eq snark-points u100)
        (match (award-badge developer u"Snark Legend" u"Reached 100 snark points" u100)
          success true
          error false
        )
        true
      )
    )
    (ok true)
  )
)

;; Increment badge count for a developer
(define-private (increment-badge-count (developer principal) (badge-type (string-utf8 100)))
  (let
    (
      (current-count (default-to { count: u0 } (map-get? developer-badge-count { developer: developer, badge-type: badge-type })))
    )
    (map-set developer-badge-count
      { developer: developer, badge-type: badge-type }
      { count: (+ (get count current-count) u1) }
    )
  )
)

;; Read-only Functions

;; Get review details
(define-read-only (get-review (review-id uint))
  (ok (map-get? reviews { review-id: review-id }))
)

;; Get developer stats
(define-read-only (get-developer-stats (developer principal))
  (ok (map-get? developer-stats { developer: developer }))
)

;; Get reviewer stats
(define-read-only (get-reviewer-stats (reviewer principal))
  (ok (map-get? reviewer-stats { reviewer: reviewer }))
)

;; Get badge information
(define-read-only (get-badge (badge-id uint))
  (ok (map-get? snark-badges { badge-id: badge-id }))
)

;; Get total reviews submitted
(define-read-only (get-total-reviews)
  (ok (var-get review-counter))
)

;; Get total snark points issued
(define-read-only (get-total-snark)
  (ok (var-get total-snark-issued))
)

;; Get developer badge count
(define-read-only (get-badge-count (developer principal) (badge-type (string-utf8 100)))
  (ok (map-get? developer-badge-count { developer: developer, badge-type: badge-type }))
)

;; Calculate developer's snark rank
(define-read-only (get-snark-rank (developer principal))
  (let
    (
      (stats (map-get? developer-stats { developer: developer }))
    )
    (match stats
      stat-data
        (let ((snark (get total-snark-points stat-data)))
          (ok (if (< snark u10) u"Rookie"
              (if (< snark u25) u"Apprentice"
              (if (< snark u50) u"Journeyman"
              (if (< snark u100) u"Expert"
              u"Master of Snark")))))
        )
      (ok u"Unranked")
    )
  )
)

;; title: sarcasm-linter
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

