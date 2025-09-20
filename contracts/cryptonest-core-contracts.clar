;; CryptoNest-System

;; ------------------------------------------------------------
;; Error Constants and System Administrator Definition
;; ------------------------------------------------------------
(define-constant VAULT-ADMINISTRATOR tx-sender)
(define-constant ERR-UNAUTHORIZED-ACTION (err u306))
(define-constant ERR-INSUFFICIENT-PRIVILEGES (err u307))
(define-constant ERR-OPERATION-PROHIBITED (err u308))
(define-constant ERR-RESOURCE-MISSING (err u301))
(define-constant ERR-RECORD-EXISTS (err u302))
(define-constant ERR-INVALID-METADATA (err u303))
(define-constant ERR-PARAMETER-OUT-OF-BOUNDS (err u304))
(define-constant ERR-AUTHENTICATION-FAILED (err u305))

;; ------------------------------------------------------------
;; Global State Variables for System Counters
;; ------------------------------------------------------------
(define-data-var quantum-asset-sequence uint u0)
(define-data-var workspace-sequence-counter uint u0)

;; ------------------------------------------------------------
;; Data Structure Mappings for Asset Management
;; ------------------------------------------------------------

;; Primary asset storage with comprehensive metadata
(define-map quantum-asset-registry
    {asset-sequence: uint}
    {
        designation: (string-ascii 64),
        originator-name: (string-ascii 32),
        ownership-principal: principal,
        temporal-dimension: uint,
        genesis-timestamp: uint,
        category-label: (string-ascii 32),
        metadata-descriptors: (list 8 (string-ascii 24))
    }
)

;; Access authorization tracking system
(define-map asset-authorization-matrix
    {asset-sequence: uint, accessor-principal: principal}
    {access-enabled: bool}
)

;; Collaborative workspace configuration storage
(define-map workspace-configuration-registry
    {workspace-sequence: uint}
    {
        workspace-designation: (string-ascii 64),
        conceptual-overview: (string-ascii 256),
        founding-principal: principal,
        thematic-classification: (string-ascii 32),
        creation-timestamp: uint,
        modification-timestamp: uint,
        contained-asset-count: uint,
        collaboration-enabled: bool
    }
)

;; Workspace membership tracking system
(define-map workspace-membership-registry
    {workspace-sequence: uint, member-principal: principal}
    {
        membership-active: bool,
        enrollment-timestamp: uint,
        founder-status: bool
    }
)

;; Workspace asset association mapping
(define-map workspace-asset-associations
    {workspace-sequence: uint, asset-sequence: uint}
    {
        contributing-principal: principal,
        association-timestamp: uint
    }
)

;; Authorization audit trail storage
(define-map authorization-audit-ledger
    {asset-sequence: uint, authorizer-principal: principal, beneficiary-principal: principal}
    {
        authorization-timestamp: uint,
        revocation-timestamp: uint,
        current-status: bool
    }
)

;; User evaluation and rating system
(define-map asset-evaluation-registry
    {asset-sequence: uint, evaluator-principal: principal}
    {
        numerical-rating: uint,
        textual-commentary: (optional (string-ascii 256)),
        last-modification-timestamp: uint,
        initial-evaluation-timestamp: uint
    }
)

;; Aggregated evaluation metrics storage
(define-map evaluation-aggregation-metrics
    {asset-sequence: uint}
    {
        total-evaluation-count: uint,
        most-recent-evaluation-timestamp: uint
    }
)

;; Personal collection management system
(define-map curator-collection-counters
    {curator-principal: principal}
    {latest-collection-sequence: uint}
)

;; Personal collection metadata storage
(define-map personal-collection-registry
    {curator-principal: principal, collection-sequence: uint}
    {
        collection-title: (string-ascii 64),
        collection-summary: (string-ascii 128),
        establishment-timestamp: uint,
        last-update-timestamp: uint,
        total-asset-count: uint,
        public-visibility: bool
    }
)

