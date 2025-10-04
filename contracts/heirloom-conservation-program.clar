;; title: heirloom-conservation-program
;; version: 1.0.0
;; summary: Preserve heirloom and heritage seed varieties through community conservation efforts
;; description: A comprehensive conservation system for maintaining heritage varieties through stewardship,
;;              seed multiplication, and community-driven preservation milestones tracking.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u300))
(define-constant err-variety-not-found (err u301))
(define-constant err-steward-not-found (err u302))
(define-constant err-invalid-parameters (err u303))
(define-constant err-unauthorized (err u304))
(define-constant err-already-assigned (err u305))
(define-constant err-not-enough-experience (err u306))
(define-constant err-variety-already-exists (err u307))

;; Conservation status levels
(define-constant status-at-risk u0)
(define-constant status-vulnerable u1)
(define-constant status-stable u2)
(define-constant status-secure u3)
(define-constant status-extinct u4)

;; Steward experience levels
(define-constant experience-novice u0)
(define-constant experience-intermediate u1)
(define-constant experience-advanced u2)
(define-constant experience-expert u3)

;; data vars
(define-data-var heritage-counter uint u0)
(define-data-var steward-counter uint u0)
(define-data-var conservation-active bool true)
(define-data-var min-steward-experience uint u1)

;; data maps
;; Heritage variety registry
(define-map heritage-varieties
    { heritage-id: uint }
    {
        variety-name: (string-ascii 100),
        scientific-name: (string-ascii 150),
        variety-origin: (string-ascii 100),
        heritage-year: uint,
        cultural-significance: (string-ascii 300),
        conservation-status: uint,
        primary-steward: (optional principal),
        backup-stewards: (list 5 principal),
        registration-date: uint,
        last-multiplication: uint,
        total-seeds-preserved: uint,
        genetic-notes: (string-ascii 500),
        is-endangered: bool,
        active: bool
    }
)

;; Steward profiles and qualifications
(define-map conservation-stewards
    { steward-address: principal }
    {
        steward-id: uint,
        display-name: (string-ascii 100),
        experience-level: uint,
        specializations: (string-ascii 200),
        years-experience: uint,
        varieties-stewarded: uint,
        successful-multiplications: uint,
        conservation-points: uint,
        certification-date: uint,
        mentor: (optional principal),
        active: bool,
        verified: bool
    }
)

;; Seed multiplication records
(define-map multiplication-records
    { record-id: uint }
    {
        heritage-id: uint,
        steward: principal,
        multiplication-date: uint,
        seeds-planted: uint,
        seeds-harvested: uint,
        multiplication-ratio: uint,
        quality-grade: uint,
        storage-location: (string-ascii 100),
        viability-test-date: (optional uint),
        viability-rate: uint,
        notes: (string-ascii 300),
        verified: bool
    }
)

;; Conservation milestones and achievements
(define-map conservation-milestones
    { heritage-id: uint, milestone-type: (string-ascii 50) }
    {
        milestone-name: (string-ascii 100),
        target-value: uint,
        current-value: uint,
        achieved: bool,
        achievement-date: (optional uint),
        reward-points: uint,
        contributors: (list 10 principal)
    }
)

;; Steward assignments and responsibilities
(define-map steward-assignments
    { steward: principal, heritage-id: uint }
    {
        assignment-date: uint,
        role: (string-ascii 50),
        responsibilities: (string-ascii 300),
        commitment-period: uint,
        performance-score: uint,
        last-activity: uint,
        status: (string-ascii 20)
    }
)

;; Community education and knowledge sharing
(define-map educational-content
    { content-id: uint }
    {
        heritage-id: uint,
        author: principal,
        title: (string-ascii 150),
        content-type: (string-ascii 50),
        growing-guide: (string-ascii 1000),
        historical-context: (string-ascii 500),
        creation-date: uint,
        views: uint,
        helpful-votes: uint
    }
)

