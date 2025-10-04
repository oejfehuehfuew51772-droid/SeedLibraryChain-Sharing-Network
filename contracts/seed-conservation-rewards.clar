;; title: seed-conservation-rewards
;; version: 1.0.0
;; summary: Token rewards for contributing seeds to library and successfully growing shared varieties
;; description: A comprehensive reward system that incentivizes community participation through token awards
;;              for seed contributions, growing success, conservation activities, and educational content.

;; traits
;;

;; token definitions
(define-fungible-token conservation-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u400))
(define-constant err-participant-not-found (err u401))
(define-constant err-insufficient-balance (err u402))
(define-constant err-invalid-parameters (err u403))
(define-constant err-unauthorized (err u404))
(define-constant err-reward-already-claimed (err u405))
(define-constant err-achievement-not-found (err u406))
(define-constant err-season-not-found (err u407))

;; Reward amounts for different activities (defined inline in functions)
;; Base reward values: seed-contribution: u100, successful-grow: u50, variety-registration: u75
;; educational-content: u150, stewardship: u200, conservation-milestone: u300
;; community-feedback: u25, seasonal-participation: u100

;; Achievement levels and thresholds
(define-constant achievement-novice-threshold u500)
(define-constant achievement-contributor-threshold u1500)
(define-constant achievement-expert-threshold u5000)
(define-constant achievement-master-threshold u10000)

;; data vars
(define-data-var total-tokens-issued uint u0)
(define-data-var reward-pool-balance uint u1000000) ;; Initial reward pool
(define-data-var current-season uint u1)
(define-data-var rewards-active bool true)
(define-data-var base-multiplier uint u100) ;; Base 1.0x multiplier

;; data maps
;; Participant reward tracking
(define-map reward-participants
    { participant: principal }
    {
        total-earned: uint,
        total-claimed: uint,
        available-balance: uint,
        achievement-level: uint,
        seasonal-points: uint,
        last-activity: uint,
        join-date: uint,
        active: bool
    }
)

;; Activity-based reward tracking
(define-map activity-rewards
    { participant: principal, activity-type: (string-ascii 50), activity-id: uint }
    {
        reward-amount: uint,
        earned-date: uint,
        claimed: bool,
        season: uint,
        multiplier: uint,
        notes: (string-ascii 200)
    }
)

;; Achievement badges and milestones
(define-map achievement-badges
    { participant: principal, achievement-type: (string-ascii 50) }
    {
        badge-name: (string-ascii 100),
        earned-date: uint,
        requirements-met: uint,
        badge-level: uint,
        special-rewards: uint
    }
)

;; Seasonal campaigns and bonuses
(define-map seasonal-campaigns
    { season: uint }
    {
        campaign-name: (string-ascii 100),
        start-date: uint,
        end-date: uint,
        bonus-multiplier: uint,
        target-activities: (string-ascii 200),
        participants: uint,
        total-rewards-distributed: uint,
        active: bool
    }
)

;; Community leaderboard
(define-map seasonal-leaderboard
    { season: uint, rank: uint }
    {
        participant: principal,
        seasonal-score: uint,
        activities-completed: uint,
        bonus-earned: uint
    }
)

;; Referral and mentorship rewards
(define-map referral-rewards
    { referrer: principal, referred: principal }
    {
        referral-date: uint,
        referrer-reward: uint,
        referred-bonus: uint,
        milestones-achieved: uint,
        active: bool
    }
)

;; Special event rewards
(define-map special-events
    { event-id: uint }
    {
        event-name: (string-ascii 100),
        event-type: (string-ascii 50),
        start-date: uint,
        end-date: uint,
        reward-multiplier: uint,
        participation-requirement: (string-ascii 200),
        max-participants: uint,
        current-participants: uint,
        total-rewards: uint
    }
)

;; Reward redemption history
(define-map redemption-history
    { participant: principal, redemption-id: uint }
    {
        redemption-date: uint,
        tokens-redeemed: uint,
        redemption-type: (string-ascii 50),
        description: (string-ascii 200),
        status: (string-ascii 20)
    }
)

;; public functions

