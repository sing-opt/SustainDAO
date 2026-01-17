;; title: SustainDAO
;; version: 1.0.0
;; summary: Environmental responsibility voting contract for green practice adoption
;; description: A DAO contract for voting on sustainability initiatives, tracking community
;;              benchmarks, and distributing reward tokens for environmental contributions

;; traits
;;

;; token definitions
(define-fungible-token sustain-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-VOTED (err u102))
(define-constant ERR-PROPOSAL-EXPIRED (err u103))
(define-constant ERR-PROPOSAL-ACTIVE (err u104))
(define-constant ERR-INSUFFICIENT-TOKENS (err u105))
(define-constant ERR-INVALID-PROPOSAL (err u106))
(define-constant ERR-MEMBER-NOT-FOUND (err u107))
(define-constant ERR-ALREADY-MEMBER (err u108))
(define-constant ERR-BENCHMARK-NOT-FOUND (err u109))
(define-constant ERR-ZERO-AMOUNT (err u110))

;; Proposal duration in blocks (approximately 2 weeks at 10 min blocks)
(define-constant PROPOSAL-DURATION u2016)
;; Minimum tokens required to create a proposal
(define-constant MIN-PROPOSAL-TOKENS u100)
;; Voting reward amount
(define-constant VOTE-REWARD u10)
;; Proposal creation reward
(define-constant PROPOSAL-REWARD u50)
;; Benchmark achievement reward
(define-constant BENCHMARK-REWARD u100)

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var benchmark-counter uint u0)
(define-data-var total-members uint u0)
(define-data-var total-initiatives-passed uint u0)

;; data maps

;; Member information
(define-map members
    principal
    {
        joined-at: uint,
        reputation: uint,
        proposals-created: uint,
        votes-cast: uint,
        benchmarks-achieved: uint
    }
)

;; Proposal structure for sustainability initiatives
(define-map proposals
    uint
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        passed: bool
    }
)

;; Track who voted on which proposal
(define-map votes
    { proposal-id: uint, voter: principal }
    { vote: bool, weight: uint }
)

;; Community benchmarks for environmental goals
(define-map benchmarks
    uint
    {
        name: (string-ascii 100),
        target-value: uint,
        current-value: uint,
        unit: (string-ascii 20),
        achieved: bool,
        created-at: uint
    }
)

;; Track member contributions to benchmarks
(define-map benchmark-contributions
    { benchmark-id: uint, contributor: principal }
    { amount: uint }
)

;; public functions

;; Join the DAO as a member
(define-public (join-dao)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? members caller)) ERR-ALREADY-MEMBER)
        (map-set members caller {
            joined-at: stacks-block-height,
            reputation: u100,
            proposals-created: u0,
            votes-cast: u0,
            benchmarks-achieved: u0
        })
        (var-set total-members (+ (var-get total-members) u1))
        ;; Mint initial tokens for new member
        (try! (ft-mint? sustain-token u100 caller))
        (ok true)
    )
)

;; Create a new sustainability proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50)))
    (let
        (
            (caller tx-sender)
            (proposal-id (+ (var-get proposal-counter) u1))
            (member-data (unwrap! (map-get? members caller) ERR-MEMBER-NOT-FOUND))
            (caller-balance (ft-get-balance sustain-token caller))
        )
        ;; Check member has enough tokens
        (asserts! (>= caller-balance MIN-PROPOSAL-TOKENS) ERR-INSUFFICIENT-TOKENS)
        ;; Validate title is not empty
        (asserts! (> (len title) u0) ERR-INVALID-PROPOSAL)

        ;; Create the proposal
        (map-set proposals proposal-id {
            creator: caller,
            title: title,
            description: description,
            category: category,
            votes-for: u0,
            votes-against: u0,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height PROPOSAL-DURATION),
            executed: false,
            passed: false
        })

        ;; Update member stats
        (map-set members caller (merge member-data {
            proposals-created: (+ (get proposals-created member-data) u1)
        }))

        ;; Update counter
        (var-set proposal-counter proposal-id)

        ;; Reward proposal creator
        (try! (ft-mint? sustain-token PROPOSAL-REWARD caller))

        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (caller tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (member-data (unwrap! (map-get? members caller) ERR-MEMBER-NOT-FOUND))
            (vote-weight (ft-get-balance sustain-token caller))
        )
        ;; Check proposal is still active
        (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
        ;; Check hasn't already voted
        (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: caller })) ERR-ALREADY-VOTED)
        ;; Check voter has tokens
        (asserts! (> vote-weight u0) ERR-INSUFFICIENT-TOKENS)

        ;; Record the vote
        (map-set votes { proposal-id: proposal-id, voter: caller } { vote: vote-for, weight: vote-weight })

        ;; Update proposal vote counts
        (if vote-for
            (map-set proposals proposal-id (merge proposal {
                votes-for: (+ (get votes-for proposal) vote-weight)
            }))
            (map-set proposals proposal-id (merge proposal {
                votes-against: (+ (get votes-against proposal) vote-weight)
            }))
        )

        ;; Update member stats
        (map-set members caller (merge member-data {
            votes-cast: (+ (get votes-cast member-data) u1),
            reputation: (+ (get reputation member-data) u5)
        }))

        ;; Reward voter
        (try! (ft-mint? sustain-token VOTE-REWARD caller))

        (ok true)
    )
)