;; Genetic diversity tracking
(define-map genetic-diversity
    { heritage-id: uint }
    {
        genetic-markers: (string-ascii 200),
        diversity-index: uint,
        population-size: uint,
        inbreeding-coefficient: uint,
        last-assessment: uint,
        assessment-notes: (string-ascii 300),
        requires-outcrossing: bool
    }
)

;; public functions

;; Register a new heritage variety for conservation
(define-public (register-heritage-variety
    (variety-name (string-ascii 100))
    (scientific-name (string-ascii 150))
    (variety-origin (string-ascii 100))
    (heritage-year uint)
    (cultural-significance (string-ascii 300))
    (genetic-notes (string-ascii 500))
    (is-endangered bool))
    (let (
        (heritage-id (+ (var-get heritage-counter) u1))
        (current-time u1000016)
    )
        (asserts! (var-get conservation-active) err-unauthorized)
        (asserts! (> (len variety-name) u0) err-invalid-parameters)
        (asserts! (> heritage-year u1800) err-invalid-parameters)
        
        (map-set heritage-varieties
            { heritage-id: heritage-id }
            {
                variety-name: variety-name,
                scientific-name: scientific-name,
                variety-origin: variety-origin,
                heritage-year: heritage-year,
                cultural-significance: cultural-significance,
                conservation-status: (if is-endangered status-at-risk status-vulnerable),
                primary-steward: none,
                backup-stewards: (list),
                registration-date: current-time,
                last-multiplication: u0,
                total-seeds-preserved: u0,
                genetic-notes: genetic-notes,
                is-endangered: is-endangered,
                active: true
            }
        )
        
        ;; Initialize genetic diversity tracking
        (map-set genetic-diversity
            { heritage-id: heritage-id }
            {
                genetic-markers: "",
                diversity-index: u0,
                population-size: u0,
                inbreeding-coefficient: u0,
                last-assessment: u0,
                assessment-notes: "",
                requires-outcrossing: false
            }
        )
        
        (var-set heritage-counter heritage-id)
        (ok heritage-id)
    )
)

;; Register as a conservation steward
(define-public (register-steward
    (display-name (string-ascii 100))
    (specializations (string-ascii 200))
    (years-experience uint))
    (let (
        (steward-id (+ (var-get steward-counter) u1))
        (current-time u1000017)
        (experience-level (calculate-experience-level years-experience))
    )
        (asserts! (> (len display-name) u0) err-invalid-parameters)
        (asserts! (is-none (map-get? conservation-stewards { steward-address: tx-sender })) err-already-assigned)
        
        (map-set conservation-stewards
            { steward-address: tx-sender }
            {
                steward-id: steward-id,
                display-name: display-name,
                experience-level: experience-level,
                specializations: specializations,
                years-experience: years-experience,
                varieties-stewarded: u0,
                successful-multiplications: u0,
                conservation-points: u0,
                certification-date: current-time,
                mentor: none,
                active: true,
                verified: false
            }
        )
        
        (var-set steward-counter steward-id)
        (ok steward-id)
    )
)

;; Assign steward to heritage variety
(define-public (assign-steward
    (heritage-id uint)
    (steward-address principal)
    (role (string-ascii 50))
    (responsibilities (string-ascii 300))
    (commitment-period uint))
    (let (
        (heritage (unwrap! (map-get? heritage-varieties { heritage-id: heritage-id }) err-variety-not-found))
        (steward (unwrap! (map-get? conservation-stewards { steward-address: steward-address }) err-steward-not-found))
        (current-time u1000018)
    )
        (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender steward-address)) err-unauthorized)
        (asserts! (get active heritage) err-variety-not-found)
        (asserts! (get active steward) err-steward-not-found)
        (asserts! (>= (get experience-level steward) (var-get min-steward-experience)) err-not-enough-experience)
        
        ;; Update heritage variety with primary steward if none assigned
        (if (is-none (get primary-steward heritage))
            (map-set heritage-varieties
                { heritage-id: heritage-id }
                (merge heritage { primary-steward: (some steward-address) })
            )
            true
        )
        
        ;; Create steward assignment
        (map-set steward-assignments
            { steward: steward-address, heritage-id: heritage-id }
            {
                assignment-date: current-time,
                role: role,
                responsibilities: responsibilities,
                commitment-period: commitment-period,
                performance-score: u100,
                last-activity: current-time,
                status: "active"
            }
        )
        
        ;; Update steward variety count
        (map-set conservation-stewards
            { steward-address: steward-address }
            (merge steward { varieties-stewarded: (+ (get varieties-stewarded steward) u1) })
        )
        
        (ok true)
    )
)