;; Collection asset membership tracking
(define-map collection-asset-registry
    {collection-curator: principal, collection-sequence: uint, asset-sequence: uint}
    {
        insertion-timestamp: uint,
        sequential-position: uint
    }
)

;; ------------------------------------------------------------
;; Internal Utility Functions for Data Validation
;; ------------------------------------------------------------

;; Validates existence of asset in quantum registry
(define-private (validate-asset-existence (asset-seq uint))
    (is-some (map-get? quantum-asset-registry {asset-sequence: asset-seq}))
)

;; Confirms ownership privileges for specified asset
(define-private (confirm-ownership-privileges (asset-seq uint) (principal-address principal))
    (match (map-get? quantum-asset-registry {asset-sequence: asset-seq})
        asset-record (is-eq (get ownership-principal asset-record) principal-address)
        false
    )
)

;; Extracts temporal dimension value from asset record
(define-private (extract-temporal-dimension (asset-seq uint))
    (default-to u0 
        (get temporal-dimension 
            (map-get? quantum-asset-registry {asset-sequence: asset-seq})
        )
    )
)

;; Validates individual metadata descriptor format
(define-private (validate-descriptor-format (descriptor (string-ascii 24)))
    (and 
        (> (len descriptor) u0)
        (< (len descriptor) u25)
    )
)

;; Validates complete set of metadata descriptors
(define-private (validate-descriptor-set (descriptors (list 8 (string-ascii 24))))
    (and
        (> (len descriptors) u0)
        (<= (len descriptors) u8)
        (is-eq (len (filter validate-descriptor-format descriptors)) (len descriptors))
    )
)

;; Retrieves most recent collection sequence for curator
(define-private (fetch-recent-collection-sequence (curator-address principal))
    (get latest-collection-sequence (default-to {latest-collection-sequence: u0} 
        (map-get? curator-collection-counters {curator-principal: curator-address})))
)

;; Transforms asset sequence for batch processing operations
(define-private (transform-asset-sequence (asset-seq uint))
    {asset-sequence: asset-seq}
)

;; Processes workspace asset association during bulk operations
(define-private (process-workspace-association (asset-data {asset-sequence: uint}))
    (let
        ((target-asset-seq (get asset-sequence asset-data)))
        (and 
            (validate-asset-existence target-asset-seq)
            (map-insert workspace-asset-associations
                {workspace-sequence: (var-get workspace-sequence-counter), asset-sequence: target-asset-seq}
                {
                    contributing-principal: tx-sender,
                    association-timestamp: block-height
                }
            )
        )
    )
)

;; ------------------------------------------------------------
;; Core Public Interface Functions
;; ------------------------------------------------------------

;; Registers new digital asset in quantum registry
(define-public (register-quantum-asset 
        (asset-designation (string-ascii 64))
        (creator-identifier (string-ascii 32))
        (temporal-value uint)
        (category-classification (string-ascii 32))
        (descriptor-tags (list 8 (string-ascii 24)))
    )
    (let
        ((next-asset-sequence (+ (var-get quantum-asset-sequence) u1)))

        ;; Parameter validation checks
        (asserts! (and (> (len asset-designation) u0) (< (len asset-designation) u65)) ERR-INVALID-METADATA)
        (asserts! (and (> (len creator-identifier) u0) (< (len creator-identifier) u33)) ERR-INVALID-METADATA)
        (asserts! (and (> temporal-value u0) (< temporal-value u10000)) ERR-PARAMETER-OUT-OF-BOUNDS)
        (asserts! (and (> (len category-classification) u0) (< (len category-classification) u33)) ERR-INVALID-METADATA)
        (asserts! (validate-descriptor-set descriptor-tags) ERR-INVALID-METADATA)

        ;; Insert asset into quantum registry
        (map-insert quantum-asset-registry
            {asset-sequence: next-asset-sequence}
            {
                designation: asset-designation,
                originator-name: creator-identifier,
                ownership-principal: tx-sender,
                temporal-dimension: temporal-value,
                genesis-timestamp: block-height,
                category-label: category-classification,
                metadata-descriptors: descriptor-tags
            }
        )

        ;; Establish initial authorization for creator
        (map-insert asset-authorization-matrix
            {asset-sequence: next-asset-sequence, accessor-principal: tx-sender}
            {access-enabled: true}
        )

        ;; Increment sequence counter and return identifier
        (var-set quantum-asset-sequence next-asset-sequence)
        (ok next-asset-sequence)
    )
)

