;; title: seed-sharing-tracking
;; version: 1.0.0
;; summary: Track seed sharing between community members and monitor growing success rates
;; description: A comprehensive system for managing seed distribution, tracking member interactions,
;;              and monitoring the success rates of shared seeds in the community network.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-member-not-found (err u201))
(define-constant err-request-not-found (err u202))
(define-constant err-invalid-parameters (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-insufficient-seeds (err u205))
(define-constant err-request-already-fulfilled (err u206))
(define-constant err-member-already-exists (err u207))

;; Status constants
(define-constant status-pending u0)
(define-constant status-approved u1)
(define-constant status-fulfilled u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)

;; data vars
(define-data-var member-counter uint u0)
(define-data-var request-counter uint u0)
(define-data-var sharing-active bool true)

;; data maps
;; Member registry and profiles
(define-map community-members
    { member-address: principal }
    {
        member-id: uint,
        display-name: (string-ascii 100),
        location: (string-ascii 100),
        join-date: uint,
        reputation-score: uint,
        total-shares: uint,
        total-requests: uint,
        successful-grows: uint,
        failed-grows: uint,
        active: bool,
        verified: bool
    }
)

;; Seed sharing requests
(define-map sharing-requests
    { request-id: uint }
    {
        requester: principal,
        variety-id: uint,
        variety-name: (string-ascii 100),
        quantity-requested: uint,
        request-date: uint,
        requested-planting-date: uint,
        reason: (string-ascii 200),
        status: uint,
        fulfiller: (optional principal),
        fulfilled-date: (optional uint),
        notes: (string-ascii 300)
    }
)

;; Seed distribution tracking
(define-map seed-distributions
    { distribution-id: uint }
    {
        request-id: uint,
        from-member: principal,
        to-member: principal,
        variety-id: uint,
        quantity-shared: uint,
        distribution-date: uint,
        expected-harvest-date: uint,
        tracking-code: (string-ascii 50),
        conditions: (string-ascii 200),
        completed: bool
    }
)

;; Growing results and feedback
(define-map growing-results
    { distribution-id: uint }
    {
        grower: principal,
        planted-date: uint,
        germination-rate: uint,
        harvest-date: (optional uint),
        harvest-success: bool,
        yield-amount: uint,
        seed-quality-rating: uint,
        grower-notes: (string-ascii 300),
        would-recommend: bool,
        reported-date: uint
    }
)

;; Member ratings and feedback
(define-map member-ratings
    { rater: principal, rated-member: principal, distribution-id: uint }
    {
        reliability-rating: uint,
        seed-quality-rating: uint,
        communication-rating: uint,
        overall-rating: uint,
        feedback-notes: (string-ascii 200),
        rating-date: uint
    }
)

;; Seed inventory tracking
(define-map member-inventory
    { member: principal, variety-id: uint }
    {
        available-quantity: uint,
        reserved-quantity: uint,
        harvest-year: uint,
        storage-conditions: (string-ascii 100),
        viability-tested: bool,
        last-updated: uint
    }
)

;; public functions

;; Register as a community member
(define-public (register-member
    (display-name (string-ascii 100))
    (location (string-ascii 100)))
    (let (
        (member-id (+ (var-get member-counter) u1))
        (current-time u1000010)
    )
        (asserts! (var-get sharing-active) err-unauthorized)
        (asserts! (> (len display-name) u0) err-invalid-parameters)
        (asserts! (is-none (map-get? community-members { member-address: tx-sender })) err-member-already-exists)
        
        (map-set community-members
            { member-address: tx-sender }
            {
                member-id: member-id,
                display-name: display-name,
                location: location,
                join-date: current-time,
                reputation-score: u100,
                total-shares: u0,
                total-requests: u0,
                successful-grows: u0,
                failed-grows: u0,
                active: true,
                verified: false
            }
        )
        
        (var-set member-counter member-id)
        (ok member-id)
    )
)

;; Request seeds from the community
(define-public (request-seeds
    (variety-id uint)
    (variety-name (string-ascii 100))
    (quantity-requested uint)
    (requested-planting-date uint)
    (reason (string-ascii 200)))
    (let (
        (request-id (+ (var-get request-counter) u1))
        (current-time u1000011)
        (member (unwrap! (map-get? community-members { member-address: tx-sender }) err-member-not-found))
    )
        (asserts! (get active member) err-unauthorized)
        (asserts! (> quantity-requested u0) err-invalid-parameters)
        (asserts! (> (len variety-name) u0) err-invalid-parameters)
        (asserts! (> requested-planting-date current-time) err-invalid-parameters)
        
        (map-set sharing-requests
            { request-id: request-id }
            {
                requester: tx-sender,
                variety-id: variety-id,
                variety-name: variety-name,
                quantity-requested: quantity-requested,
                request-date: current-time,
                requested-planting-date: requested-planting-date,
                reason: reason,
                status: status-pending,
                fulfiller: none,
                fulfilled-date: none,
                notes: ""
            }
        )
        
        ;; Update member request count
        (map-set community-members
            { member-address: tx-sender }
            (merge member { total-requests: (+ (get total-requests member) u1) })
        )
        
        (var-set request-counter request-id)
        (ok request-id)
    )
)

;; Fulfill a seed request
(define-public (fulfill-request
    (request-id uint)
    (quantity-to-share uint)
    (tracking-code (string-ascii 50))
    (conditions (string-ascii 200)))
    (let (
        (request (unwrap! (map-get? sharing-requests { request-id: request-id }) err-request-not-found))
        (member (unwrap! (map-get? community-members { member-address: tx-sender }) err-member-not-found))
        (current-time u1000012)
        (distribution-id request-id) ;; Using request-id as distribution-id for simplicity
    )
        (asserts! (get active member) err-unauthorized)
        (asserts! (is-eq (get status request) status-pending) err-request-already-fulfilled)
        (asserts! (> quantity-to-share u0) err-invalid-parameters)
        (asserts! (<= quantity-to-share (get quantity-requested request)) err-invalid-parameters)
        
        ;; Update request status
        (map-set sharing-requests
            { request-id: request-id }
            (merge request { 
                status: status-fulfilled,
                fulfiller: (some tx-sender),
                fulfilled-date: (some current-time)
            })
        )
        
        ;; Create distribution record
        (map-set seed-distributions
            { distribution-id: distribution-id }
            {
                request-id: request-id,
                from-member: tx-sender,
                to-member: (get requester request),
                variety-id: (get variety-id request),
                quantity-shared: quantity-to-share,
                distribution-date: current-time,
                expected-harvest-date: (get requested-planting-date request),
                tracking-code: tracking-code,
                conditions: conditions,
                completed: false
            }
        )
        
        ;; Update member share count
        (map-set community-members
            { member-address: tx-sender }
            (merge member { total-shares: (+ (get total-shares member) u1) })
        )
        
        (ok distribution-id)
    )
)

;; Report growing results
(define-public (report-growing-results
    (distribution-id uint)
    (planted-date uint)
    (germination-rate uint)
    (harvest-success bool)
    (yield-amount uint)
    (seed-quality-rating uint)
    (grower-notes (string-ascii 300))
    (would-recommend bool))
    (let (
        (distribution (unwrap! (map-get? seed-distributions { distribution-id: distribution-id }) err-request-not-found))
        (member (unwrap! (map-get? community-members { member-address: tx-sender }) err-member-not-found))
        (current-time u1000013)
    )
        (asserts! (is-eq tx-sender (get to-member distribution)) err-unauthorized)
        (asserts! (<= germination-rate u100) err-invalid-parameters)
        (asserts! (<= seed-quality-rating u100) err-invalid-parameters)
        
        (map-set growing-results
            { distribution-id: distribution-id }
            {
                grower: tx-sender,
                planted-date: planted-date,
                germination-rate: germination-rate,
                harvest-date: (if harvest-success (some current-time) none),
                harvest-success: harvest-success,
                yield-amount: yield-amount,
                seed-quality-rating: seed-quality-rating,
                grower-notes: grower-notes,
                would-recommend: would-recommend,
                reported-date: current-time
            }
        )
        
        ;; Update member success/failure counts
        (map-set community-members
            { member-address: tx-sender }
            (merge member {
                successful-grows: (if harvest-success 
                                   (+ (get successful-grows member) u1)
                                   (get successful-grows member)),
                failed-grows: (if harvest-success
                               (get failed-grows member)
                               (+ (get failed-grows member) u1))
            })
        )
        
        ;; Mark distribution as completed
        (map-set seed-distributions
            { distribution-id: distribution-id }
            (merge distribution { completed: true })
        )
        
        (ok true)
    )
)

;; Update member inventory
(define-public (update-inventory
    (variety-id uint)
    (available-quantity uint)
    (harvest-year uint)
    (storage-conditions (string-ascii 100))
    (viability-tested bool))
    (let (
        (member (unwrap! (map-get? community-members { member-address: tx-sender }) err-member-not-found))
        (current-time u1000014)
    )
        (asserts! (get active member) err-unauthorized)
        
        (map-set member-inventory
            { member: tx-sender, variety-id: variety-id }
            {
                available-quantity: available-quantity,
                reserved-quantity: u0,
                harvest-year: harvest-year,
                storage-conditions: storage-conditions,
                viability-tested: viability-tested,
                last-updated: current-time
            }
        )
        (ok true)
    )
)

;; Rate a member after a transaction
(define-public (rate-member
    (rated-member principal)
    (distribution-id uint)
    (reliability-rating uint)
    (seed-quality-rating uint)
    (communication-rating uint)
    (feedback-notes (string-ascii 200)))
    (let (
        (distribution (unwrap! (map-get? seed-distributions { distribution-id: distribution-id }) err-request-not-found))
        (current-time u1000015)
        (overall-rating (/ (+ reliability-rating seed-quality-rating communication-rating) u3))
    )
        (asserts! (or (is-eq tx-sender (get from-member distribution)) 
                     (is-eq tx-sender (get to-member distribution))) err-unauthorized)
        (asserts! (<= reliability-rating u100) err-invalid-parameters)
        (asserts! (<= seed-quality-rating u100) err-invalid-parameters)
        (asserts! (<= communication-rating u100) err-invalid-parameters)
        
        (map-set member-ratings
            { rater: tx-sender, rated-member: rated-member, distribution-id: distribution-id }
            {
                reliability-rating: reliability-rating,
                seed-quality-rating: seed-quality-rating,
                communication-rating: communication-rating,
                overall-rating: overall-rating,
                feedback-notes: feedback-notes,
                rating-date: current-time
            }
        )
        (ok true)
    )
)

;; Admin function to verify member
(define-public (verify-member (member-address principal))
    (let (
        (member (unwrap! (map-get? community-members { member-address: member-address }) err-member-not-found))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set community-members
            { member-address: member-address }
            (merge member { verified: true })
        )
        (ok true)
    )
)

;; read only functions

;; Get member information
(define-read-only (get-member (member-address principal))
    (map-get? community-members { member-address: member-address })
)

;; Get sharing request details
(define-read-only (get-request (request-id uint))
    (map-get? sharing-requests { request-id: request-id })
)

;; Get distribution details
(define-read-only (get-distribution (distribution-id uint))
    (map-get? seed-distributions { distribution-id: distribution-id })
)

;; Get growing results
(define-read-only (get-growing-results (distribution-id uint))
    (map-get? growing-results { distribution-id: distribution-id })
)

;; Get member inventory for specific variety
(define-read-only (get-member-inventory (member principal) (variety-id uint))
    (map-get? member-inventory { member: member, variety-id: variety-id })
)

;; Get total member count
(define-read-only (get-member-count)
    (var-get member-counter)
)

;; Get total request count
(define-read-only (get-request-count)
    (var-get request-counter)
)

;; Check if sharing is active
(define-read-only (is-sharing-active)
    (var-get sharing-active)
)

;; Calculate member success rate
(define-read-only (get-member-success-rate (member-address principal))
    (match (map-get? community-members { member-address: member-address })
        member 
        (let (
            (total-attempts (+ (get successful-grows member) (get failed-grows member)))
        )
            (if (> total-attempts u0)
                (/ (* (get successful-grows member) u100) total-attempts)
                u0
            )
        )
        u0
    )
)

;; private functions

;; Calculate reputation score based on activities
(define-private (calculate-reputation (member-address principal))
    (match (map-get? community-members { member-address: member-address })
        member
        (let (
            (base-score u100)
            (share-bonus (* (get total-shares member) u5))
            (success-bonus (* (get successful-grows member) u10))
            (failure-penalty (* (get failed-grows member) u5))
        )
            (+ (+ base-score share-bonus) (+ success-bonus (- u0 failure-penalty)))
        )
        u0
    )
)
