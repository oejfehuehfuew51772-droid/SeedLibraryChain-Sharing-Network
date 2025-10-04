;; title: seed-variety-registry
;; version: 1.0.0
;; summary: Catalog community seed library varieties with growing conditions and genetic diversity information
;; description: A comprehensive registry system for managing seed varieties, their characteristics, 
;;              growing conditions, and genetic diversity tracking in the community seed library network.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-variety-not-found (err u101))
(define-constant err-variety-already-exists (err u102))
(define-constant err-invalid-parameters (err u103))
(define-constant err-unauthorized (err u104))

;; data vars
(define-data-var variety-counter uint u0)
(define-data-var registry-active bool true)

;; data maps
;; Main variety registry with comprehensive information
(define-map variety-registry
    { variety-id: uint }
    {
        name: (string-ascii 100),
        scientific-name: (string-ascii 150),
        variety-type: (string-ascii 50),
        origin-location: (string-ascii 100),
        contributor: principal,
        registration-date: uint,
        seed-source: (string-ascii 200),
        genetic-lineage: (string-ascii 300),
        is-heirloom: bool,
        is-open-pollinated: bool,
        maturity-days: uint,
        verified: bool,
        active: bool
    }
)

;; Growing conditions and requirements
(define-map variety-conditions
    { variety-id: uint }
    {
        hardiness-zone-min: uint,
        hardiness-zone-max: uint,
        soil-ph-min: uint,
        soil-ph-max: uint,
        water-requirements: (string-ascii 50),
        sunlight-needs: (string-ascii 50),
        companion-plants: (string-ascii 200),
        pest-resistance: (string-ascii 200),
        disease-resistance: (string-ascii 200),
        special-care: (string-ascii 300)
    }
)

;; Performance tracking and analytics
(define-map variety-performance
    { variety-id: uint }
    {
        total-plantings: uint,
        successful-harvests: uint,
        average-yield: uint,
        success-rate: uint,
        community-rating: uint,
        last-update: uint,
        notes-count: uint
    }
)

;; Seasonal planting calendar
(define-map seasonal-calendar
    { variety-id: uint, season: (string-ascii 20) }
    {
        plant-start: uint,
        plant-end: uint,
        harvest-start: uint,
        harvest-end: uint,
        recommended: bool
    }
)

;; Contributor authorization and roles
(define-map authorized-contributors
    { contributor: principal }
    {
        role: (string-ascii 50),
        authorized-by: principal,
        authorized-date: uint,
        permissions: uint,
        active: bool
    }
)

;; public functions

;; Register a new seed variety in the registry
(define-public (register-variety
    (name (string-ascii 100))
    (scientific-name (string-ascii 150))
    (variety-type (string-ascii 50))
    (origin-location (string-ascii 100))
    (seed-source (string-ascii 200))
    (genetic-lineage (string-ascii 300))
    (is-heirloom bool)
    (is-open-pollinated bool)
    (maturity-days uint))
    (let (
        (variety-id (+ (var-get variety-counter) u1))
        (current-time u1000008)
    )
        (asserts! (var-get registry-active) err-unauthorized)
        (asserts! (> (len name) u0) err-invalid-parameters)
        (asserts! (> (len variety-type) u0) err-invalid-parameters)
        (asserts! (> maturity-days u0) err-invalid-parameters)
        
        (map-set variety-registry
            { variety-id: variety-id }
            {
                name: name,
                scientific-name: scientific-name,
                variety-type: variety-type,
                origin-location: origin-location,
                contributor: tx-sender,
                registration-date: current-time,
                seed-source: seed-source,
                genetic-lineage: genetic-lineage,
                is-heirloom: is-heirloom,
                is-open-pollinated: is-open-pollinated,
                maturity-days: maturity-days,
                verified: false,
                active: true
            }
        )
        
        ;; Initialize performance tracking
        (map-set variety-performance
            { variety-id: variety-id }
            {
                total-plantings: u0,
                successful-harvests: u0,
                average-yield: u0,
                success-rate: u0,
                community-rating: u0,
                last-update: current-time,
                notes-count: u0
            }
        )
        
        (var-set variety-counter variety-id)
        (ok variety-id)
    )
)