;; Permanently removes asset from quantum registry
(define-public (deregister-quantum-asset (target-asset-sequence uint))
    (let
        ((asset-record (unwrap! (map-get? quantum-asset-registry {asset-sequence: target-asset-sequence}) ERR-RESOURCE-MISSING)))

        ;; Validation procedures
        (asserts! (validate-asset-existence target-asset-sequence) ERR-RESOURCE-MISSING)
        (asserts! (is-eq (get ownership-principal asset-record) tx-sender) ERR-AUTHENTICATION-FAILED)

        ;; Execute removal operations
        (map-delete quantum-asset-registry {asset-sequence: target-asset-sequence})
        (map-delete asset-authorization-matrix {asset-sequence: target-asset-sequence, accessor-principal: tx-sender})
        (ok true)
    )
)

;; Transfers ownership to designated recipient
(define-public (execute-ownership-transfer (target-asset-sequence uint) (recipient-principal principal))
    (let
        ((asset-record (unwrap! (map-get? quantum-asset-registry {asset-sequence: target-asset-sequence}) ERR-RESOURCE-MISSING)))

        ;; Authorization validation
        (asserts! (validate-asset-existence target-asset-sequence) ERR-RESOURCE-MISSING)
        (asserts! (is-eq (get ownership-principal asset-record) tx-sender) ERR-AUTHENTICATION-FAILED)

        ;; Execute ownership modification
        (map-set quantum-asset-registry
            {asset-sequence: target-asset-sequence}
            (merge asset-record {ownership-principal: recipient-principal})
        )
        (ok true)
    )
)

;; Modifies existing asset metadata information
(define-public (modify-asset-metadata 
        (target-asset-sequence uint) 
        (updated-designation (string-ascii 64)) 
        (updated-temporal-value uint) 
        (updated-category (string-ascii 32)) 
        (updated-descriptors (list 8 (string-ascii 24)))
    )
    (let
        ((asset-record (unwrap! (map-get? quantum-asset-registry {asset-sequence: target-asset-sequence}) ERR-RESOURCE-MISSING)))

        ;; Authorization and parameter validation
        (asserts! (validate-asset-existence target-asset-sequence) ERR-RESOURCE-MISSING)
        (asserts! (is-eq (get ownership-principal asset-record) tx-sender) ERR-AUTHENTICATION-FAILED)
        (asserts! (and (> (len updated-designation) u0) (< (len updated-designation) u65)) ERR-INVALID-METADATA)
        (asserts! (and (> updated-temporal-value u0) (< updated-temporal-value u10000)) ERR-PARAMETER-OUT-OF-BOUNDS)
        (asserts! (and (> (len updated-category) u0) (< (len updated-category) u33)) ERR-INVALID-METADATA)
        (asserts! (validate-descriptor-set updated-descriptors) ERR-INVALID-METADATA)

        ;; Apply metadata modifications
        (map-set quantum-asset-registry
            {asset-sequence: target-asset-sequence}
            (merge asset-record {
                designation: updated-designation,
                temporal-dimension: updated-temporal-value,
                category-label: updated-category,
                metadata-descriptors: updated-descriptors
            })
        )
        (ok true)
    )
)

