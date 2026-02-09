;; Sports Development Fund - Athlete Funding Contract
;; Enables athletes to raise funds through token sales with investors earning from future winnings

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-campaign-inactive (err u104))
(define-constant err-campaign-active (err u105))
(define-constant err-funding-ended (err u106))
(define-constant err-goal-not-met (err u107))
(define-constant err-goal-already-met (err u108))
(define-constant err-not-athlete (err u109))
(define-constant err-insufficient-balance (err u110))
(define-constant err-no-tokens (err u111))
(define-constant err-invalid-percentage (err u112))
(define-constant err-below-minimum (err u113))
(define-constant err-above-maximum (err u114))
(define-constant err-already-finalized (err u115))

;; Campaign status codes
(define-constant status-funding u1)
(define-constant status-active u2)
(define-constant status-failed u3)
(define-constant status-closed u4)

;; Data Variables
(define-data-var campaign-nonce uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var total-campaigns-created uint u0)
(define-data-var total-funds-raised uint u0)
(define-data-var total-winnings-distributed uint u0)

;; Data Maps
(define-map campaigns
  uint
  {
    athlete: principal,
    campaign-name: (string-ascii 100),
    sport-type: (string-ascii 50),
    funding-goal: uint,
    token-supply: uint,
    token-price: uint,
    tokens-sold: uint,
    total-raised: uint,
    athlete-share-percentage: uint,
    investor-share-percentage: uint,
    minimum-contribution: uint,
    maximum-contribution: uint,
    funding-deadline: uint,
    status: uint,
    total-winnings-received: uint,
    total-distributed: uint,
    created-at: uint,
    finalized-at: uint
  }
)

(define-map token-balances
  { campaign-id: uint, holder: principal }
  { balance: uint }
)

(define-map contributions
  { campaign-id: uint, contributor: principal }
  { amount: uint, tokens-received: uint, timestamp: uint }
)

(define-map winnings-distributions
  uint
  {
    distribution-id: uint,
    campaign-id: uint,
    total-amount: uint,
    athlete-amount: uint,
    investor-pool: uint,
    platform-fee: uint,
    timestamp: uint,
    distributed: bool
  }
)

(define-map investor-claims
  { campaign-id: uint, investor: principal }
  { total-earned: uint, total-claimed: uint, pending-amount: uint }
)

(define-map campaign-investors
  { campaign-id: uint, investor: principal }
  { is-investor: bool }
)

(define-map athlete-campaigns
  principal
  { campaign-count: uint, total-raised: uint, total-winnings: uint }
)

(define-data-var distribution-nonce uint u0)

;; Private Functions
(define-private (calculate-tokens (amount uint) (price uint))
  (/ (* amount u1000000) price)
)

(define-private (calculate-percentage (amount uint) (percentage uint))
  (/ (* amount percentage) u100)
)

(define-private (is-campaign-funding (campaign-id uint))
  (match (map-get? campaigns campaign-id)
    campaign (is-eq (get status campaign) status-funding)
    false
  )
)

(define-private (is-campaign-active (campaign-id uint))
  (match (map-get? campaigns campaign-id)
    campaign (is-eq (get status campaign) status-active)
    false
  )
)

;; Read-only Functions
(define-read-only (get-campaign (campaign-id uint))
  (ok (map-get? campaigns campaign-id))
)

(define-read-only (get-token-balance (campaign-id uint) (holder principal))
  (default-to
    { balance: u0 }
    (map-get? token-balances { campaign-id: campaign-id, holder: holder })
  )
)

(define-read-only (get-contribution (campaign-id uint) (contributor principal))
  (ok (map-get? contributions { campaign-id: campaign-id, contributor: contributor }))
)

(define-read-only (get-investor-claims (campaign-id uint) (investor principal))
  (default-to
    { total-earned: u0, total-claimed: u0, pending-amount: u0 }
    (map-get? investor-claims { campaign-id: campaign-id, investor: investor })
  )
)

(define-read-only (get-platform-stats)
  (ok {
    total-campaigns: (var-get total-campaigns-created),
    total-raised: (var-get total-funds-raised),
    total-distributed: (var-get total-winnings-distributed),
    platform-fee: (var-get platform-fee-percentage)
  })
)

(define-read-only (get-athlete-stats (athlete principal))
  (ok (map-get? athlete-campaigns athlete))
)

(define-read-only (is-investor (campaign-id uint) (investor principal))
  (default-to
    false
    (get is-investor (map-get? campaign-investors { campaign-id: campaign-id, investor: investor }))
  )
)

(define-read-only (calculate-investor-share (campaign-id uint) (investor principal) (winning-amount uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
      (token-balance (get balance (get-token-balance campaign-id investor)))
      (total-tokens (get tokens-sold campaign))
      (investor-pool (calculate-percentage winning-amount (get investor-share-percentage campaign)))
    )
    (if (is-eq total-tokens u0)
      (ok u0)
      (ok (/ (* investor-pool token-balance) total-tokens))
    )
  )
)