;; Set growing conditions for a variety
(define-public (set-growing-conditions
    (variety-id uint)
    (hardiness-zone-min uint)
    (hardiness-zone-max uint)
    (soil-ph-min uint)
    (soil-ph-max uint)
    (water-requirements (string-ascii 50))
    (sunlight-needs (string-ascii 50))
    (companion-plants (string-ascii 200))
    (pest-resistance (string-ascii 200))
    (disease-resistance (string-ascii 200))
    (special-care (string-ascii 300)))
    (let (
        (variety (unwrap! (map-get? variety-registry { variety-id: variety-id }) err-variety-not-found))
    )
        (asserts! (or (is-eq tx-sender (get contributor variety)) (is-eq tx-sender contract-owner)) err-unauthorized)
        (asserts! (and (>= hardiness-zone-max hardiness-zone-min) (> hardiness-zone-max u0)) err-invalid-parameters)
        (asserts! (and (>= soil-ph-max soil-ph-min) (> soil-ph-max u0)) err-invalid-parameters)
        
        (map-set variety-conditions
            { variety-id: variety-id }
            {
                hardiness-zone-min: hardiness-zone-min,
                hardiness-zone-max: hardiness-zone-max,
                soil-ph-min: soil-ph-min,
                soil-ph-max: soil-ph-max,
                water-requirements: water-requirements,
                sunlight-needs: sunlight-needs,
                companion-plants: companion-plants,
                pest-resistance: pest-resistance,
                disease-resistance: disease-resistance,
                special-care: special-care
            }
        )
        (ok true)
    )
)

;; Update performance metrics for a variety
(define-public (update-performance
    (variety-id uint)
    (successful-harvest bool)
    (yield-amount uint)
    (rating uint))
    (let (
        (variety (unwrap! (map-get? variety-registry { variety-id: variety-id }) err-variety-not-found))
        (current-performance (unwrap! (map-get? variety-performance { variety-id: variety-id }) err-variety-not-found))
        (current-time u1000009)
        (new-total-plantings (+ (get total-plantings current-performance) u1))
        (new-successful-harvests (if successful-harvest 
                                   (+ (get successful-harvests current-performance) u1)
                                   (get successful-harvests current-performance)))
        (new-success-rate (if (> new-total-plantings u0)
                           (/ (* new-successful-harvests u100) new-total-plantings)
                           u0))
        (current-total-yield (* (get average-yield current-performance) (get total-plantings current-performance)))
        (new-total-yield (+ current-total-yield yield-amount))
        (new-average-yield (if (> new-total-plantings u0)
                            (/ new-total-yield new-total-plantings)
                            u0))
    )
        (asserts! (get active variety) err-variety-not-found)
        (asserts! (<= rating u100) err-invalid-parameters)
        
        (map-set variety-performance
            { variety-id: variety-id }
            {
                total-plantings: new-total-plantings,
                successful-harvests: new-successful-harvests,
                average-yield: new-average-yield,
                success-rate: new-success-rate,
                community-rating: rating,
                last-update: current-time,
                notes-count: (get notes-count current-performance)
            }
        )
        (ok true)
    )
)

;; Verify a variety (admin function)
(define-public (verify-variety (variety-id uint))
    (let (
        (variety (unwrap! (map-get? variety-registry { variety-id: variety-id }) err-variety-not-found))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set variety-registry
            { variety-id: variety-id }
            (merge variety { verified: true })
        )
        (ok true)
    )
)

;; Toggle registry active status
(define-public (toggle-registry (active bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set registry-active active)
        (ok active)
    )
)

;; read only functions

;; Get variety information by ID
(define-read-only (get-variety (variety-id uint))
    (map-get? variety-registry { variety-id: variety-id })
)

;; Get growing conditions for a variety
(define-read-only (get-growing-conditions (variety-id uint))
    (map-get? variety-conditions { variety-id: variety-id })
)

;; Get performance metrics for a variety
(define-read-only (get-variety-performance (variety-id uint))
    (map-get? variety-performance { variety-id: variety-id })
)

;; Get seasonal calendar for a variety and season
(define-read-only (get-seasonal-info (variety-id uint) (season (string-ascii 20)))
    (map-get? seasonal-calendar { variety-id: variety-id, season: season })
)

;; Get total number of varieties in registry
(define-read-only (get-variety-count)
    (var-get variety-counter)
)

;; Check if registry is active
(define-read-only (is-registry-active)
    (var-get registry-active)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    contract-owner
)

;; Check if a variety is verified
(define-read-only (is-variety-verified (variety-id uint))
    (match (map-get? variety-registry { variety-id: variety-id })
        variety (get verified variety)
        false
    )
)

;; Get varieties by type (simplified check for demonstration)
(define-read-only (is-variety-type (variety-id uint) (target-type (string-ascii 50)))
    (match (map-get? variety-registry { variety-id: variety-id })
        variety (is-eq (get variety-type variety) target-type)
        false
    )
)

;; private functions

;; Validate variety parameters (helper function)
(define-private (is-valid-variety-params
    (name (string-ascii 100))
    (variety-type (string-ascii 50))
    (maturity-days uint))
    (and
        (> (len name) u0)
        (> (len variety-type) u0)
        (> maturity-days u0)
        (<= maturity-days u365)
    )
)