;; Initialize participant in rewards program
(define-public (join-rewards-program)
    (let (
        (current-time u1000000)
        (joining-bonus u50)
    )
        (asserts! (var-get rewards-active) err-unauthorized)
        (asserts! (is-none (map-get? reward-participants { participant: tx-sender })) err-participant-not-found)
        
        (map-set reward-participants
            { participant: tx-sender }
            {
                total-earned: joining-bonus,
                total-claimed: u0,
                available-balance: joining-bonus,
                achievement-level: u0,
                seasonal-points: joining-bonus,
                last-activity: current-time,
                join-date: current-time,
                active: true
            }
        )
        (ok true)
    )
)

;; Award tokens for seed contribution
(define-public (reward-seed-contribution
    (contributor principal)
    (variety-id uint)
    (quantity uint))
    (let (
        (base-reward u100)
        (quantity-bonus (if (<= (* quantity u5) u200) (* quantity u5) u200)) ;; Max 200 bonus
        (total-reward (+ base-reward quantity-bonus))
        (current-time u1000001)
    )
        (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender contributor)) err-unauthorized)
        (asserts! (> total-reward u0) err-invalid-parameters)
        
        ;; Update or create participant
        (match (map-get? reward-participants { participant: contributor })
            participant-data
            (map-set reward-participants
                { participant: contributor }
                (merge participant-data {
                    total-earned: (+ (get total-earned participant-data) total-reward),
                    available-balance: (+ (get available-balance participant-data) total-reward),
                    last-activity: current-time
                })
            )
            (map-set reward-participants
                { participant: contributor }
                {
                    total-earned: total-reward,
                    total-claimed: u0,
                    available-balance: total-reward,
                    achievement-level: u0,
                    seasonal-points: total-reward,
                    last-activity: current-time,
                    join-date: current-time,
                    active: true
                }
            )
        )
        (ok total-reward)
    )
)

;; Award tokens for successful growing
(define-public (reward-successful-grow
    (grower principal)
    (distribution-id uint)
    (success-rate uint))
    (let (
        (base-reward u50)
        (success-bonus (* success-rate u2))
        (total-reward (+ base-reward success-bonus))
        (current-time u1000002)
    )
        (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender grower)) err-unauthorized)
        (asserts! (<= success-rate u100) err-invalid-parameters)
        
        (match (map-get? reward-participants { participant: grower })
            participant-data
            (map-set reward-participants
                { participant: grower }
                (merge participant-data {
                    total-earned: (+ (get total-earned participant-data) total-reward),
                    available-balance: (+ (get available-balance participant-data) total-reward),
                    last-activity: current-time
                })
            )
            (map-set reward-participants
                { participant: grower }
                {
                    total-earned: total-reward,
                    total-claimed: u0,
                    available-balance: total-reward,
                    achievement-level: u0,
                    seasonal-points: total-reward,
                    last-activity: current-time,
                    join-date: current-time,
                    active: true
                }
            )
        )
        (ok total-reward)
    )
)

;; Award tokens for variety registration
(define-public (reward-variety-registration
    (registrar principal)
    (variety-id uint))
    (let (
        (total-reward u75)
        (current-time u1000003)
    )
        (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender registrar)) err-unauthorized)
        
        (match (map-get? reward-participants { participant: registrar })
            participant-data
            (map-set reward-participants
                { participant: registrar }
                (merge participant-data {
                    total-earned: (+ (get total-earned participant-data) total-reward),
                    available-balance: (+ (get available-balance participant-data) total-reward),
                    last-activity: current-time
                })
            )
            (map-set reward-participants
                { participant: registrar }
                {
                    total-earned: total-reward,
                    total-claimed: u0,
                    available-balance: total-reward,
                    achievement-level: u0,
                    seasonal-points: total-reward,
                    last-activity: current-time,
                    join-date: current-time,
                    active: true
                }
            )
        )
        (ok total-reward)
    )
)

;; Award tokens for educational content creation
(define-public (reward-educational-content
    (author principal)
    (content-id uint)
    (content-quality uint))
    (let (
        (base-reward u150)
        (quality-bonus (* content-quality u3))
        (total-reward (+ base-reward quality-bonus))
        (current-time u1000004)
    )
        (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender author)) err-unauthorized)
        (asserts! (<= content-quality u100) err-invalid-parameters)
        
        (match (map-get? reward-participants { participant: author })
            participant-data
            (map-set reward-participants
                { participant: author }
                (merge participant-data {
                    total-earned: (+ (get total-earned participant-data) total-reward),
                    available-balance: (+ (get available-balance participant-data) total-reward),
                    last-activity: current-time
                })
            )
            (map-set reward-participants
                { participant: author }
                {
                    total-earned: total-reward,
                    total-claimed: u0,
                    available-balance: total-reward,
                    achievement-level: u0,
                    seasonal-points: total-reward,
                    last-activity: current-time,
                    join-date: current-time,
                    active: true
                }
            )
        )
        (ok total-reward)
    )
)

