;; Hortira Smart Contract
;; A collective funding system for community gardening projects

;; Constants
(define-constant HEAD-GARDENER tx-sender)
(define-constant ERR-GARDENER-ONLY (err u200))
(define-constant ERR-NOT-MEMBER (err u201))
(define-constant ERR-INSUFFICIENT-SEEDS (err u202))
(define-constant ERR-INVALID-DONATION (err u203))
(define-constant ERR-PROJECT-NOT-FOUND (err u204))
(define-constant ERR-PROJECT-COMPLETED (err u205))
(define-constant ERR-REVIEW-PERIOD-CLOSED (err u206))
(define-constant ERR-ALREADY-REVIEWED (err u207))
(define-constant ERR-PROJECT-NOT-APPROVED (err u208))

;; Data Variables
(define-data-var garden-treasury uint u0)
(define-data-var project-sequence uint u0)
(define-data-var required-approvals uint u3)

;; Data Maps
(define-map garden-members principal bool)
(define-map member-donations principal uint)
(define-map garden-projects 
  uint 
  {
    initiator: principal,
    beneficiary: principal,
    funding-amount: uint,
    project-details: (string-ascii 256),
    support-votes: uint,
    oppose-votes: uint,
    completed: bool,
    planted-at: uint,
    harvest-deadline: uint
  }
)
(define-map project-reviews {project-id: uint, reviewer: principal} bool)

;; Private Functions
(define-private (is-garden-member (gardener principal))
  (default-to false (map-get? garden-members gardener))
)

(define-private (has-reviewed (project-id uint) (reviewer principal))
  (is-some (map-get? project-reviews {project-id: project-id, reviewer: reviewer}))
)

;; Public Functions

;; Plant the first seeds (initialize garden)
(define-public (plant-garden)
  (begin
    (asserts! (is-eq tx-sender HEAD-GARDENER) ERR-GARDENER-ONLY)
    (map-set garden-members HEAD-GARDENER true)
    (ok true)
  )
)

;; Welcome new garden member
(define-public (welcome-gardener (new-member principal))
  (begin
    (asserts! (is-eq tx-sender HEAD-GARDENER) ERR-GARDENER-ONLY)
    (map-set garden-members new-member true)
    (ok true)
  )
)

;; Remove garden member
(define-public (remove-gardener (member principal))
  (begin
    (asserts! (is-eq tx-sender HEAD-GARDENER) ERR-GARDENER-ONLY)
    (asserts! (not (is-eq member HEAD-GARDENER)) ERR-GARDENER-ONLY)
    (map-delete garden-members member)
    (ok true)
  )
)

;; Donate seeds to the garden fund
(define-public (donate-seeds (seed-amount uint))
  (let ((existing-donation (default-to u0 (map-get? member-donations tx-sender))))
    (asserts! (> seed-amount u0) ERR-INVALID-DONATION)
    (try! (stx-transfer? seed-amount tx-sender (as-contract tx-sender)))
    (map-set member-donations tx-sender (+ existing-donation seed-amount))
    (var-set garden-treasury (+ (var-get garden-treasury) seed-amount))
    (ok seed-amount)
  )
)

;; Propose new garden project
(define-public (propose-project (beneficiary principal) (funding-amount uint) (project-details (string-ascii 256)))
  (let ((project-id (+ (var-get project-sequence) u1))
        (current-season stacks-block-height))
    (asserts! (is-garden-member tx-sender) ERR-NOT-MEMBER)
    (asserts! (> funding-amount u0) ERR-INVALID-DONATION)
    (asserts! (<= funding-amount (var-get garden-treasury)) ERR-INSUFFICIENT-SEEDS)
    
    (map-set garden-projects project-id {
      initiator: tx-sender,
      beneficiary: beneficiary,
      funding-amount: funding-amount,
      project-details: project-details,
      support-votes: u0,
      oppose-votes: u0,
      completed: false,
      planted-at: current-season,
      harvest-deadline: (+ current-season u144)
    })
    
    (var-set project-sequence project-id)
    (ok project-id)
  )
)

;; Review garden project
(define-public (review-project (project-id uint) (support bool))
  (let ((project (unwrap! (map-get? garden-projects project-id) ERR-PROJECT-NOT-FOUND)))
    (asserts! (is-garden-member tx-sender) ERR-NOT-MEMBER)
    (asserts! (<= stacks-block-height (get harvest-deadline project)) ERR-REVIEW-PERIOD-CLOSED)
    (asserts! (not (has-reviewed project-id tx-sender)) ERR-ALREADY-REVIEWED)
    
    (map-set project-reviews {project-id: project-id, reviewer: tx-sender} true)
    
    (if support
      (map-set garden-projects project-id (merge project {support-votes: (+ (get support-votes project) u1)}))
      (map-set garden-projects project-id (merge project {oppose-votes: (+ (get oppose-votes project) u1)}))
    )
    
    (ok true)
  )
)

;; Harvest approved project funds
(define-public (harvest-project (project-id uint))
  (let ((project (unwrap! (map-get? garden-projects project-id) ERR-PROJECT-NOT-FOUND)))
    (asserts! (is-garden-member tx-sender) ERR-NOT-MEMBER)
    (asserts! (not (get completed project)) ERR-PROJECT-COMPLETED)
    (asserts! (>= (get support-votes project) (var-get required-approvals)) ERR-PROJECT-NOT-APPROVED)
    (asserts! (> (get support-votes project) (get oppose-votes project)) ERR-PROJECT-NOT-APPROVED)
    
    (try! (as-contract (stx-transfer? (get funding-amount project) tx-sender (get beneficiary project))))
    
    (map-set garden-projects project-id (merge project {completed: true}))
    (var-set garden-treasury (- (var-get garden-treasury) (get funding-amount project)))
    
    (ok true)
  )
)

;; Emergency garden rescue (head gardener only)
(define-public (emergency-rescue (rescue-amount uint) (rescue-recipient principal))
  (begin
    (asserts! (is-eq tx-sender HEAD-GARDENER) ERR-GARDENER-ONLY)
    (asserts! (<= rescue-amount (var-get garden-treasury)) ERR-INSUFFICIENT-SEEDS)
    
    (try! (as-contract (stx-transfer? rescue-amount tx-sender rescue-recipient)))
    (var-set garden-treasury (- (var-get garden-treasury) rescue-amount))
    
    (ok true)
  )
)

;; Update approval requirements
(define-public (update-approval-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender HEAD-GARDENER) ERR-GARDENER-ONLY)
    (var-set required-approvals new-threshold)
    (ok true)
  )
)

;; Read-only functions

;; Check garden treasury
(define-read-only (get-garden-treasury)
  (var-get garden-treasury)
)

;; Get member donation history
(define-read-only (get-member-donations (member principal))
  (default-to u0 (map-get? member-donations member))
)

;; Verify garden membership
(define-read-only (is-verified-gardener (member principal))
  (is-garden-member member)
)

;; Get project information
(define-read-only (get-project-info (project-id uint))
  (map-get? garden-projects project-id)
)

;; Get current project sequence
(define-read-only (get-project-sequence)
  (var-get project-sequence)
)

;; Get approval threshold
(define-read-only (get-approval-threshold)
  (var-get required-approvals)
)

;; Check review status
(define-read-only (get-review-status (project-id uint) (reviewer principal))
  (map-get? project-reviews {project-id: project-id, reviewer: reviewer})
)