;; Public Functions
(define-public (create-campaign
  (campaign-name (string-ascii 100))
  (sport-type (string-ascii 50))
  (funding-goal uint)
  (token-supply uint)
  (token-price uint)
  (athlete-share uint)
  (investor-share uint)
  (min-contribution uint)
  (max-contribution uint)
  (funding-period uint)
  )
  (let
    (
      (campaign-id (+ (var-get campaign-nonce) u1))
      (deadline (+ burn-block-height funding-period))
    )
    (asserts! (> funding-goal u0) err-invalid-amount)
    (asserts! (> token-supply u0) err-invalid-amount)
    (asserts! (> token-price u0) err-invalid-amount)
    (asserts! (is-eq (+ athlete-share investor-share) u100) err-invalid-percentage)
    (asserts! (<= min-contribution max-contribution) err-invalid-amount)
    
    (map-set campaigns campaign-id {
      athlete: tx-sender,
      campaign-name: campaign-name,
      sport-type: sport-type,
      funding-goal: funding-goal,
      token-supply: token-supply,
      token-price: token-price,
      tokens-sold: u0,
      total-raised: u0,
      athlete-share-percentage: athlete-share,
      investor-share-percentage: investor-share,
      minimum-contribution: min-contribution,
      maximum-contribution: max-contribution,
      funding-deadline: deadline,
      status: status-funding,
      total-winnings-received: u0,
      total-distributed: u0,
      created-at: burn-block-height,
      finalized-at: u0
    })
    
    (var-set campaign-nonce campaign-id)
    (var-set total-campaigns-created (+ (var-get total-campaigns-created) u1))
    
    (match (map-get? athlete-campaigns tx-sender)
      existing (map-set athlete-campaigns tx-sender {
        campaign-count: (+ (get campaign-count existing) u1),
        total-raised: (get total-raised existing),
        total-winnings: (get total-winnings existing)
      })
      (map-set athlete-campaigns tx-sender {
        campaign-count: u1,
        total-raised: u0,
        total-winnings: u0
      })
    )
    
    (ok campaign-id)
  )
)

(define-public (contribute (campaign-id uint) (amount uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
      (tokens-to-receive (calculate-tokens amount (get token-price campaign)))
      (new-tokens-sold (+ (get tokens-sold campaign) tokens-to-receive))
      (new-total-raised (+ (get total-raised campaign) amount))
    )
    (asserts! (is-eq (get status campaign) status-funding) err-campaign-inactive)
    (asserts! (<= burn-block-height (get funding-deadline campaign)) err-funding-ended)
    (asserts! (>= amount (get minimum-contribution campaign)) err-below-minimum)
    (asserts! (<= amount (get maximum-contribution campaign)) err-above-maximum)
    (asserts! (<= new-tokens-sold (get token-supply campaign)) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set token-balances
      { campaign-id: campaign-id, holder: tx-sender }
      { balance: (+ tokens-to-receive (get balance (get-token-balance campaign-id tx-sender))) }
    )
    
    (map-set contributions
      { campaign-id: campaign-id, contributor: tx-sender }
      {
        amount: (+ amount (default-to u0 (get amount (map-get? contributions { campaign-id: campaign-id, contributor: tx-sender })))),
        tokens-received: (+ tokens-to-receive (default-to u0 (get tokens-received (map-get? contributions { campaign-id: campaign-id, contributor: tx-sender })))),
        timestamp: burn-block-height
      }
    )
    
    (map-set campaign-investors
      { campaign-id: campaign-id, investor: tx-sender }
      { is-investor: true }
    )
    
    (map-set campaigns campaign-id (merge campaign {
      tokens-sold: new-tokens-sold,
      total-raised: new-total-raised
    }))
    
    (var-set total-funds-raised (+ (var-get total-funds-raised) amount))
    
    (ok tokens-to-receive)
  )
)

(define-public (finalize-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
    )
    (asserts! (is-eq (get athlete campaign) tx-sender) err-not-athlete)
    (asserts! (is-eq (get status campaign) status-funding) err-campaign-inactive)
    (asserts! (> burn-block-height (get funding-deadline campaign)) err-campaign-active)
    
    (if (>= (get total-raised campaign) (get funding-goal campaign))
      (begin
        (map-set campaigns campaign-id (merge campaign {
          status: status-active,
          finalized-at: burn-block-height
        }))
        (match (map-get? athlete-campaigns tx-sender)
          existing (map-set athlete-campaigns tx-sender {
            campaign-count: (get campaign-count existing),
            total-raised: (+ (get total-raised existing) (get total-raised campaign)),
            total-winnings: (get total-winnings existing)
          })
          true
        )
        (ok true)
      )
      (begin
        (map-set campaigns campaign-id (merge campaign {
          status: status-failed,
          finalized-at: burn-block-height
        }))
        (ok false)
      )
    )
  )
)

