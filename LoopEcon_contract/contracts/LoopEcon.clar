;; title: LoopEcon
;; version: 1.0.0
;; summary: Resource regeneration protocol for closed-loop industrial ecosystems
;; description: Creates tradeable derivatives from materials recovery systems,
;;              renewable conversion infrastructure, and ecosystem maturity tracking

;; ============================================================================
;; TRAITS
;; ============================================================================

;; ============================================================================
;; TOKEN DEFINITIONS
;; ============================================================================

;; LOOP token - Primary ecosystem token representing regeneration credits
(define-fungible-token loop-token)

;; Resource Derivative NFT - Represents tokenized recovery streams
(define-non-fungible-token resource-derivative uint)

;; ============================================================================
;; CONSTANTS
;; ============================================================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-DERIVATIVE-NOT-FOUND (err u103))
(define-constant ERR-DERIVATIVE-EXPIRED (err u104))
(define-constant ERR-FACILITY-NOT-FOUND (err u105))
(define-constant ERR-FACILITY-NOT-ACTIVE (err u106))
(define-constant ERR-INVALID-MATURITY (err u107))
(define-constant ERR-ALREADY-REGISTERED (err u108))
(define-constant ERR-TRANSFER-FAILED (err u109))
(define-constant ERR-INVALID-RESOURCE-TYPE (err u110))

;; Resource types for recovery streams
(define-constant RESOURCE-TYPE-METALS u1)
(define-constant RESOURCE-TYPE-PLASTICS u2)
(define-constant RESOURCE-TYPE-ORGANICS u3)
(define-constant RESOURCE-TYPE-ELECTRONICS u4)
(define-constant RESOURCE-TYPE-TEXTILES u5)

;; Maturity levels for ecosystem assessment
(define-constant MATURITY-NASCENT u1)
(define-constant MATURITY-DEVELOPING u2)
(define-constant MATURITY-ESTABLISHED u3)
(define-constant MATURITY-OPTIMIZED u4)
(define-constant MATURITY-REGENERATIVE u5)

;; Protocol parameters
(define-constant DERIVATIVE-BASE-YIELD u100)
(define-constant MATURITY-MULTIPLIER u20)
(define-constant MIN-STAKE-AMOUNT u1000000) ;; 1 LOOP token (6 decimals)
(define-constant BLOCKS-PER-CYCLE u144) ;; ~1 day

;; ============================================================================
;; DATA VARIABLES
;; ============================================================================

;; Contract administrator
(define-data-var contract-owner principal tx-sender)

;; Protocol state
(define-data-var protocol-paused bool false)
(define-data-var total-derivatives-minted uint u0)
(define-data-var total-recovery-volume uint u0)
(define-data-var treasury-balance uint u0)

;; ============================================================================
;; DATA MAPS
;; ============================================================================

;; Recovery facility registry
(define-map recovery-facilities
    principal
    {
        name: (string-ascii 64),
        resource-type: uint,
        capacity: uint,
        recovery-rate: uint,
        maturity-level: uint,
        registered-at: uint,
        is-active: bool,
        total-recovered: uint
    }
)

;; Resource derivatives (tokenized recovery streams)
(define-map resource-derivatives
    uint
    {
        facility: principal,
        resource-type: uint,
        amount: uint,
        yield-rate: uint,
        created-at: uint,
        maturity-block: uint,
        is-redeemed: bool
    }
)

;; User stakes in the protocol
(define-map user-stakes
    principal
    {
        amount: uint,
        staked-at: uint,
        last-claim-block: uint,
        accumulated-rewards: uint
    }
)

;; Ecosystem maturity scores by region/sector
(define-map ecosystem-scores
    (string-ascii 32)
    {
        maturity-level: uint,
        facilities-count: uint,
        total-capacity: uint,
        last-assessment: uint
    }
)

;; ============================================================================
;; PRIVATE FUNCTIONS
;; ============================================================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Validate resource type
(define-private (is-valid-resource-type (resource-type uint))
    (and (>= resource-type RESOURCE-TYPE-METALS)
         (<= resource-type RESOURCE-TYPE-TEXTILES))
)

;; Validate maturity level
(define-private (is-valid-maturity (level uint))
    (and (>= level MATURITY-NASCENT)
         (<= level MATURITY-REGENERATIVE))
)

;; Calculate derivative yield based on maturity
(define-private (calculate-yield (base-amount uint) (maturity uint))
    (+ base-amount (* base-amount (* maturity MATURITY-MULTIPLIER) (/ u1 u100)))
)

;; Calculate staking rewards
(define-private (calculate-rewards (stake-amount uint) (blocks-elapsed uint))
    (/ (* stake-amount blocks-elapsed) u10000)
)

;; ============================================================================
;; PUBLIC FUNCTIONS
;; ============================================================================