;; Execute a proposal after voting period ends
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
        )
        ;; Check voting period has ended
        (asserts! (> stacks-block-height (get end-block proposal)) ERR-PROPOSAL-ACTIVE)
        ;; Check not already executed
        (asserts! (not (get executed proposal)) ERR-INVALID-PROPOSAL)

        ;; Determine if passed (more votes for than against)
        (let
            (
                (passed (> (get votes-for proposal) (get votes-against proposal)))
            )
            (map-set proposals proposal-id (merge proposal {
                executed: true,
                passed: passed
            }))

            (if passed
                (var-set total-initiatives-passed (+ (var-get total-initiatives-passed) u1))
                false
            )

            (ok passed)
        )
    )
)

;; Create a community benchmark
(define-public (create-benchmark
    (name (string-ascii 100))
    (target-value uint)
    (unit (string-ascii 20)))
    (let
        (
            (caller tx-sender)
            (benchmark-id (+ (var-get benchmark-counter) u1))
        )
        ;; Only contract owner can create benchmarks
        (asserts! (is-eq caller CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> target-value u0) ERR-ZERO-AMOUNT)

        (map-set benchmarks benchmark-id {
            name: name,
            target-value: target-value,
            current-value: u0,
            unit: unit,
            achieved: false,
            created-at: stacks-block-height
        })

        (var-set benchmark-counter benchmark-id)
        (ok benchmark-id)
    )
)

;; Contribute to a benchmark
(define-public (contribute-to-benchmark (benchmark-id uint) (contribution uint))
    (let
        (
            (caller tx-sender)
            (benchmark (unwrap! (map-get? benchmarks benchmark-id) ERR-BENCHMARK-NOT-FOUND))
            (member-data (unwrap! (map-get? members caller) ERR-MEMBER-NOT-FOUND))
            (existing-contribution (default-to { amount: u0 }
                (map-get? benchmark-contributions { benchmark-id: benchmark-id, contributor: caller })))
        )
        ;; Benchmark must not be achieved yet
        (asserts! (not (get achieved benchmark)) ERR-INVALID-PROPOSAL)
        (asserts! (> contribution u0) ERR-ZERO-AMOUNT)

        ;; Update contribution
        (map-set benchmark-contributions
            { benchmark-id: benchmark-id, contributor: caller }
            { amount: (+ (get amount existing-contribution) contribution) }
        )

        ;; Update benchmark progress
        (let
            (
                (new-value (+ (get current-value benchmark) contribution))
                (is-achieved (>= new-value (get target-value benchmark)))
            )
            (map-set benchmarks benchmark-id (merge benchmark {
                current-value: new-value,
                achieved: is-achieved
            }))

            ;; If benchmark achieved, reward the contributor
            (if is-achieved
                (begin
                    (map-set members caller (merge member-data {
                        benchmarks-achieved: (+ (get benchmarks-achieved member-data) u1),
                        reputation: (+ (get reputation member-data) u50)
                    }))
                    (try! (ft-mint? sustain-token BENCHMARK-REWARD caller))
                    (ok true)
                )
                (ok true)
            )
        )
    )
)

;; Transfer tokens between members
(define-public (transfer-tokens (amount uint) (recipient principal))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (try! (ft-transfer? sustain-token amount caller recipient))
        (ok true)
    )
)

;; Admin function to mint reward tokens
(define-public (mint-rewards (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-ZERO-AMOUNT)
        (ft-mint? sustain-token amount recipient)
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get member information
(define-read-only (get-member (member-principal principal))
    (map-get? members member-principal)
)

;; Get vote details
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get benchmark details
(define-read-only (get-benchmark (benchmark-id uint))
    (map-get? benchmarks benchmark-id)
)

;; Get benchmark contribution
(define-read-only (get-benchmark-contribution (benchmark-id uint) (contributor principal))
    (map-get? benchmark-contributions { benchmark-id: benchmark-id, contributor: contributor })
)

;; Get total number of proposals
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; Get total number of members
(define-read-only (get-member-count)
    (var-get total-members)
)

;; Get total initiatives passed
(define-read-only (get-total-initiatives-passed)
    (var-get total-initiatives-passed)
)

;; Get benchmark count
(define-read-only (get-benchmark-count)
    (var-get benchmark-counter)
)

;; Get token balance for a principal
(define-read-only (get-token-balance (account principal))
    (ft-get-balance sustain-token account)
)

;; Check if proposal is active
(define-read-only (is-proposal-active (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal (and
            (<= stacks-block-height (get end-block proposal))
            (not (get executed proposal))
        )
        false
    )
)

;; Get proposal status
(define-read-only (get-proposal-status (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
            (if (get executed proposal)
                (if (get passed proposal)
                    "passed"
                    "rejected"
                )
                (if (<= stacks-block-height (get end-block proposal))
                    "active"
                    "pending-execution"
                )
            )
        "not-found"
    )
)

;; Check if address is a member
(define-read-only (is-member (account principal))
    (is-some (map-get? members account))
)

;; Get benchmark progress percentage (returns value 0-100)
(define-read-only (get-benchmark-progress (benchmark-id uint))
    (match (map-get? benchmarks benchmark-id)
        benchmark
            (let
                (
                    (current (get current-value benchmark))
                    (target (get target-value benchmark))
                )
                (if (is-eq target u0)
                    u0
                    (/ (* current u100) target)
                )
            )
        u0
    )
)

;; private functions
;;
