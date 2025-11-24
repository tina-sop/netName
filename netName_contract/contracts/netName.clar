;; title: netName
;; version: 1.0.0
;; summary: Decentralized domain name ownership registry
;; description: Verifies and registers off-chain domain name ownership records on-chain,
;; securing the digital asset and facilitating decentralized resolution services.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-name (err u104))
(define-constant err-expired (err u105))
(define-constant err-transfer-failed (err u106))

;; data vars
(define-data-var registration-fee uint u1000000) ;; 1 STX in microSTX

;; data maps
;; Map domain names to their ownership records
(define-map domain-registry
  { name: (string-ascii 64) }
  {
    owner: principal,
    registered-at: uint,
    expires-at: uint,
    resolver: (optional principal),
    metadata-uri: (optional (string-ascii 256))
  }
)

;; Map domain names to their resolution data (IP, content hash, etc.)
(define-map domain-resolution
  { name: (string-ascii 64) }
  {
    target: (string-ascii 256),
    record-type: (string-ascii 10)
  }
)

;; Map to track subdomains
(define-map subdomain-registry
  { parent: (string-ascii 64), subdomain: (string-ascii 64) }
  {
    owner: principal,
    target: (string-ascii 256)
  }
)

;; Track approved operators for domain management
(define-map domain-operators
  { owner: principal, operator: principal, name: (string-ascii 64) }
  { approved: bool }
)

;; public functions

;; Register a new domain name
(define-public (register-domain (name (string-ascii 64)) (duration-blocks uint))
  (let
    (
      (existing-record (map-get? domain-registry { name: name }))
      (expiry-block (+ stacks-block-height duration-blocks))
    )
    ;; Check if domain name is valid (not empty)
    (asserts! (> (len name) u0) err-invalid-name)

    ;; Check if domain is not already registered or has expired
    (asserts!
      (or
        (is-none existing-record)
        (< (get expires-at (unwrap-panic existing-record)) stacks-block-height)
      )
      err-already-registered
    )

    ;; Transfer registration fee to contract
    (try! (stx-transfer? (var-get registration-fee) tx-sender (as-contract tx-sender)))

    ;; Register the domain
    (ok (map-set domain-registry
      { name: name }
      {
        owner: tx-sender,
        registered-at: stacks-block-height,
        expires-at: expiry-block,
        resolver: none,
        metadata-uri: none
      }
    ))
  )
)

;; Renew an existing domain registration
(define-public (renew-domain (name (string-ascii 64)) (duration-blocks uint))
  (let
    (
      (domain-record (unwrap! (map-get? domain-registry { name: name }) err-not-found))
      (current-owner (get owner domain-record))
      (current-expiry (get expires-at domain-record))
      (new-expiry (+ current-expiry duration-blocks))
    )
    ;; Only the owner can renew
    (asserts! (is-eq tx-sender current-owner) err-unauthorized)

    ;; Transfer renewal fee
    (try! (stx-transfer? (var-get registration-fee) tx-sender (as-contract tx-sender)))

    ;; Update expiry
    (ok (map-set domain-registry
      { name: name }
      (merge domain-record { expires-at: new-expiry })
    ))
  )
)

;; Transfer domain ownership
(define-public (transfer-domain (name (string-ascii 64)) (new-owner principal))
  (let
    (
      (domain-record (unwrap! (map-get? domain-registry { name: name }) err-not-found))
      (current-owner (get owner domain-record))
    )
    ;; Check authorization
    (asserts!
      (or
        (is-eq tx-sender current-owner)
        (is-operator-approved current-owner tx-sender name)
      )
      err-unauthorized
    )

    ;; Check domain hasn't expired
    (asserts! (>= (get expires-at domain-record) stacks-block-height) err-expired)

    ;; Transfer ownership
    (ok (map-set domain-registry
      { name: name }
      (merge domain-record { owner: new-owner })
    ))
  )
)

;; Set resolution data for a domain
(define-public (set-resolution (name (string-ascii 64)) (target (string-ascii 256)) (record-type (string-ascii 10)))
  (let
    (
      (domain-record (unwrap! (map-get? domain-registry { name: name }) err-not-found))
      (domain-owner (get owner domain-record))
    )
    ;; Check authorization
    (asserts!
      (or
        (is-eq tx-sender domain-owner)
        (is-operator-approved domain-owner tx-sender name)
      )
      err-unauthorized
    )

    ;; Check domain hasn't expired
    (asserts! (>= (get expires-at domain-record) stacks-block-height) err-expired)

    ;; Set resolution
    (ok (map-set domain-resolution
      { name: name }
      {
        target: target,
        record-type: record-type
      }
    ))
  )
)