;; Register a new recovery facility
(define-public (register-facility
    (name (string-ascii 64))
    (resource-type uint)
    (capacity uint))
    (let
        (
            (caller tx-sender)
            (existing-facility (map-get? recovery-facilities caller))
        )
        ;; Validations
        (asserts! (is-none existing-facility) ERR-ALREADY-REGISTERED)
        (asserts! (is-valid-resource-type resource-type) ERR-INVALID-RESOURCE-TYPE)
        (asserts! (> capacity u0) ERR-INVALID-AMOUNT)
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)

        ;; Register facility
        (map-set recovery-facilities caller {
            name: name,
            resource-type: resource-type,
            capacity: capacity,
            recovery-rate: u80, ;; Default 80% recovery rate
            maturity-level: MATURITY-NASCENT,
            registered-at: stacks-block-height,
            is-active: true,
            total-recovered: u0
        })

        (ok true)
    )
)

;; Report recovery and mint derivative
(define-public (report-recovery (amount uint))
    (let
        (
            (caller tx-sender)
            (facility (unwrap! (map-get? recovery-facilities caller) ERR-FACILITY-NOT-FOUND))
            (derivative-id (+ (var-get total-derivatives-minted) u1))
            (maturity-level (get maturity-level facility))
            (yield-rate (calculate-yield DERIVATIVE-BASE-YIELD maturity-level))
        )
        ;; Validations
        (asserts! (get is-active facility) ERR-FACILITY-NOT-ACTIVE)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= amount (get capacity facility)) ERR-INVALID-AMOUNT)
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)

        ;; Create derivative NFT
        (try! (nft-mint? resource-derivative derivative-id caller))

        ;; Record derivative data
        (map-set resource-derivatives derivative-id {
            facility: caller,
            resource-type: (get resource-type facility),
            amount: amount,
            yield-rate: yield-rate,
            created-at: stacks-block-height,
            maturity-block: (+ stacks-block-height (* BLOCKS-PER-CYCLE u30)), ;; 30-day maturity
            is-redeemed: false
        })

        ;; Update facility stats
        (map-set recovery-facilities caller
            (merge facility { total-recovered: (+ (get total-recovered facility) amount) }))

        ;; Update protocol stats
        (var-set total-derivatives-minted derivative-id)
        (var-set total-recovery-volume (+ (var-get total-recovery-volume) amount))

        (ok derivative-id)
    )
)

;; Redeem mature derivative for LOOP tokens
(define-public (redeem-derivative (derivative-id uint))
    (let
        (
            (caller tx-sender)
            (owner (unwrap! (nft-get-owner? resource-derivative derivative-id) ERR-DERIVATIVE-NOT-FOUND))
            (derivative (unwrap! (map-get? resource-derivatives derivative-id) ERR-DERIVATIVE-NOT-FOUND))
            (token-amount (* (get amount derivative) (get yield-rate derivative)))
        )
        ;; Validations
        (asserts! (is-eq caller owner) ERR-NOT-AUTHORIZED)
        (asserts! (not (get is-redeemed derivative)) ERR-DERIVATIVE-EXPIRED)
        (asserts! (>= stacks-block-height (get maturity-block derivative)) ERR-DERIVATIVE-EXPIRED)
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)

        ;; Mint LOOP tokens to redeemer
        (try! (ft-mint? loop-token token-amount caller))

        ;; Mark derivative as redeemed
        (map-set resource-derivatives derivative-id
            (merge derivative { is-redeemed: true }))

        (ok token-amount)
    )
)

;; Stake LOOP tokens in protocol
(define-public (stake-tokens (amount uint))
    (let
        (
            (caller tx-sender)
            (existing-stake (default-to
                { amount: u0, staked-at: u0, last-claim-block: u0, accumulated-rewards: u0 }
                (map-get? user-stakes caller)))
        )
        ;; Validations
        (asserts! (>= amount MIN-STAKE-AMOUNT) ERR-INVALID-AMOUNT)
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)

        ;; Transfer tokens to contract
        (try! (ft-transfer? loop-token amount caller (as-contract tx-sender)))

        ;; Update stake record
        (map-set user-stakes caller {
            amount: (+ (get amount existing-stake) amount),
            staked-at: (if (is-eq (get amount existing-stake) u0)
                          stacks-block-height
                          (get staked-at existing-stake)),
            last-claim-block: stacks-block-height,
            accumulated-rewards: (get accumulated-rewards existing-stake)
        })

        (ok true)
    )
)

;; Unstake LOOP tokens
(define-public (unstake-tokens (amount uint))
    (let
        (
            (caller tx-sender)
            (stake (unwrap! (map-get? user-stakes caller) ERR-INSUFFICIENT-BALANCE))
        )
        ;; Validations
        (asserts! (<= amount (get amount stake)) ERR-INSUFFICIENT-BALANCE)
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)

        ;; Transfer tokens back to user
        (try! (as-contract (ft-transfer? loop-token amount tx-sender caller)))

        ;; Update stake record
        (map-set user-stakes caller
            (merge stake { amount: (- (get amount stake) amount) }))

        (ok true)
    )
)

