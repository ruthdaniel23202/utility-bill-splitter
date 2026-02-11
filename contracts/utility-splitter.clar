;; Utility Bill Splitter Smart Contract
;; Automates utility bill distribution between landlords and tenants

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-invalid-percentage (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-property-occupied (err u107))
(define-constant err-no-tenant (err u108))
(define-constant err-bill-not-found (err u109))
(define-constant err-already-processed (err u110))
(define-constant err-transfer-failed (err u111))

;; Data Variables
(define-data-var property-nonce uint u0)
(define-data-var bill-nonce uint u0)
(define-data-var payment-nonce uint u0)

;; Data Maps
(define-map properties
  { property-id: uint }
  {
    landlord: principal,
    address: (string-ascii 100),
    tenant: (optional principal),
    tenant-split-percentage: uint,
    active: bool,
    created-at: uint
  }
)

(define-map tenant-balances
  { property-id: uint, tenant: principal }
  { balance: uint }
)

(define-map landlord-balances
  { property-id: uint, landlord: principal }
  { balance: uint }
)

(define-map utility-bills
  { bill-id: uint }
  {
    property-id: uint,
    electricity: uint,
    water: uint,
    gas: uint,
    internet: uint,
    total-amount: uint,
    billing-month: uint,
    billing-year: uint,
    submitted-by: principal,
    submitted-at: uint,
    processed: bool
  }
)

(define-map payment-records
  { payment-id: uint }
  {
    bill-id: uint,
    property-id: uint,
    tenant: principal,
    landlord: principal,
    tenant-amount: uint,
    landlord-amount: uint,
    processed-at: uint
  }
)

(define-map property-bills
  { property-id: uint, billing-month: uint, billing-year: uint }
  { bill-id: uint }
)

;; Private Functions
(define-private (calculate-percentage (amount uint) (percentage uint))
  (/ (* amount percentage) u100)
)

(define-private (validate-percentage (percentage uint))
  (and (> percentage u0) (<= percentage u100))
)

;; Public Functions

;; Register a new property
(define-public (register-property (address (string-ascii 100)) (tenant-split-percentage uint))
  (let
    (
      (property-id (+ (var-get property-nonce) u1))
    )
    (asserts! (validate-percentage tenant-split-percentage) err-invalid-percentage)
    (asserts! (is-none (map-get? properties { property-id: property-id })) err-already-exists)
    
    (map-set properties
      { property-id: property-id }
      {
        landlord: tx-sender,
        address: address,
        tenant: none,
        tenant-split-percentage: tenant-split-percentage,
        active: true,
        created-at: stacks-block-height
      }
    )
    
    (map-set landlord-balances
      { property-id: property-id, landlord: tx-sender }
      { balance: u0 }
    )
    
    (var-set property-nonce property-id)
    (ok property-id)
  )
)

;; Add tenant to property
(define-public (add-tenant-to-property (property-id uint) (tenant principal))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get landlord property)) err-unauthorized)
    (asserts! (is-none (get tenant property)) err-property-occupied)
    (asserts! (get active property) err-not-found)
    
    (map-set properties
      { property-id: property-id }
      (merge property { tenant: (some tenant) })
    )
    
    (map-set tenant-balances
      { property-id: property-id, tenant: tenant }
      { balance: u0 }
    )
    
    (ok true)
  )
)

;; Remove tenant from property
(define-public (remove-tenant (property-id uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get landlord property)) err-unauthorized)
    (asserts! (is-some (get tenant property)) err-no-tenant)
    
    (map-set properties
      { property-id: property-id }
      (merge property { tenant: none })
    )
    
    (ok true)
  )
)

;; Tenant deposits funds for future bills
(define-public (deposit-funds (property-id uint) (amount uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (tenant-principal (unwrap! (get tenant property) err-no-tenant))
      (current-balance (default-to { balance: u0 } 
        (map-get? tenant-balances { property-id: property-id, tenant: tx-sender })))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-eq tx-sender tenant-principal) err-unauthorized)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set tenant-balances
      { property-id: property-id, tenant: tx-sender }
      { balance: (+ (get balance current-balance) amount) }
    )
    
    (ok true)
  )
)

;; Submit utility bill
(define-public (submit-utility-bill 
  (property-id uint) 
  (electricity uint) 
  (water uint) 
  (gas uint) 
  (internet uint) 
  (billing-month uint) 
  (billing-year uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (bill-id (+ (var-get bill-nonce) u1))
      (total-amount (+ (+ (+ electricity water) gas) internet))
    )
    (asserts! (or (is-eq tx-sender (get landlord property)) 
                  (is-eq (some tx-sender) (get tenant property))) err-unauthorized)
    (asserts! (> total-amount u0) err-invalid-amount)
    (asserts! (and (>= billing-month u1) (<= billing-month u12)) err-invalid-amount)
    (asserts! (> billing-year u2020) err-invalid-amount)
    (asserts! (is-none (map-get? property-bills 
      { property-id: property-id, billing-month: billing-month, billing-year: billing-year })) 
      err-already-exists)
    
    (map-set utility-bills
      { bill-id: bill-id }
      {
        property-id: property-id,
        electricity: electricity,
        water: water,
        gas: gas,
        internet: internet,
        total-amount: total-amount,
        billing-month: billing-month,
        billing-year: billing-year,
        submitted-by: tx-sender,
        submitted-at: stacks-block-height,
        processed: false
      }
    )
    
    (map-set property-bills
      { property-id: property-id, billing-month: billing-month, billing-year: billing-year }
      { bill-id: bill-id }
    )
    
    (var-set bill-nonce bill-id)
    (ok bill-id)
  )
)

