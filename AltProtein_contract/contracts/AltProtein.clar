;; title: AltProtein
;; version: 1.0.0
;; summary: Alternative protein index tracking insect farming, cricket flour production, and novel protein source adoption
;; description: A smart contract for tracking and managing alternative protein sources including insect farms,
;;              cricket flour producers, and novel protein adoption metrics on the Stacks blockchain.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-PARAMS (err u103))
(define-constant ERR-UNAUTHORIZED (err u104))

;; Protein source types
(define-constant PROTEIN-TYPE-CRICKET u1)
(define-constant PROTEIN-TYPE-MEALWORM u2)
(define-constant PROTEIN-TYPE-BLACK-SOLDIER-FLY u3)
(define-constant PROTEIN-TYPE-OTHER-INSECT u4)
(define-constant PROTEIN-TYPE-ALGAE u5)
(define-constant PROTEIN-TYPE-FUNGI u6)

;; data vars
;;
(define-data-var next-producer-id uint u1)
(define-data-var next-batch-id uint u1)
(define-data-var total-production-kg uint u0)
(define-data-var contract-paused bool false)

;; data maps
;;

;; Producer registry - tracks insect farms and protein producers
(define-map producers
    { producer-id: uint }
    {
        owner: principal,
        name: (string-ascii 100),
        location: (string-ascii 100),
        protein-type: uint,
        certification-level: uint,
        total-produced-kg: uint,
        is-active: bool,
        registration-block: uint
    }
)

;; Producer lookup by owner
(define-map producer-by-owner
    { owner: principal }
    { producer-id: uint }
)

;; Production batches - tracks individual production runs
(define-map production-batches
    { batch-id: uint }
    {
        producer-id: uint,
        protein-type: uint,
        quantity-kg: uint,
        production-date: uint,
        quality-score: uint,
        certification-hash: (optional (buff 32)),
        is-verified: bool
    }
)

;; Adoption metrics - tracks adoption by consumers/retailers
(define-map adoption-metrics
    { metric-period: uint }
    {
        total-consumers: uint,
        total-retailers: uint,
        total-volume-kg: uint,
        average-price-per-kg: uint,
        updated-block: uint
    }
)

;; Consumer adoption tracking
(define-map consumer-adoption
    { consumer: principal }
    {
        first-purchase-block: uint,
        total-purchased-kg: uint,
        favorite-protein-type: uint,
        is-active: bool
    }
)

;; Protein type statistics
(define-map protein-type-stats
    { protein-type: uint }
    {
        total-producers: uint,
        total-production-kg: uint,
        average-quality-score: uint,
        last-updated-block: uint
    }
)

;; public functions
;;

;; Register a new protein producer
(define-public (register-producer
    (name (string-ascii 100))
    (location (string-ascii 100))
    (protein-type uint)
    (certification-level uint))
    (let
        (
            (producer-id (var-get next-producer-id))
            (caller tx-sender)
        )
        ;; Check if producer already exists
        (asserts! (is-none (map-get? producer-by-owner { owner: caller })) ERR-ALREADY-EXISTS)
        ;; Validate protein type
        (asserts! (and (>= protein-type u1) (<= protein-type u6)) ERR-INVALID-PARAMS)
        ;; Validate certification level (0-5)
        (asserts! (<= certification-level u5) ERR-INVALID-PARAMS)

        ;; Register producer
        (map-set producers
            { producer-id: producer-id }
            {
                owner: caller,
                name: name,
                location: location,
                protein-type: protein-type,
                certification-level: certification-level,
                total-produced-kg: u0,
                is-active: true,
                registration-block: stacks-block-height
            }
        )

        ;; Create owner lookup
        (map-set producer-by-owner
            { owner: caller }
            { producer-id: producer-id }
        )

        ;; Update protein type stats
        (update-protein-type-stats protein-type u1 u0 u0)

        ;; Increment producer ID
        (var-set next-producer-id (+ producer-id u1))

        (ok producer-id)
    )
)

