;; title: WorldDAO
;; version: 1.0.0
;; summary: Participant-driven virtual world modification and experience governance platform
;; description: Enables collective voting on environment changes and experience prioritization through engagement mechanics

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-voted (err u102))
(define-constant err-proposal-expired (err u103))
(define-constant err-proposal-not-active (err u104))
(define-constant err-insufficient-engagement (err u105))
(define-constant err-invalid-proposal-type (err u106))
(define-constant err-unauthorized (err u107))

;; Proposal types
(define-constant PROPOSAL-TYPE-ENVIRONMENT u1)
(define-constant PROPOSAL-TYPE-EXPERIENCE u2)
(define-constant PROPOSAL-TYPE-GOVERNANCE u3)

;; Voting thresholds
(define-constant min-engagement-to-propose u100)
(define-constant min-engagement-to-vote u10)

;; data vars
(define-data-var proposal-nonce uint u0)
(define-data-var voting-period uint u1008) ;; ~1 week in blocks (assuming 10 min blocks)
(define-data-var quorum-percentage uint u20) ;; 20% quorum required

;; data maps

;; Track user engagement points (earned through participation)
(define-map user-engagement principal uint)

;; Track user activity timestamps for engagement decay
(define-map user-last-activity principal uint)

;; Proposals storage
(define-map proposals
  uint
  {
    proposer: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    proposal-type: uint,
    yes-votes: uint,
    no-votes: uint,
    start-block: uint,
    end-block: uint,
    executed: bool,
    active: bool
  }
)

;; Track votes per proposal per user
(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, weight: uint }
)

;; Track experience priorities (weighted scores)
(define-map experience-priorities
  (string-ascii 50)
  { score: uint, last-updated: uint }
)

;; Track environment modifications
(define-map environment-modifications
  uint
  {
    proposal-id: uint,
    modification-type: (string-ascii 50),
    parameters: (string-utf8 500),
    applied: bool,
    applied-at: uint
  }
)

;; private functions

;; Calculate voting weight based on engagement
(define-private (calculate-voting-weight (engagement uint))
  (if (<= engagement u100)
    u1
    (if (<= engagement u500)
      u2
      (if (<= engagement u1000)
        u3
        u5
      )
    )
  )
)

;; Check if proposal has reached quorum
(define-private (has-quorum (total-votes uint) (total-engagement uint))
  (>= (* total-votes u100) (* total-engagement (var-get quorum-percentage)))
)

;; Internal function to add engagement points
(define-private (add-engagement-internal (participant principal) (points uint))
  (let
    (
      (current-engagement (default-to u0 (map-get? user-engagement participant)))
      (new-engagement (+ current-engagement points))
    )
    (map-set user-engagement participant new-engagement)
    (map-set user-last-activity participant stacks-block-height)
    new-engagement
  )
)

;; public functions

;; Initialize user engagement
(define-public (register-participant)
  (begin
    (map-set user-engagement tx-sender u50)
    (map-set user-last-activity tx-sender stacks-block-height)
    (ok true)
  )
)

;; Add engagement points (only contract owner can call this directly for admin purposes)
(define-public (add-engagement (participant principal) (points uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (add-engagement-internal participant points))
  )
)

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-utf8 500))
    (proposal-type uint))
  (let
    (
      (proposer-engagement (default-to u0 (map-get? user-engagement tx-sender)))
      (proposal-id (+ (var-get proposal-nonce) u1))
      (end-block (+ stacks-block-height (var-get voting-period)))
    )
    (asserts! (>= proposer-engagement min-engagement-to-propose) err-insufficient-engagement)
    (asserts! (or (is-eq proposal-type PROPOSAL-TYPE-ENVIRONMENT)
                  (or (is-eq proposal-type PROPOSAL-TYPE-EXPERIENCE)
                      (is-eq proposal-type PROPOSAL-TYPE-GOVERNANCE)))
              err-invalid-proposal-type)

    (map-set proposals proposal-id
      {
        proposer: tx-sender,
        title: title,
        description: description,
        proposal-type: proposal-type,
        yes-votes: u0,
        no-votes: u0,
        start-block: stacks-block-height,
        end-block: end-block,
        executed: false,
        active: true
      }
    )
    (var-set proposal-nonce proposal-id)

    ;; Reward proposer with engagement points
    (add-engagement-internal tx-sender u20)

    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-yes bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (voter-engagement (default-to u0 (map-get? user-engagement tx-sender)))
      (voting-weight (calculate-voting-weight voter-engagement))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    ;; Validation checks
    (asserts! (>= voter-engagement min-engagement-to-vote) err-insufficient-engagement)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (get active proposal) err-proposal-not-active)
    (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)

    ;; Record vote
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-yes, weight: voting-weight }
    )

    ;; Update proposal vote counts
    (map-set proposals proposal-id
      (merge proposal
        {
          yes-votes: (if vote-yes
                        (+ (get yes-votes proposal) voting-weight)
                        (get yes-votes proposal)),
          no-votes: (if vote-yes
                        (get no-votes proposal)
                        (+ (get no-votes proposal) voting-weight))
        }
      )
    )

    ;; Reward voter with engagement points
    (try! (add-engagement tx-sender u5))

    (ok true)
  )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
    ;; Validation checks
    (asserts! (get active proposal) err-proposal-not-active)
    (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-not-active)
    (asserts! (not (get executed proposal)) err-proposal-not-active)
    (asserts! (> (get yes-votes proposal) (get no-votes proposal)) err-unauthorized)

    ;; Mark as executed
    (map-set proposals proposal-id
      (merge proposal { executed: true, active: false })
    )

    ;; Reward executor with engagement points
    (try! (add-engagement tx-sender u10))

    (ok true)
  )
)