(define-public (report-winnings (campaign-id uint) (winning-amount uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
      (distribution-id (+ (var-get distribution-nonce) u1))
      (platform-fee (calculate-percentage winning-amount (var-get platform-fee-percentage)))
      (amount-after-fee (- winning-amount platform-fee))
      (athlete-amount (calculate-percentage amount-after-fee (get athlete-share-percentage campaign)))
      (investor-pool (calculate-percentage amount-after-fee (get investor-share-percentage campaign)))
    )
    (asserts! (is-eq (get athlete campaign) tx-sender) err-not-athlete)
    (asserts! (is-eq (get status campaign) status-active) err-campaign-inactive)
    (asserts! (> winning-amount u0) err-invalid-amount)
    
    (map-set winnings-distributions distribution-id {
      distribution-id: distribution-id,
      campaign-id: campaign-id,
      total-amount: winning-amount,
      athlete-amount: athlete-amount,
      investor-pool: investor-pool,
      platform-fee: platform-fee,
      timestamp: burn-block-height,
      distributed: false
    })
    
    (map-set campaigns campaign-id (merge campaign {
      total-winnings-received: (+ (get total-winnings-received campaign) winning-amount),
      total-distributed: (+ (get total-distributed campaign) investor-pool)
    }))
    
    (var-set distribution-nonce distribution-id)
    (var-set total-winnings-distributed (+ (var-get total-winnings-distributed) winning-amount))
    
    (match (map-get? athlete-campaigns tx-sender)
      existing (map-set athlete-campaigns tx-sender {
        campaign-count: (get campaign-count existing),
        total-raised: (get total-raised existing),
        total-winnings: (+ (get total-winnings existing) winning-amount)
      })
      true
    )
    
    (ok distribution-id)
  )
)

(define-public (claim-earnings (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
      (token-balance (get balance (get-token-balance campaign-id tx-sender)))
      (total-tokens (get tokens-sold campaign))
      (total-pool (get total-distributed campaign))
      (investor-share (if (is-eq total-tokens u0)
        u0
        (/ (* total-pool token-balance) total-tokens)
      ))
      (current-claims (get-investor-claims campaign-id tx-sender))
      (already-claimed (get total-claimed current-claims))
      (claimable (if (> investor-share already-claimed)
        (- investor-share already-claimed)
        u0
      ))
    )
    (asserts! (> token-balance u0) err-no-tokens)
    (asserts! (> claimable u0) err-insufficient-balance)
    
    (try! (as-contract (stx-transfer? claimable tx-sender tx-sender)))
    
    (map-set investor-claims
      { campaign-id: campaign-id, investor: tx-sender }
      {
        total-earned: investor-share,
        total-claimed: (+ already-claimed claimable),
        pending-amount: u0
      }
    )
    
    (ok claimable)
  )
)

(define-public (refund-contribution (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
      (contribution (unwrap! (map-get? contributions { campaign-id: campaign-id, contributor: tx-sender }) err-not-found))
      (refund-amount (get amount contribution))
    )
    (asserts! (is-eq (get status campaign) status-failed) err-campaign-active)
    (asserts! (> refund-amount u0) err-invalid-amount)
    
    (try! (as-contract (stx-transfer? refund-amount tx-sender tx-sender)))
    
    (map-delete contributions { campaign-id: campaign-id, contributor: tx-sender })
    (map-delete token-balances { campaign-id: campaign-id, holder: tx-sender })
    
    (ok refund-amount)
  )
)

(define-public (close-campaign (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
    )
    (asserts! (is-eq (get athlete campaign) tx-sender) err-not-athlete)
    (asserts! (is-eq (get status campaign) status-active) err-campaign-inactive)
    
    (map-set campaigns campaign-id (merge campaign {
      status: status-closed
    }))
    
    (ok true)
  )
)

(define-public (withdraw-athlete-funds (campaign-id uint))
  (let
    (
      (campaign (unwrap! (map-get? campaigns campaign-id) err-not-found))
      (withdraw-amount (get total-raised campaign))
    )
    (asserts! (is-eq (get athlete campaign) tx-sender) err-not-athlete)
    (asserts! (is-eq (get status campaign) status-active) err-campaign-inactive)
    (asserts! (> withdraw-amount u0) err-invalid-amount)
    
    (try! (as-contract (stx-transfer? withdraw-amount tx-sender tx-sender)))
    
    (ok withdraw-amount)
  )
)

(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-percentage)
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

;; title: athlete-funding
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