;; Record a production batch
(define-public (record-production-batch
    (quantity-kg uint)
    (quality-score uint)
    (certification-hash (optional (buff 32))))
    (let
        (
            (batch-id (var-get next-batch-id))
            (caller tx-sender)
            (producer-lookup (map-get? producer-by-owner { owner: caller }))
        )
        ;; Check if caller is a registered producer
        (asserts! (is-some producer-lookup) ERR-UNAUTHORIZED)
        ;; Validate quality score (0-100)
        (asserts! (<= quality-score u100) ERR-INVALID-PARAMS)
        ;; Validate quantity
        (asserts! (> quantity-kg u0) ERR-INVALID-PARAMS)

        (let
            (
                (producer-id (get producer-id (unwrap-panic producer-lookup)))
                (producer-data (unwrap-panic (map-get? producers { producer-id: producer-id })))
                (protein-type (get protein-type producer-data))
            )
            ;; Check if producer is active
            (asserts! (get is-active producer-data) ERR-UNAUTHORIZED)

            ;; Record batch
            (map-set production-batches
                { batch-id: batch-id }
                {
                    producer-id: producer-id,
                    protein-type: protein-type,
                    quantity-kg: quantity-kg,
                    production-date: stacks-block-height,
                    quality-score: quality-score,
                    certification-hash: certification-hash,
                    is-verified: false
                }
            )

            ;; Update producer's total production
            (map-set producers
                { producer-id: producer-id }
                (merge producer-data { total-produced-kg: (+ (get total-produced-kg producer-data) quantity-kg) })
            )

            ;; Update global production total
            (var-set total-production-kg (+ (var-get total-production-kg) quantity-kg))

            ;; Update protein type stats
            (update-protein-type-stats protein-type u0 quantity-kg quality-score)

            ;; Increment batch ID
            (var-set next-batch-id (+ batch-id u1))

            (ok batch-id)
        )
    )
)

;; Verify a production batch (only contract owner can verify)
(define-public (verify-batch (batch-id uint))
    (let
        (
            (batch-data (map-get? production-batches { batch-id: batch-id }))
        )
        ;; Only contract owner can verify
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        ;; Check if batch exists
        (asserts! (is-some batch-data) ERR-NOT-FOUND)

        ;; Update batch verification status
        (map-set production-batches
            { batch-id: batch-id }
            (merge (unwrap-panic batch-data) { is-verified: true })
        )

        (ok true)
    )
)

;; Record consumer adoption
(define-public (record-consumer-purchase
    (quantity-kg uint)
    (protein-type uint))
    (let
        (
            (caller tx-sender)
            (existing-adoption (map-get? consumer-adoption { consumer: caller }))
        )
        ;; Validate inputs
        (asserts! (> quantity-kg u0) ERR-INVALID-PARAMS)
        (asserts! (and (>= protein-type u1) (<= protein-type u6)) ERR-INVALID-PARAMS)

        (match existing-adoption
            existing-data
            ;; Update existing consumer
            (map-set consumer-adoption
                { consumer: caller }
                (merge existing-data {
                    total-purchased-kg: (+ (get total-purchased-kg existing-data) quantity-kg),
                    favorite-protein-type: protein-type
                })
            )
            ;; Register new consumer
            (map-set consumer-adoption
                { consumer: caller }
                {
                    first-purchase-block: stacks-block-height,
                    total-purchased-kg: quantity-kg,
                    favorite-protein-type: protein-type,
                    is-active: true
                }
            )
        )

        (ok true)
    )
)

;; Update adoption metrics for a period (only contract owner)
(define-public (update-adoption-metrics
    (period uint)
    (total-consumers uint)
    (total-retailers uint)
    (total-volume-kg uint)
    (average-price uint))
    (begin
        ;; Only contract owner can update metrics
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)

        (map-set adoption-metrics
            { metric-period: period }
            {
                total-consumers: total-consumers,
                total-retailers: total-retailers,
                total-volume-kg: total-volume-kg,
                average-price-per-kg: average-price,
                updated-block: stacks-block-height
            }
        )

        (ok true)
    )
)