;; Award tokens for stewardship activities
(define-public (reward-stewardship
    (steward principal)
    (heritage-id uint)
    (activity-score uint))
    (let (
        (base-reward u200)
        (activity-bonus (* activity-score u5))
        (total-reward (+ base-reward activity-bonus))
        (current-time u1000005)
    )
        (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender steward)) err-unauthorized)
        (asserts! (<= activity-score u100) err-invalid-parameters)
        
        (match (map-get? reward-participants { participant: steward })
            participant-data
            (map-set reward-participants
                { participant: steward }
                (merge participant-data {
                    total-earned: (+ (get total-earned participant-data) total-reward),
                    available-balance: (+ (get available-balance participant-data) total-reward),
                    last-activity: current-time
                })
            )
            (map-set reward-participants
                { participant: steward }
                {
                    total-earned: total-reward,
                    total-claimed: u0,
                    available-balance: total-reward,
                    achievement-level: u0,
                    seasonal-points: total-reward,
                    last-activity: current-time,
                    join-date: current-time,
                    active: true
                }
            )
        )
        (ok total-reward)
    )
)

;; Award seasonal participation bonus
(define-public (award-seasonal-bonus
    (participant principal)
    (activities-completed uint))
    (let (
        (base-bonus u100)
        (activity-multiplier (if (<= activities-completed u5) activities-completed u5)) ;; Max 5x multiplier
        (total-bonus (* base-bonus activity-multiplier))
        (current-time u1000006)
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (match (map-get? reward-participants { participant: participant })
            participant-data
            (map-set reward-participants
                { participant: participant }
                (merge participant-data {
                    total-earned: (+ (get total-earned participant-data) total-bonus),
                    available-balance: (+ (get available-balance participant-data) total-bonus),
                    last-activity: current-time
                })
            )
            (map-set reward-participants
                { participant: participant }
                {
                    total-earned: total-bonus,
                    total-claimed: u0,
                    available-balance: total-bonus,
                    achievement-level: u0,
                    seasonal-points: total-bonus,
                    last-activity: current-time,
                    join-date: current-time,
                    active: true
                }
            )
        )
        (ok total-bonus)
    )
)

;; Claim available token rewards
(define-public (claim-rewards (amount uint))
    (let (
        (participant-data (unwrap! (map-get? reward-participants { participant: tx-sender }) err-participant-not-found))
        (available-balance (get available-balance participant-data))
    )
        (asserts! (get active participant-data) err-unauthorized)
        (asserts! (> amount u0) err-invalid-parameters)
        (asserts! (<= amount available-balance) err-insufficient-balance)
        
        ;; Mint tokens to participant
        (try! (ft-mint? conservation-token amount tx-sender))
        
        ;; Update participant balance
        (map-set reward-participants
            { participant: tx-sender }
            (merge participant-data {
                total-claimed: (+ (get total-claimed participant-data) amount),
                available-balance: (- available-balance amount)
            })
        )
        
        (var-set total-tokens-issued (+ (var-get total-tokens-issued) amount))
        (ok amount)
    )
)

;; Transfer tokens between participants
(define-public (transfer-tokens (amount uint) (recipient principal))
    (let (
        (sender-balance (ft-get-balance conservation-token tx-sender))
    )
        (asserts! (> amount u0) err-invalid-parameters)
        (asserts! (<= amount sender-balance) err-insufficient-balance)
        (ft-transfer? conservation-token amount tx-sender recipient)
    )
)

;; Create special event campaign
(define-public (create-special-event
    (event-name (string-ascii 100))
    (event-type (string-ascii 50))
    (duration uint)
    (reward-multiplier uint)
    (participation-requirement (string-ascii 200))
    (max-participants uint))
    (let (
        (event-id (+ (var-get current-season) u1000000))
        (current-time u1000007)
        (end-time (+ current-time duration))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> (len event-name) u0) err-invalid-parameters)
        (asserts! (> duration u0) err-invalid-parameters)
        
        (map-set special-events
            { event-id: event-id }
            {
                event-name: event-name,
                event-type: event-type,
                start-date: current-time,
                end-date: end-time,
                reward-multiplier: reward-multiplier,
                participation-requirement: participation-requirement,
                max-participants: max-participants,
                current-participants: u0,
                total-rewards: u0
            }
        )
        (ok event-id)
    )
)