;; Record seed multiplication activity
(define-public (record-multiplication
    (heritage-id uint)
    (seeds-planted uint)
    (seeds-harvested uint)
    (quality-grade uint)
    (storage-location (string-ascii 100))
    (viability-rate uint)
    (notes (string-ascii 300)))
    (let (
        (heritage (unwrap! (map-get? heritage-varieties { heritage-id: heritage-id }) err-variety-not-found))
        (steward (unwrap! (map-get? conservation-stewards { steward-address: tx-sender }) err-steward-not-found))
        (current-time u1000019)
        (record-id (+ heritage-id (* current-time u1000))) ;; Simple ID generation
        (multiplication-ratio (if (> seeds-planted u0) (/ seeds-harvested seeds-planted) u0))
    )
        (asserts! (get active steward) err-unauthorized)
        (asserts! (> seeds-planted u0) err-invalid-parameters)
        (asserts! (<= quality-grade u100) err-invalid-parameters)
        (asserts! (<= viability-rate u100) err-invalid-parameters)
        
        (map-set multiplication-records
            { record-id: record-id }
            {
                heritage-id: heritage-id,
                steward: tx-sender,
                multiplication-date: current-time,
                seeds-planted: seeds-planted,
                seeds-harvested: seeds-harvested,
                multiplication-ratio: multiplication-ratio,
                quality-grade: quality-grade,
                storage-location: storage-location,
                viability-test-date: none,
                viability-rate: viability-rate,
                notes: notes,
                verified: false
            }
        )
        
        ;; Update heritage variety totals
        (map-set heritage-varieties
            { heritage-id: heritage-id }
            (merge heritage {
                last-multiplication: current-time,
                total-seeds-preserved: (+ (get total-seeds-preserved heritage) seeds-harvested)
            })
        )
        
        ;; Update steward success count
        (map-set conservation-stewards
            { steward-address: tx-sender }
            (merge steward { 
                successful-multiplications: (+ (get successful-multiplications steward) u1),
                conservation-points: (+ (get conservation-points steward) (* multiplication-ratio u10))
            })
        )
        
        (ok record-id)
    )
)

;; Update conservation status
(define-public (update-conservation-status
    (heritage-id uint)
    (new-status uint)
    (assessment-notes (string-ascii 300)))
    (let (
        (heritage (unwrap! (map-get? heritage-varieties { heritage-id: heritage-id }) err-variety-not-found))
    )
        (asserts! (or (is-eq tx-sender contract-owner)
                     (is-eq (some tx-sender) (get primary-steward heritage))) err-unauthorized)
        (asserts! (<= new-status status-extinct) err-invalid-parameters)
        
        (map-set heritage-varieties
            { heritage-id: heritage-id }
            (merge heritage { conservation-status: new-status })
        )
        (ok true)
    )
)