;; Incorporates asset into personal collection
(define-public (incorporate-into-personal-collection 
        (target-collection-sequence uint)
        (target-asset-sequence uint)
    )
    (let
        ((collection-record (unwrap! (map-get? personal-collection-registry {curator-principal: tx-sender, collection-sequence: target-collection-sequence}) ERR-RESOURCE-MISSING))
         (asset-record (unwrap! (map-get? quantum-asset-registry {asset-sequence: target-asset-sequence}) ERR-RESOURCE-MISSING))
         (access-privileges (default-to {access-enabled: false} (map-get? asset-authorization-matrix {asset-sequence: target-asset-sequence, accessor-principal: tx-sender}))))

        ;; Validation procedures
        (asserts! (validate-asset-existence target-asset-sequence) ERR-RESOURCE-MISSING)
        (asserts! (or 
                    (is-eq (get ownership-principal asset-record) tx-sender)
                    (get access-enabled access-privileges)
                  ) 
                ERR-UNAUTHORIZED-ACTION)

        ;; Prevent duplicate entries
        (asserts! (is-none (map-get? collection-asset-registry {collection-curator: tx-sender, collection-sequence: target-collection-sequence, asset-sequence: target-asset-sequence})) 
                 ERR-RECORD-EXISTS)

        (ok true)
    )
)

;; Establishes access authorization for specified recipient
(define-public (establish-access-authorization 
        (target-asset-sequence uint)
        (beneficiary-principal principal)
    )
    (let
        ((asset-record (unwrap! (map-get? quantum-asset-registry {asset-sequence: target-asset-sequence}) ERR-RESOURCE-MISSING)))

        ;; Authorization validation
        (asserts! (validate-asset-existence target-asset-sequence) ERR-RESOURCE-MISSING)
        (asserts! (is-eq (get ownership-principal asset-record) tx-sender) ERR-AUTHENTICATION-FAILED)
        (asserts! (not (is-eq tx-sender beneficiary-principal)) ERR-INVALID-METADATA)

        ;; Prevent duplicate authorizations
        (asserts! (is-none (map-get? asset-authorization-matrix {asset-sequence: target-asset-sequence, accessor-principal: beneficiary-principal})) 
                 ERR-RECORD-EXISTS)

        ;; Create authorization record
        (map-insert asset-authorization-matrix
            {asset-sequence: target-asset-sequence, accessor-principal: beneficiary-principal}
            {access-enabled: true}
        )

        ;; Document authorization in audit trail
        (map-insert authorization-audit-ledger
            {asset-sequence: target-asset-sequence, authorizer-principal: tx-sender, beneficiary-principal: beneficiary-principal}
            {
                authorization-timestamp: block-height,
                revocation-timestamp: u0,
                current-status: true
            }
        )

        (ok true)
    )
)

;; Revokes previously established access authorization
(define-public (revoke-access-authorization 
        (target-asset-sequence uint)
        (target-beneficiary principal)
    )
    (let
        ((asset-record (unwrap! (map-get? quantum-asset-registry {asset-sequence: target-asset-sequence}) ERR-RESOURCE-MISSING))
         (audit-record (unwrap! (map-get? authorization-audit-ledger {asset-sequence: target-asset-sequence, authorizer-principal: tx-sender, beneficiary-principal: target-beneficiary}) ERR-RESOURCE-MISSING)))

        ;; Authorization validation
        (asserts! (validate-asset-existence target-asset-sequence) ERR-RESOURCE-MISSING)
        (asserts! (is-eq (get ownership-principal asset-record) tx-sender) ERR-AUTHENTICATION-FAILED)
        (asserts! (get current-status audit-record) ERR-UNAUTHORIZED-ACTION)

        (ok true)
    )
)