;; Update achievement level based on earned tokens
(define-public (update-achievement-level (participant principal))
    (let (
        (participant-data (unwrap! (map-get? reward-participants { participant: participant }) err-participant-not-found))
        (total-earned (get total-earned participant-data))
        (new-level (calculate-achievement-level total-earned))
        (current-level (get achievement-level participant-data))
    )
        (if (> new-level current-level)
            (begin
                (let (
                    (level-bonus (* new-level u100))
                )
                    (map-set reward-participants
                        { participant: participant }
                        (merge participant-data { 
                            achievement-level: new-level,
                            total-earned: (+ total-earned level-bonus),
                            available-balance: (+ (get available-balance participant-data) level-bonus)
                        })
                    )
                )
                (ok new-level)
            )
            (ok current-level)
        )
    )
)

;; read only functions

;; Get participant reward information
(define-read-only (get-participant-rewards (participant principal))
    (map-get? reward-participants { participant: participant })
)

;; Get activity reward details
(define-read-only (get-activity-reward (participant principal) (activity-type (string-ascii 50)) (activity-id uint))
    (map-get? activity-rewards { participant: participant, activity-type: activity-type, activity-id: activity-id })
)

;; Get achievement badge information
(define-read-only (get-achievement-badge (participant principal) (achievement-type (string-ascii 50)))
    (map-get? achievement-badges { participant: participant, achievement-type: achievement-type })
)

;; Get seasonal campaign details
(define-read-only (get-seasonal-campaign (season uint))
    (map-get? seasonal-campaigns { season: season })
)

;; Get special event information
(define-read-only (get-special-event (event-id uint))
    (map-get? special-events { event-id: event-id })
)

;; Get participant token balance
(define-read-only (get-token-balance (participant principal))
    (ft-get-balance conservation-token participant)
)

;; Get total tokens issued
(define-read-only (get-total-tokens-issued)
    (var-get total-tokens-issued)
)

;; Get current season
(define-read-only (get-current-season)
    (var-get current-season)
)

;; Check if rewards are active
(define-read-only (are-rewards-active)
    (var-get rewards-active)
)

;; Get leaderboard position
(define-read-only (get-leaderboard-position (season uint) (rank uint))
    (map-get? seasonal-leaderboard { season: season, rank: rank })
)

;; Calculate potential rewards for activity
(define-read-only (calculate-potential-reward (activity-type (string-ascii 50)) (base-value uint))
    (let (
        (multiplier (var-get base-multiplier))
        (base-reward (if (is-eq activity-type "seed-contribution")
                        u100
                        (if (is-eq activity-type "successful-grow")
                            u50
                            (if (is-eq activity-type "variety-registration")
                                u75
                                (if (is-eq activity-type "educational-content")
                                    u150
                                    (if (is-eq activity-type "stewardship")
                                        u200
                                        u0
                                    )
                                )
                            )
                        )
                     ))
    )
        (/ (* base-reward multiplier base-value) u100)
    )
)

;; private functions


;; Calculate achievement level based on total earned tokens
(define-private (calculate-achievement-level (total-earned uint))
    (if (>= total-earned achievement-master-threshold)
        u4
        (if (>= total-earned achievement-expert-threshold)
            u3
            (if (>= total-earned achievement-contributor-threshold)
                u2
                (if (>= total-earned achievement-novice-threshold)
                    u1
                    u0
                )
            )
        )
    )
)

;; Calculate seasonal bonus multiplier
(define-private (calculate-seasonal-multiplier (participant principal))
    (match (map-get? reward-participants { participant: participant })
        participant-data
        (let (
            (seasonal-points (get seasonal-points participant-data))
            (achievement-level (get achievement-level participant-data))
        )
            (+ u100 (* achievement-level u10) (if (<= (/ seasonal-points u100) u50) (/ seasonal-points u100) u50))
        )
        u100
    )
)