;; Claim staking rewards
(define-public (claim-rewards)
    (let
        (
            (caller tx-sender)
            (stake (unwrap! (map-get? user-stakes caller) ERR-INSUFFICIENT-BALANCE))
            (blocks-elapsed (- stacks-block-height (get last-claim-block stake)))
            (rewards (calculate-rewards (get amount stake) blocks-elapsed))
        )
        ;; Validations
        (asserts! (> rewards u0) ERR-INVALID-AMOUNT)
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)

        ;; Mint reward tokens
        (try! (ft-mint? loop-token rewards caller))

        ;; Update stake record
        (map-set user-stakes caller
            (merge stake {
                last-claim-block: stacks-block-height,
                accumulated-rewards: (+ (get accumulated-rewards stake) rewards)
            }))

        (ok rewards)
    )
)

;; Transfer derivative NFT
(define-public (transfer-derivative (derivative-id uint) (recipient principal))
    (let
        (
            (caller tx-sender)
            (owner (unwrap! (nft-get-owner? resource-derivative derivative-id) ERR-DERIVATIVE-NOT-FOUND))
        )
        ;; Validations
        (asserts! (is-eq caller owner) ERR-NOT-AUTHORIZED)
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)

        ;; Transfer NFT
        (try! (nft-transfer? resource-derivative derivative-id caller recipient))

        (ok true)
    )
)

;; Update facility maturity level (admin only)
(define-public (update-facility-maturity (facility-owner principal) (new-maturity uint))
    (let
        (
            (facility (unwrap! (map-get? recovery-facilities facility-owner) ERR-FACILITY-NOT-FOUND))
        )
        ;; Validations
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-maturity new-maturity) ERR-INVALID-MATURITY)

        ;; Update maturity
        (map-set recovery-facilities facility-owner
            (merge facility { maturity-level: new-maturity }))

        (ok true)
    )
)

;; Update ecosystem score (admin only)
(define-public (update-ecosystem-score
    (region (string-ascii 32))
    (maturity uint)
    (facilities uint)
    (capacity uint))
    (begin
        ;; Validations
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-maturity maturity) ERR-INVALID-MATURITY)

        ;; Update score
        (map-set ecosystem-scores region {
            maturity-level: maturity,
            facilities-count: facilities,
            total-capacity: capacity,
            last-assessment: stacks-block-height
        })

        (ok true)
    )
)

;; Toggle protocol pause (admin only)
(define-public (set-protocol-paused (paused bool))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set protocol-paused paused)
        (ok true)
    )
)

;; Transfer contract ownership (admin only)
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; ============================================================================
;; READ-ONLY FUNCTIONS
;; ============================================================================

;; Get facility details
(define-read-only (get-facility (owner principal))
    (map-get? recovery-facilities owner)
)

;; Get derivative details
(define-read-only (get-derivative (derivative-id uint))
    (map-get? resource-derivatives derivative-id)
)

;; Get derivative owner
(define-read-only (get-derivative-owner (derivative-id uint))
    (nft-get-owner? resource-derivative derivative-id)
)

;; Get user stake
(define-read-only (get-stake (user principal))
    (map-get? user-stakes user)
)

;; Get ecosystem score
(define-read-only (get-ecosystem-score (region (string-ascii 32)))
    (map-get? ecosystem-scores region)
)

;; Get protocol statistics
(define-read-only (get-protocol-stats)
    {
        total-derivatives: (var-get total-derivatives-minted),
        total-recovery-volume: (var-get total-recovery-volume),
        treasury-balance: (var-get treasury-balance),
        is-paused: (var-get protocol-paused)
    }
)

;; Get LOOP token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance loop-token account))
)

;; Get total LOOP supply
(define-read-only (get-total-supply)
    (ok (ft-get-supply loop-token))
)

;; Calculate pending rewards for user
(define-read-only (get-pending-rewards (user principal))
    (let
        (
            (stake (default-to
                { amount: u0, staked-at: u0, last-claim-block: stacks-block-height, accumulated-rewards: u0 }
                (map-get? user-stakes user)))
            (blocks-elapsed (- stacks-block-height (get last-claim-block stake)))
        )
        (ok (calculate-rewards (get amount stake) blocks-elapsed))
    )
)

;; Check if derivative is mature
(define-read-only (is-derivative-mature (derivative-id uint))
    (let
        (
            (derivative (map-get? resource-derivatives derivative-id))
        )
        (match derivative
            d (ok (>= stacks-block-height (get maturity-block d)))
            (err ERR-DERIVATIVE-NOT-FOUND)
        )
    )
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)
