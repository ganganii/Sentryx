;; Sentryx - Digital Asset Safe Management System
;; A smart contract for managing digital vaults with secure access control

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-vault-sealed (err u104))
(define-constant err-vault-opened (err u105))
(define-constant err-invalid-time (err u106))

;; Data Variables
(define-data-var vault-counter uint u0)

;; Data Maps
(define-map vaults
    { vault-id: uint }
    {
        custodian: principal,
        label: (string-ascii 50),
        is-sealed: bool,
        established-at: uint,
        last-accessed: uint
    }
)

(define-map access-privileges
    { vault-id: uint, user: principal }
    { 
        can-seal: bool,
        can-open: bool,
        authorized-at: uint,
        authorized-by: principal
    }
)

(define-map vault-ledger
    { vault-id: uint, sequence: uint }
    {
        activity: (string-ascii 20),
        performer: principal,
        timestamp: uint
    }
)

(define-map vault-ledger-counter
    { vault-id: uint }
    { count: uint }
)

;; Read-Only Functions

(define-read-only (get-vault (vault-id uint))
    (ok (map-get? vaults { vault-id: vault-id }))
)

(define-read-only (get-vault-status (vault-id uint))
    (match (map-get? vaults { vault-id: vault-id })
        vault-data (ok (get is-sealed vault-data))
        (err err-not-found)
    )
)

(define-read-only (get-access-privilege (vault-id uint) (user principal))
    (ok (map-get? access-privileges { vault-id: vault-id, user: user }))
)

(define-read-only (get-vault-counter)
    (ok (var-get vault-counter))
)

(define-read-only (is-vault-custodian (vault-id uint) (user principal))
    (match (map-get? vaults { vault-id: vault-id })
        vault-data (ok (is-eq (get custodian vault-data) user))
        (err err-not-found)
    )
)

(define-read-only (can-user-seal (vault-id uint) (user principal))
    (let
        (
            (vault-data (unwrap! (map-get? vaults { vault-id: vault-id }) (err err-not-found)))
            (privilege (map-get? access-privileges { vault-id: vault-id, user: user }))
        )
        (ok (or 
            (is-eq (get custodian vault-data) user)
            (match privilege
                priv (get can-seal priv)
                false
            )
        ))
    )
)

(define-read-only (can-user-open (vault-id uint) (user principal))
    (let
        (
            (vault-data (unwrap! (map-get? vaults { vault-id: vault-id }) (err err-not-found)))
            (privilege (map-get? access-privileges { vault-id: vault-id, user: user }))
        )
        (ok (or 
            (is-eq (get custodian vault-data) user)
            (match privilege
                priv (get can-open priv)
                false
            )
        ))
    )
)

(define-read-only (get-vault-ledger-entry (vault-id uint) (sequence uint))
    (ok (map-get? vault-ledger { vault-id: vault-id, sequence: sequence }))
)

(define-read-only (get-vault-ledger-count (vault-id uint))
    (match (map-get? vault-ledger-counter { vault-id: vault-id })
        counter (ok (get count counter))
        (ok u0)
    )
)

;; Private Functions

(define-private (record-ledger (vault-id uint) (activity (string-ascii 20)))
    (let
        (
            (current-count (match (map-get? vault-ledger-counter { vault-id: vault-id })
                counter (get count counter)
                u0
            ))
        )
        (map-set vault-ledger
            { vault-id: vault-id, sequence: current-count }
            {
                activity: activity,
                performer: tx-sender,
                timestamp: stacks-block-height
            }
        )
        (map-set vault-ledger-counter
            { vault-id: vault-id }
            { count: (+ current-count u1) }
        )
        (ok true)
    )
)

;; Public Functions