;; Apply environment modification (after proposal passes)
(define-public (apply-environment-modification
    (proposal-id uint)
    (modification-type (string-ascii 50))
    (parameters (string-utf8 500)))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
      (mod-id proposal-id)
    )
    ;; Verify proposal is executed and is environment type
    (asserts! (get executed proposal) err-proposal-not-active)
    (asserts! (is-eq (get proposal-type proposal) PROPOSAL-TYPE-ENVIRONMENT) err-invalid-proposal-type)

    ;; Record the modification
    (map-set environment-modifications mod-id
      {
        proposal-id: proposal-id,
        modification-type: modification-type,
        parameters: parameters,
        applied: true,
        applied-at: stacks-block-height
      }
    )

    (ok true)
  )
)

;; Update experience priority score
(define-public (update-experience-priority
    (experience-name (string-ascii 50))
    (score-adjustment int))
  (let
    (
      (current-priority (default-to { score: u0, last-updated: u0 }
                        (map-get? experience-priorities experience-name)))
      (current-score (get score current-priority))
      (new-score (if (> score-adjustment 0)
                    (+ current-score (to-uint score-adjustment))
                    (if (> current-score (to-uint (* score-adjustment -1)))
                        (- current-score (to-uint (* score-adjustment -1)))
                        u0)))
    )
    (map-set experience-priorities experience-name
      {
        score: new-score,
        last-updated: stacks-block-height
      }
    )

    ;; Reward with small engagement
    (try! (add-engagement tx-sender u2))

    (ok new-score)
  )
)

;; Cancel a proposal (only by proposer or contract owner before voting ends)
(define-public (cancel-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender (get proposer proposal))
                  (is-eq tx-sender contract-owner))
              err-unauthorized)
    (asserts! (get active proposal) err-proposal-not-active)

    (map-set proposals proposal-id
      (merge proposal { active: false })
    )

    (ok true)
  )
)

;; Admin function to update voting period
(define-public (set-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set voting-period new-period)
    (ok true)
  )
)

;; Admin function to update quorum percentage
(define-public (set-quorum-percentage (new-quorum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-quorum u100) err-invalid-proposal-type)
    (var-set quorum-percentage new-quorum)
    (ok true)
  )
)

;; read only functions

;; Get user engagement
(define-read-only (get-user-engagement (user principal))
  (ok (default-to u0 (map-get? user-engagement user)))
)

;; Get user voting weight
(define-read-only (get-voting-weight (user principal))
  (let
    (
      (engagement (default-to u0 (map-get? user-engagement user)))
    )
    (ok (calculate-voting-weight engagement))
  )
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals proposal-id))
)

;; Check if user has voted on proposal
(define-read-only (has-voted (proposal-id uint) (voter principal))
  (ok (is-some (map-get? votes { proposal-id: proposal-id, voter: voter })))
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; Get experience priority
(define-read-only (get-experience-priority (experience-name (string-ascii 50)))
  (ok (map-get? experience-priorities experience-name))
)

;; Get environment modification
(define-read-only (get-environment-modification (mod-id uint))
  (ok (map-get? environment-modifications mod-id))
)

;; Get current proposal count
(define-read-only (get-proposal-count)
  (ok (var-get proposal-nonce))
)

;; Get voting period
(define-read-only (get-voting-period)
  (ok (var-get voting-period))
)

;; Get quorum percentage
(define-read-only (get-quorum-percentage)
  (ok (var-get quorum-percentage))
)

;; Check if proposal is active and within voting period
(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok (and (get active proposal)
                     (<= stacks-block-height (get end-block proposal))))
    (ok false)
  )
)

;; Get proposal status (passed, failed, active)
(define-read-only (get-proposal-status (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
      (if (get executed proposal)
        (ok "executed")
        (if (> stacks-block-height (get end-block proposal))
          (if (> (get yes-votes proposal) (get no-votes proposal))
            (ok "passed")
            (ok "failed"))
          (if (get active proposal)
            (ok "active")
            (ok "cancelled"))))
    err-not-found
  )
)