;; Update producer information
(define-public (update-producer-info
    (name (string-ascii 100))
    (location (string-ascii 100))
    (certification-level uint))
    (let
        (
            (caller tx-sender)
            (producer-lookup (map-get? producer-by-owner { owner: caller }))
        )
        ;; Check if caller is a registered producer
        (asserts! (is-some producer-lookup) ERR-UNAUTHORIZED)
        ;; Validate certification level
        (asserts! (<= certification-level u5) ERR-INVALID-PARAMS)

        (let
            (
                (producer-id (get producer-id (unwrap-panic producer-lookup)))
                (producer-data (unwrap-panic (map-get? producers { producer-id: producer-id })))
            )
            ;; Update producer info
            (map-set producers
                { producer-id: producer-id }
                (merge producer-data {
                    name: name,
                    location: location,
                    certification-level: certification-level
                })
            )

            (ok true)
        )
    )
)

;; Toggle producer active status
(define-public (toggle-producer-status (producer-id uint))
    (let
        (
            (producer-data (map-get? producers { producer-id: producer-id }))
        )
        ;; Check if producer exists
        (asserts! (is-some producer-data) ERR-NOT-FOUND)

        (let
            (
                (data (unwrap-panic producer-data))
            )
            ;; Only producer owner or contract owner can toggle
            (asserts! (or (is-eq tx-sender (get owner data)) (is-eq tx-sender CONTRACT-OWNER)) ERR-UNAUTHORIZED)

            ;; Toggle status
            (map-set producers
                { producer-id: producer-id }
                (merge data { is-active: (not (get is-active data)) })
            )

            (ok true)
        )
    )
)

;; Pause/unpause contract (owner only)
(define-public (set-contract-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (var-set contract-paused paused)
        (ok true)
    )
)

;; read only functions
;;

;; Get producer information
(define-read-only (get-producer (producer-id uint))
    (ok (map-get? producers { producer-id: producer-id }))
)

;; Get producer by owner address
(define-read-only (get-producer-by-owner (owner principal))
    (match (map-get? producer-by-owner { owner: owner })
        lookup (ok (map-get? producers { producer-id: (get producer-id lookup) }))
        (ok none)
    )
)

;; Get production batch information
(define-read-only (get-batch (batch-id uint))
    (ok (map-get? production-batches { batch-id: batch-id }))
)

;; Get consumer adoption data
(define-read-only (get-consumer-adoption (consumer principal))
    (ok (map-get? consumer-adoption { consumer: consumer }))
)

;; Get adoption metrics for a period
(define-read-only (get-adoption-metrics (period uint))
    (ok (map-get? adoption-metrics { metric-period: period }))
)

;; Get protein type statistics
(define-read-only (get-protein-type-stats (protein-type uint))
    (ok (map-get? protein-type-stats { protein-type: protein-type }))
)

;; Get total production across all producers
(define-read-only (get-total-production)
    (ok (var-get total-production-kg))
)

;; Get next producer ID
(define-read-only (get-next-producer-id)
    (ok (var-get next-producer-id))
)

;; Get next batch ID
(define-read-only (get-next-batch-id)
    (ok (var-get next-batch-id))
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
    (ok (var-get contract-paused))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok CONTRACT-OWNER)
)

;; private functions
;;

;; Update protein type statistics
(define-private (update-protein-type-stats
    (protein-type uint)
    (producer-increment uint)
    (production-increment uint)
    (quality-score uint))
    (let
        (
            (existing-stats (map-get? protein-type-stats { protein-type: protein-type }))
        )
        (match existing-stats
            stats
            ;; Update existing stats
            (let
                (
                    (new-total-production (+ (get total-production-kg stats) production-increment))
                    (new-total-producers (+ (get total-producers stats) producer-increment))
                    (current-avg (get average-quality-score stats))
                    ;; Simple running average calculation
                    (new-avg (if (and (> quality-score u0) (> new-total-production u0))
                        (/ (+ (* current-avg (get total-production-kg stats)) (* quality-score production-increment))
                           new-total-production)
                        current-avg))
                )
                (map-set protein-type-stats
                    { protein-type: protein-type }
                    {
                        total-producers: new-total-producers,
                        total-production-kg: new-total-production,
                        average-quality-score: new-avg,
                        last-updated-block: stacks-block-height
                    }
                )
            )
            ;; Create new stats entry
            (map-set protein-type-stats
                { protein-type: protein-type }
                {
                    total-producers: producer-increment,
                    total-production-kg: production-increment,
                    average-quality-score: quality-score,
                    last-updated-block: stacks-block-height
                }
            )
        )
        true
    )
)