(define-public (create-vault (label (string-ascii 50)))
    (let
        (
            (new-vault-id (+ (var-get vault-counter) u1))
        )
        (map-set vaults
            { vault-id: new-vault-id }
            {
                custodian: tx-sender,
                label: label,
                is-sealed: false,
                established-at: stacks-block-height,
                last-accessed: stacks-block-height
            }
        )
        (var-set vault-counter new-vault-id)
        (unwrap! (record-ledger new-vault-id "created") (err u999))
        (ok new-vault-id)
    )
)

(define-public (seal-vault (vault-id uint))
    (let
        (
            (vault-data (unwrap! (map-get? vaults { vault-id: vault-id }) err-not-found))
            (has-privilege (unwrap! (can-user-seal vault-id tx-sender) err-unauthorized))
        )
        (asserts! has-privilege err-unauthorized)
        (asserts! (not (get is-sealed vault-data)) err-vault-sealed)
        
        (map-set vaults
            { vault-id: vault-id }
            (merge vault-data { 
                is-sealed: true,
                last-accessed: stacks-block-height
            })
        )
        (unwrap! (record-ledger vault-id "sealed") (err u999))
        (ok true)
    )
)

(define-public (open-vault (vault-id uint))
    (let
        (
            (vault-data (unwrap! (map-get? vaults { vault-id: vault-id }) err-not-found))
            (has-privilege (unwrap! (can-user-open vault-id tx-sender) err-unauthorized))
        )
        (asserts! has-privilege err-unauthorized)
        (asserts! (get is-sealed vault-data) err-vault-opened)
        
        (map-set vaults
            { vault-id: vault-id }
            (merge vault-data { 
                is-sealed: false,
                last-accessed: stacks-block-height
            })
        )
        (unwrap! (record-ledger vault-id "opened") (err u999))
        (ok true)
    )
)

(define-public (authorize-access (vault-id uint) (user principal) (can-seal bool) (can-open bool))
    (let
        (
            (vault-data (unwrap! (map-get? vaults { vault-id: vault-id }) err-not-found))
        )
        (asserts! (is-eq (get custodian vault-data) tx-sender) err-owner-only)
        
        (map-set access-privileges
            { vault-id: vault-id, user: user }
            {
                can-seal: can-seal,
                can-open: can-open,
                authorized-at: stacks-block-height,
                authorized-by: tx-sender
            }
        )
        (unwrap! (record-ledger vault-id "access-authorized") (err u999))
        (ok true)
    )
)

(define-public (revoke-privilege (vault-id uint) (user principal))
    (let
        (
            (vault-data (unwrap! (map-get? vaults { vault-id: vault-id }) err-not-found))
        )
        (asserts! (is-eq (get custodian vault-data) tx-sender) err-owner-only)
        (asserts! (map-delete access-privileges { vault-id: vault-id, user: user }) err-not-found)
        (unwrap! (record-ledger vault-id "access-revoked") (err u999))
        (ok true)
    )
)

(define-public (transfer-custodianship (vault-id uint) (new-custodian principal))
    (let
        (
            (vault-data (unwrap! (map-get? vaults { vault-id: vault-id }) err-not-found))
        )
        (asserts! (is-eq (get custodian vault-data) tx-sender) err-owner-only)
        
        (map-set vaults
            { vault-id: vault-id }
            (merge vault-data { 
                custodian: new-custodian,
                last-accessed: stacks-block-height
            })
        )
        (unwrap! (record-ledger vault-id "custodian-transfer") (err u999))
        (ok true)
    )
)

(define-public (update-vault-label (vault-id uint) (new-label (string-ascii 50)))
    (let
        (
            (vault-data (unwrap! (map-get? vaults { vault-id: vault-id }) err-not-found))
        )
        (asserts! (is-eq (get custodian vault-data) tx-sender) err-owner-only)
        
        (map-set vaults
            { vault-id: vault-id }
            (merge vault-data { 
                label: new-label,
                last-accessed: stacks-block-height
            })
        )
        (unwrap! (record-ledger vault-id "label-updated") (err u999))
        (ok true)
    )
)