;; Set metadata URI for a domain
(define-public (set-metadata-uri (name (string-ascii 64)) (uri (string-ascii 256)))
  (let
    (
      (domain-record (unwrap! (map-get? domain-registry { name: name }) err-not-found))
      (domain-owner (get owner domain-record))
    )
    ;; Check authorization
    (asserts! (is-eq tx-sender domain-owner) err-unauthorized)

    ;; Check domain hasn't expired
    (asserts! (>= (get expires-at domain-record) stacks-block-height) err-expired)

    ;; Update metadata URI
    (ok (map-set domain-registry
      { name: name }
      (merge domain-record { metadata-uri: (some uri) })
    ))
  )
)

;; Set custom resolver for a domain
(define-public (set-resolver (name (string-ascii 64)) (resolver principal))
  (let
    (
      (domain-record (unwrap! (map-get? domain-registry { name: name }) err-not-found))
      (domain-owner (get owner domain-record))
    )
    ;; Check authorization
    (asserts! (is-eq tx-sender domain-owner) err-unauthorized)

    ;; Check domain hasn't expired
    (asserts! (>= (get expires-at domain-record) stacks-block-height) err-expired)

    ;; Set resolver
    (ok (map-set domain-registry
      { name: name }
      (merge domain-record { resolver: (some resolver) })
    ))
  )
)

;; Register a subdomain under a parent domain
(define-public (register-subdomain (parent (string-ascii 64)) (subdomain (string-ascii 64)) (target (string-ascii 256)))
  (let
    (
      (parent-record (unwrap! (map-get? domain-registry { name: parent }) err-not-found))
      (parent-owner (get owner parent-record))
    )
    ;; Check authorization
    (asserts!
      (or
        (is-eq tx-sender parent-owner)
        (is-operator-approved parent-owner tx-sender parent)
      )
      err-unauthorized
    )

    ;; Check parent domain hasn't expired
    (asserts! (>= (get expires-at parent-record) stacks-block-height) err-expired)

    ;; Register subdomain
    (ok (map-set subdomain-registry
      { parent: parent, subdomain: subdomain }
      {
        owner: tx-sender,
        target: target
      }
    ))
  )
)

;; Approve an operator to manage a domain
(define-public (approve-operator (operator principal) (name (string-ascii 64)) (approved bool))
  (let
    (
      (domain-record (unwrap! (map-get? domain-registry { name: name }) err-not-found))
    )
    ;; Only owner can approve operators
    (asserts! (is-eq tx-sender (get owner domain-record)) err-unauthorized)

    (ok (map-set domain-operators
      { owner: tx-sender, operator: operator, name: name }
      { approved: approved }
    ))
  )
)

;; Update registration fee (owner only)
(define-public (set-registration-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set registration-fee new-fee))
  )
)

;; Withdraw collected fees (owner only)
(define-public (withdraw-fees (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (as-contract (stx-transfer? amount tx-sender recipient))
  )
)

;; read only functions

;; Get domain registration details
(define-read-only (get-domain-info (name (string-ascii 64)))
  (map-get? domain-registry { name: name })
)

;; Get domain resolution data
(define-read-only (get-resolution (name (string-ascii 64)))
  (map-get? domain-resolution { name: name })
)

;; Get subdomain info
(define-read-only (get-subdomain-info (parent (string-ascii 64)) (subdomain (string-ascii 64)))
  (map-get? subdomain-registry { parent: parent, subdomain: subdomain })
)

;; Check if domain is available for registration
(define-read-only (is-domain-available (name (string-ascii 64)))
  (match (map-get? domain-registry { name: name })
    domain-record (< (get expires-at domain-record) stacks-block-height)
    true
  )
)

;; Check if domain is expired
(define-read-only (is-domain-expired (name (string-ascii 64)))
  (match (map-get? domain-registry { name: name })
    domain-record (< (get expires-at domain-record) stacks-block-height)
    true
  )
)

;; Get current registration fee
(define-read-only (get-registration-fee)
  (ok (var-get registration-fee))
)

;; Check if operator is approved
(define-read-only (is-operator-approved (owner principal) (operator principal) (name (string-ascii 64)))
  (default-to false (get approved (map-get? domain-operators { owner: owner, operator: operator, name: name })))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; private functions
;; (none currently needed)