;; Processes user evaluation submission
(define-public (process-asset-evaluation 
        (target-asset-sequence uint)
        (numerical-score uint)
        (commentary-text (optional (string-ascii 256)))
    )
    (let
        ((asset-record (unwrap! (map-get? quantum-asset-registry {asset-sequence: target-asset-sequence}) ERR-RESOURCE-MISSING))
         (access-privileges (default-to {access-enabled: false} (map-get? asset-authorization-matrix {asset-sequence: target-asset-sequence, accessor-principal: tx-sender})))
         (previous-evaluation (map-get? asset-evaluation-registry {asset-sequence: target-asset-sequence, evaluator-principal: tx-sender})))

        ;; Validation procedures
        (asserts! (validate-asset-existence target-asset-sequence) ERR-RESOURCE-MISSING)
        (asserts! (or 
                    (is-eq (get ownership-principal asset-record) tx-sender)
                    (get access-enabled access-privileges)
                  ) 
                ERR-UNAUTHORIZED-ACTION)
        (asserts! (and (>= numerical-score u1) (<= numerical-score u5)) ERR-INVALID-METADATA)

        ;; Validate commentary length if provided
        (if (is-some commentary-text)
            (asserts! (and 
                        (> (len (default-to "" commentary-text)) u0) 
                        (< (len (default-to "" commentary-text)) u257)
                      ) 
                    ERR-INVALID-METADATA)
            true
        )

        ;; Process evaluation submission
        (if (is-some previous-evaluation)
            ;; Modify existing evaluation
            (map-set asset-evaluation-registry
                {asset-sequence: target-asset-sequence, evaluator-principal: tx-sender}
                {
                    numerical-rating: numerical-score,
                    textual-commentary: commentary-text,
                    last-modification-timestamp: block-height,
                    initial-evaluation-timestamp: (get initial-evaluation-timestamp (unwrap! previous-evaluation ERR-RESOURCE-MISSING))
                }
            )
            ;; Create new evaluation record
            (map-insert asset-evaluation-registry
                {asset-sequence: target-asset-sequence, evaluator-principal: tx-sender}
                {
                    numerical-rating: numerical-score,
                    textual-commentary: commentary-text,
                    last-modification-timestamp: block-height,
                    initial-evaluation-timestamp: block-height
                }
            )
        )

        ;; Update aggregated metrics
        (match (map-get? evaluation-aggregation-metrics {asset-sequence: target-asset-sequence})
            existing-metrics (map-set evaluation-aggregation-metrics
                {asset-sequence: target-asset-sequence}
                (merge existing-metrics {
                    total-evaluation-count: (if (is-some previous-evaluation) 
                                              (get total-evaluation-count existing-metrics) 
                                              (+ (get total-evaluation-count existing-metrics) u1)),
                    most-recent-evaluation-timestamp: block-height
                })
            )
            (map-insert evaluation-aggregation-metrics
                {asset-sequence: target-asset-sequence}
                {
                    total-evaluation-count: u1,
                    most-recent-evaluation-timestamp: block-height
                }
            )
        )

        (ok true)
    )
)

;; Establishes collaborative workspace environment
(define-public (establish-collaborative-workspace
        (workspace-designation (string-ascii 64))
        (conceptual-description (string-ascii 256))
        (thematic-genre (string-ascii 32))
        (founding-assets (list 20 uint))
        (collaboration-permitted bool)
    )
    (let
        ((next-workspace-sequence (+ (var-get workspace-sequence-counter) u1))
         (verified-assets (filter validate-asset-existence founding-assets)))

        ;; Parameter validation procedures
        (asserts! (and (> (len workspace-designation) u0) (< (len workspace-designation) u65)) ERR-INVALID-METADATA)
        (asserts! (and (> (len conceptual-description) u0) (< (len conceptual-description) u257)) ERR-INVALID-METADATA)
        (asserts! (and (> (len thematic-genre) u0) (< (len thematic-genre) u33)) ERR-INVALID-METADATA)

        ;; Register workspace founder as member
        (map-insert workspace-membership-registry
            {workspace-sequence: next-workspace-sequence, member-principal: tx-sender}
            {
                membership-active: true,
                enrollment-timestamp: block-height,
                founder-status: true
            }
        )

        ;; Associate verified assets with workspace
        (map process-workspace-association (map transform-asset-sequence verified-assets))

        ;; Increment workspace sequence counter
        (var-set workspace-sequence-counter next-workspace-sequence)

        (ok next-workspace-sequence)
    )
)

