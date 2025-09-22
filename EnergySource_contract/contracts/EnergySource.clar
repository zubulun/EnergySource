
;; title: EnergySource
;; version: 1.0.0
;; summary: Renewable Energy Certificate Tracking System
;; description: A supply chain tracking smart contract for renewable energy certificates

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-STATUS (err u103))
(define-constant ERR-NOT-AUTHORIZED (err u104))
(define-constant ERR-ALREADY-RETIRED (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))

;; Certificate status constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-TRANSFERRED u2)
(define-constant STATUS-RETIRED u3)

;; data vars
(define-data-var next-certificate-id uint u1)
(define-data-var contract-paused bool false)

;; data maps
;; Main certificate registry
(define-map certificates
  { certificate-id: uint }
  {
    energy-source: (string-ascii 50),
    energy-type: (string-ascii 30),
    mwh-amount: uint,
    generation-date: uint,
    issuer: principal,
    current-owner: principal,
    status: uint,
    created-at: uint,
    location: (string-ascii 100),
    vintage-year: uint
  }
)

;; Certificate ownership history
(define-map ownership-history
  { certificate-id: uint, transfer-index: uint }
  {
    from-owner: principal,
    to-owner: principal,
    transfer-date: uint,
    transfer-price: (optional uint)
  }
)

;; Track number of transfers per certificate
(define-map transfer-counts
  { certificate-id: uint }
  { count: uint }
)

;; Track certificates owned by each principal
(define-map owner-certificates
  { owner: principal, certificate-id: uint }
  { owned: bool }
)

;; Track retired certificates
(define-map retired-certificates
  { certificate-id: uint }
  {
    retired-by: principal,
    retirement-date: uint,
    retirement-reason: (string-ascii 100)
  }
)

;; public functions

;; Create a new renewable energy certificate
(define-public (create-certificate
  (energy-source (string-ascii 50))
  (energy-type (string-ascii 30))
  (mwh-amount uint)
  (generation-date uint)
  (location (string-ascii 100))
  (vintage-year uint))
  (let
    (
      (certificate-id (var-get next-certificate-id))
    )
    (asserts! (not (var-get contract-paused)) (err u999))
    (asserts! (> mwh-amount u0) ERR-INVALID-AMOUNT)

    ;; Create the certificate
    (map-set certificates
      { certificate-id: certificate-id }
      {
        energy-source: energy-source,
        energy-type: energy-type,
        mwh-amount: mwh-amount,
        generation-date: generation-date,
        issuer: tx-sender,
        current-owner: tx-sender,
        status: STATUS-ACTIVE,
        created-at: block-height,
        location: location,
        vintage-year: vintage-year
      }
    )

    ;; Set initial ownership
    (map-set owner-certificates
      { owner: tx-sender, certificate-id: certificate-id }
      { owned: true }
    )

    ;; Initialize transfer count
    (map-set transfer-counts
      { certificate-id: certificate-id }
      { count: u0 }
    )

    ;; Increment next certificate ID
    (var-set next-certificate-id (+ certificate-id u1))

    (ok certificate-id)
  )
)

;; Transfer certificate to new owner
(define-public (transfer-certificate
  (certificate-id uint)
  (new-owner principal)
  (transfer-price (optional uint)))
  (let
    (
      (certificate (unwrap! (map-get? certificates { certificate-id: certificate-id }) ERR-NOT-FOUND))
      (current-owner (get current-owner certificate))
      (transfer-count (default-to { count: u0 } (map-get? transfer-counts { certificate-id: certificate-id })))
      (new-transfer-index (get count transfer-count))
    )
    (asserts! (not (var-get contract-paused)) (err u999))
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status certificate) STATUS-ACTIVE) ERR-INVALID-STATUS)
    (asserts! (not (is-eq current-owner new-owner)) (err u107))

    ;; Update certificate ownership
    (map-set certificates
      { certificate-id: certificate-id }
      (merge certificate {
        current-owner: new-owner,
        status: STATUS-TRANSFERRED
      })
    )

    ;; Remove from old owner
    (map-delete owner-certificates
      { owner: current-owner, certificate-id: certificate-id }
    )

    ;; Add to new owner
    (map-set owner-certificates
      { owner: new-owner, certificate-id: certificate-id }
      { owned: true }
    )

    ;; Record transfer history
    (map-set ownership-history
      { certificate-id: certificate-id, transfer-index: new-transfer-index }
      {
        from-owner: current-owner,
        to-owner: new-owner,
        transfer-date: block-height,
        transfer-price: transfer-price
      }
    )

    ;; Update transfer count
    (map-set transfer-counts
      { certificate-id: certificate-id }
      { count: (+ new-transfer-index u1) }
    )

    (ok true)
  )
)

;; Retire a certificate (remove from active circulation)
(define-public (retire-certificate
  (certificate-id uint)
  (retirement-reason (string-ascii 100)))
  (let
    (
      (certificate (unwrap! (map-get? certificates { certificate-id: certificate-id }) ERR-NOT-FOUND))
      (current-owner (get current-owner certificate))
    )
    (asserts! (not (var-get contract-paused)) (err u999))
    (asserts! (is-eq tx-sender current-owner) ERR-NOT-AUTHORIZED)
    (asserts! (not (is-eq (get status certificate) STATUS-RETIRED)) ERR-ALREADY-RETIRED)

    ;; Update certificate status
    (map-set certificates
      { certificate-id: certificate-id }
      (merge certificate { status: STATUS-RETIRED })
    )

    ;; Record retirement
    (map-set retired-certificates
      { certificate-id: certificate-id }
      {
        retired-by: tx-sender,
        retirement-date: block-height,
        retirement-reason: retirement-reason
      }
    )

    (ok true)
  )
)

;; Admin function to pause/unpause contract
(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
    (var-set contract-paused paused)
    (ok true)
  )
)

;; read only functions

;; Get certificate details
(define-read-only (get-certificate (certificate-id uint))
  (map-get? certificates { certificate-id: certificate-id })
)

;; Get certificate ownership history
(define-read-only (get-ownership-history (certificate-id uint) (transfer-index uint))
  (map-get? ownership-history { certificate-id: certificate-id, transfer-index: transfer-index })
)

;; Get number of transfers for a certificate
(define-read-only (get-transfer-count (certificate-id uint))
  (default-to { count: u0 } (map-get? transfer-counts { certificate-id: certificate-id }))
)

;; Check if principal owns a certificate
(define-read-only (owns-certificate (owner principal) (certificate-id uint))
  (default-to { owned: false } (map-get? owner-certificates { owner: owner, certificate-id: certificate-id }))
)

;; Get retirement details
(define-read-only (get-retirement-details (certificate-id uint))
  (map-get? retired-certificates { certificate-id: certificate-id })
)

;; Get next certificate ID
(define-read-only (get-next-certificate-id)
  (var-get next-certificate-id)
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

;; Get contract owner
(define-read-only (get-contract-owner)
  CONTRACT-OWNER
)

;; private functions

;; Helper function to validate certificate status
(define-private (is-valid-status (status uint))
  (or
    (is-eq status STATUS-ACTIVE)
    (or
      (is-eq status STATUS-TRANSFERRED)
      (is-eq status STATUS-RETIRED)
    )
  )
)