;; Create educational content about heritage variety
(define-public (create-educational-content
    (heritage-id uint)
    (title (string-ascii 150))
    (content-type (string-ascii 50))
    (growing-guide (string-ascii 1000))
    (historical-context (string-ascii 500)))
    (let (
        (heritage (unwrap! (map-get? heritage-varieties { heritage-id: heritage-id }) err-variety-not-found))
        (steward (unwrap! (map-get? conservation-stewards { steward-address: tx-sender }) err-steward-not-found))
        (content-id (+ heritage-id u100))
        (current-time u1000020)
    )
        (asserts! (get active steward) err-unauthorized)
        (asserts! (> (len title) u0) err-invalid-parameters)
        
        (map-set educational-content
            { content-id: content-id }
            {
                heritage-id: heritage-id,
                author: tx-sender,
                title: title,
                content-type: content-type,
                growing-guide: growing-guide,
                historical-context: historical-context,
                creation-date: current-time,
                views: u0,
                helpful-votes: u0
            }
        )
        
        ;; Award conservation points for educational contribution
        (map-set conservation-stewards
            { steward-address: tx-sender }
            (merge steward { 
                conservation-points: (+ (get conservation-points steward) u25)
            })
        )
        
        (ok content-id)
    )
)

;; Verify steward (admin function)
(define-public (verify-steward (steward-address principal))
    (let (
        (steward (unwrap! (map-get? conservation-stewards { steward-address: steward-address }) err-steward-not-found))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set conservation-stewards
            { steward-address: steward-address }
            (merge steward { verified: true })
        )
        (ok true)
    )
)

;; read only functions

;; Get heritage variety information
(define-read-only (get-heritage-variety (heritage-id uint))
    (map-get? heritage-varieties { heritage-id: heritage-id })
)

;; Get steward information
(define-read-only (get-steward (steward-address principal))
    (map-get? conservation-stewards { steward-address: steward-address })
)

;; Get multiplication record
(define-read-only (get-multiplication-record (record-id uint))
    (map-get? multiplication-records { record-id: record-id })
)

;; Get steward assignment details
(define-read-only (get-steward-assignment (steward principal) (heritage-id uint))
    (map-get? steward-assignments { steward: steward, heritage-id: heritage-id })
)

;; Get educational content
(define-read-only (get-educational-content (content-id uint))
    (map-get? educational-content { content-id: content-id })
)

;; Get genetic diversity information
(define-read-only (get-genetic-diversity (heritage-id uint))
    (map-get? genetic-diversity { heritage-id: heritage-id })
)

;; Get total heritage varieties count
(define-read-only (get-heritage-count)
    (var-get heritage-counter)
)

;; Get total steward count
(define-read-only (get-steward-count)
    (var-get steward-counter)
)

;; Check conservation status
(define-read-only (get-conservation-status (heritage-id uint))
    (match (map-get? heritage-varieties { heritage-id: heritage-id })
        heritage (get conservation-status heritage)
        u999 ;; Error status
    )
)

;; Check if variety is endangered
(define-read-only (is-variety-endangered (heritage-id uint))
    (match (map-get? heritage-varieties { heritage-id: heritage-id })
        heritage (get is-endangered heritage)
        false
    )
)

;; Get steward performance score
(define-read-only (get-steward-performance (steward-address principal) (heritage-id uint))
    (match (map-get? steward-assignments { steward: steward-address, heritage-id: heritage-id })
        assignment (get performance-score assignment)
        u0
    )
)

;; private functions

;; Calculate experience level based on years
(define-private (calculate-experience-level (years uint))
    (if (<= years u2)
        experience-novice
        (if (<= years u5)
            experience-intermediate
            (if (<= years u10)
                experience-advanced
                experience-expert
            )
        )
    )
)

;; Calculate conservation priority score
(define-private (calculate-priority-score (heritage-id uint))
    (match (map-get? heritage-varieties { heritage-id: heritage-id })
        heritage
        (let (
            (age-factor (- u2025 (get heritage-year heritage))) ;; Older varieties get higher priority
            (endangerment-factor (if (get is-endangered heritage) u100 u0))
            (steward-factor (if (is-some (get primary-steward heritage)) u0 u50)) ;; Unassigned varieties get priority
        )
            (+ age-factor (+ endangerment-factor steward-factor))
        )
        u0
    )
)