;; Process payment for a submitted bill
(define-public (process-payment (bill-id uint))
  (let
    (
      (bill (unwrap! (map-get? utility-bills { bill-id: bill-id }) err-bill-not-found))
      (property-id (get property-id bill))
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (tenant-principal (unwrap! (get tenant property) err-no-tenant))
      (landlord-principal (get landlord property))
      (tenant-balance-record (unwrap! 
        (map-get? tenant-balances { property-id: property-id, tenant: tenant-principal })
        err-not-found))
      (landlord-balance-record (unwrap! 
        (map-get? landlord-balances { property-id: property-id, landlord: landlord-principal })
        err-not-found))
      (total-amount (get total-amount bill))
      (tenant-split (get tenant-split-percentage property))
      (tenant-amount (calculate-percentage total-amount tenant-split))
      (landlord-amount (- total-amount tenant-amount))
      (payment-id (+ (var-get payment-nonce) u1))
    )
    (asserts! (not (get processed bill)) err-already-processed)
    (asserts! (>= (get balance tenant-balance-record) tenant-amount) err-insufficient-funds)
    
    ;; Deduct from tenant balance
    (map-set tenant-balances
      { property-id: property-id, tenant: tenant-principal }
      { balance: (- (get balance tenant-balance-record) tenant-amount) }
    )
    
    ;; Add to landlord balance
    (map-set landlord-balances
      { property-id: property-id, landlord: landlord-principal }
      { balance: (+ (get balance landlord-balance-record) tenant-amount) }
    )
    
    ;; Mark bill as processed
    (map-set utility-bills
      { bill-id: bill-id }
      (merge bill { processed: true })
    )
    
    ;; Record payment
    (map-set payment-records
      { payment-id: payment-id }
      {
        bill-id: bill-id,
        property-id: property-id,
        tenant: tenant-principal,
        landlord: landlord-principal,
        tenant-amount: tenant-amount,
        landlord-amount: landlord-amount,
        processed-at: stacks-block-height
      }
    )
    
    (var-set payment-nonce payment-id)
    (ok payment-id)
  )
)

;; Landlord withdraws collected funds
(define-public (withdraw-funds (property-id uint) (amount uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (landlord-balance-record (unwrap! 
        (map-get? landlord-balances { property-id: property-id, landlord: tx-sender })
        err-not-found))
    )
    (asserts! (is-eq tx-sender (get landlord property)) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (get balance landlord-balance-record) amount) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? amount tx-sender (get landlord property))))
    
    (map-set landlord-balances
      { property-id: property-id, landlord: tx-sender }
      { balance: (- (get balance landlord-balance-record) amount) }
    )
    
    (ok true)
  )
)

;; Update tenant split percentage
(define-public (update-split-percentage (property-id uint) (new-percentage uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get landlord property)) err-unauthorized)
    (asserts! (validate-percentage new-percentage) err-invalid-percentage)
    
    (map-set properties
      { property-id: property-id }
      (merge property { tenant-split-percentage: new-percentage })
    )
    
    (ok true)
  )
)

;; Deactivate property
(define-public (deactivate-property (property-id uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get landlord property)) err-unauthorized)
    
    (map-set properties
      { property-id: property-id }
      (merge property { active: false })
    )
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-property-details (property-id uint))
  (ok (map-get? properties { property-id: property-id }))
)

(define-read-only (get-tenant-balance (property-id uint) (tenant principal))
  (ok (map-get? tenant-balances { property-id: property-id, tenant: tenant }))
)

(define-read-only (get-landlord-balance (property-id uint) (landlord principal))
  (ok (map-get? landlord-balances { property-id: property-id, landlord: landlord }))
)

(define-read-only (get-bill-details (bill-id uint))
  (ok (map-get? utility-bills { bill-id: bill-id }))
)

(define-read-only (get-payment-record (payment-id uint))
  (ok (map-get? payment-records { payment-id: payment-id }))
)

(define-read-only (get-bill-for-period (property-id uint) (billing-month uint) (billing-year uint))
  (match (map-get? property-bills 
    { property-id: property-id, billing-month: billing-month, billing-year: billing-year })
    bill-ref (ok (map-get? utility-bills { bill-id: (get bill-id bill-ref) }))
    (ok none)
  )
)

(define-read-only (get-property-nonce)
  (ok (var-get property-nonce))
)

(define-read-only (get-bill-nonce)
  (ok (var-get bill-nonce))
)

(define-read-only (get-payment-nonce)
  (ok (var-get payment-nonce))
)

(define-read-only (calculate-tenant-share (bill-id uint))
  (match (map-get? utility-bills { bill-id: bill-id })
    bill
    (match (map-get? properties { property-id: (get property-id bill) })
      property
      (ok (calculate-percentage (get total-amount bill) (get tenant-split-percentage property)))
      err-not-found
    )
    err-bill-not-found
  )
)

(define-read-only (calculate-landlord-share (bill-id uint))
  (match (map-get? utility-bills { bill-id: bill-id })
    bill
    (match (map-get? properties { property-id: (get property-id bill) })
      property
      (let
        (
          (tenant-amount (calculate-percentage (get total-amount bill) (get tenant-split-percentage property)))
        )
        (ok (- (get total-amount bill) tenant-amount))
      )
      err-not-found
    )
    err-bill-not-found
  )
)

;; title: utility-splitter
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

