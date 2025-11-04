;; lootbox-retrospective
;; Awards badges for perfectly unnecessary detours
;; A gamified reward system that tracks achievements and distributes badges

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-claimed (err u202))
(define-constant err-insufficient-score (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-badge (err u205))
(define-constant err-max-badges-reached (err u206))
(define-constant err-cooldown-active (err u207))

;; Badge Types
(define-constant badge-bronze u1)
(define-constant badge-silver u2)
(define-constant badge-gold u3)
(define-constant badge-platinum u4)
(define-constant badge-legendary u5)

;; Achievement Tiers
(define-constant tier-novice u1)
(define-constant tier-intermediate u2)
(define-constant tier-advanced u3)
(define-constant tier-expert u4)
(define-constant tier-master u5)

;; Reward multipliers
(define-constant multiplier-detour u2)
(define-constant multiplier-combo u3)
(define-constant multiplier-streak u5)

;; Data Variables
(define-data-var badge-counter uint u0)
(define-data-var total-badges-awarded uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var reward-pool uint u1000000)

;; Data Maps
(define-map badges
  { badge-id: uint }
  {
    owner: principal,
    badge-type: uint,
    achievement-name: (string-ascii 50),
    description: (string-ascii 200),
    awarded-at: uint,
    rarity-score: uint,
    metadata-uri: (string-ascii 256)
  }
)

(define-map user-profiles
  { user: principal }
  {
    total-badges: uint,
    reputation-score: uint,
    current-tier: uint,
    total-detours: uint,
    longest-streak: uint,
    total-rewards: uint,
    last-claim: uint,
    badges-list: (list 50 uint)
  }
)

(define-map badge-definitions
  { badge-type: uint }
  {
    name: (string-ascii 50),
    min-score: uint,
    reward-amount: uint,
    rarity-multiplier: uint
  }
)

(define-map achievements
  { achievement-id: uint }
  {
    name: (string-ascii 50),
    description: (string-ascii 200),
    required-detours: uint,
    required-streak: uint,
    badge-type: uint,
    is-active: bool
  }
)

(define-map user-achievements
  { user: principal, achievement-id: uint }
  { claimed: bool, claimed-at: uint }
)

;; Private Functions

(define-private (calculate-reputation-score (detours uint) (streak uint) (badge-count uint))
  (+ (* detours multiplier-detour)
     (* streak multiplier-streak)
     (* badge-count u10))
)

(define-private (determine-tier (reputation uint))
  (if (>= reputation u10000)
    tier-master
    (if (>= reputation u5000)
      tier-expert
      (if (>= reputation u2000)
        tier-advanced
        (if (>= reputation u500)
          tier-intermediate
          tier-novice
        )
      )
    )
  )
)

(define-private (calculate-reward (badge-type uint) (reputation uint))
  (let (
    (base-reward (default-to u100 (get reward-amount (map-get? badge-definitions { badge-type: badge-type }))))
    (multiplier (default-to u1 (get rarity-multiplier (map-get? badge-definitions { badge-type: badge-type }))))
  )
    (* base-reward multiplier)
  )
)

(define-private (update-user-streak (user principal) (increment bool))
  (let (
    (profile (unwrap-panic (get-user-profile user)))
    (current-streak (get longest-streak profile))
  )
    (if increment
      (map-set user-profiles
        { user: user }
        (merge profile { longest-streak: (+ current-streak u1) })
      )
      (map-set user-profiles
        { user: user }
        (merge profile { longest-streak: u0 })
      )
    )
  )
)

(define-private (add-badge-to-profile (user principal) (badge-id uint))
  (let (
    (profile (default-to
      {
        total-badges: u0,
        reputation-score: u0,
        current-tier: tier-novice,
        total-detours: u0,
        longest-streak: u0,
        total-rewards: u0,
        last-claim: u0,
        badges-list: (list)
      }
      (map-get? user-profiles { user: user })
    ))
    (current-badges (get badges-list profile))
  )
    (map-set user-profiles
      { user: user }
      (merge profile {
        total-badges: (+ (get total-badges profile) u1),
        badges-list: (unwrap-panic (as-max-len? (append current-badges badge-id) u50))
      })
    )
  )
)

;; Read-only Functions

(define-read-only (get-badge (badge-id uint))
  (map-get? badges { badge-id: badge-id })
)

(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

(define-read-only (get-badge-definition (badge-type uint))
  (map-get? badge-definitions { badge-type: badge-type })
)

(define-read-only (get-achievement (achievement-id uint))
  (map-get? achievements { achievement-id: achievement-id })
)

(define-read-only (has-claimed-achievement (user principal) (achievement-id uint))
  (match (map-get? user-achievements { user: user, achievement-id: achievement-id })
    claim-data (get claimed claim-data)
    false
  )
)

(define-read-only (get-total-badges)
  (var-get total-badges-awarded)
)

(define-read-only (get-reward-pool)
  (var-get reward-pool)
)

(define-read-only (can-claim-reward (user principal))
  (let (
    (profile (default-to
      {
        total-badges: u0,
        reputation-score: u0,
        current-tier: tier-novice,
        total-detours: u0,
        longest-streak: u0,
        total-rewards: u0,
        last-claim: u0,
        badges-list: (list)
      }
      (get-user-profile user)
    ))
  )
    (> (- stacks-block-height (get last-claim profile)) u144)
  )
)

(define-read-only (get-user-tier (user principal))
  (match (get-user-profile user)
    profile (get current-tier profile)
    tier-novice
  )
)

;; Public Functions

(define-public (initialize-badge-types)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set badge-definitions
      { badge-type: badge-bronze }
      { name: "Bronze Detour", min-score: u100, reward-amount: u100, rarity-multiplier: u1 }
    )
    (map-set badge-definitions
      { badge-type: badge-silver }
      { name: "Silver Detour", min-score: u500, reward-amount: u250, rarity-multiplier: u2 }
    )
    (map-set badge-definitions
      { badge-type: badge-gold }
      { name: "Gold Detour", min-score: u1000, reward-amount: u500, rarity-multiplier: u3 }
    )
    (map-set badge-definitions
      { badge-type: badge-platinum }
      { name: "Platinum Detour", min-score: u5000, reward-amount: u1000, rarity-multiplier: u5 }
    )
    (map-set badge-definitions
      { badge-type: badge-legendary }
      { name: "Legendary Detour", min-score: u10000, reward-amount: u2500, rarity-multiplier: u10 }
    )
    
    (ok true)
  )
)

(define-public (award-badge
  (recipient principal)
  (badge-type uint)
  (achievement-name (string-ascii 50))
  (description (string-ascii 200))
  (rarity-score uint)
  (metadata-uri (string-ascii 256))
)
  (let (
    (badge-id (+ (var-get badge-counter) u1))
    (profile (default-to
      {
        total-badges: u0,
        reputation-score: u0,
        current-tier: tier-novice,
        total-detours: u0,
        longest-streak: u0,
        total-rewards: u0,
        last-claim: u0,
        badges-list: (list)
      }
      (get-user-profile recipient)
    ))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= badge-type badge-bronze) (<= badge-type badge-legendary)) err-invalid-badge)
    
    (map-set badges
      { badge-id: badge-id }
      {
        owner: recipient,
        badge-type: badge-type,
        achievement-name: achievement-name,
        description: description,
        awarded-at: stacks-block-height,
        rarity-score: rarity-score,
        metadata-uri: metadata-uri
      }
    )
    
    (add-badge-to-profile recipient badge-id)
    (var-set badge-counter badge-id)
    (var-set total-badges-awarded (+ (var-get total-badges-awarded) u1))
    
    (ok badge-id)
  )
)

(define-public (record-detour (user principal))
  (let (
    (profile (default-to
      {
        total-badges: u0,
        reputation-score: u0,
        current-tier: tier-novice,
        total-detours: u0,
        longest-streak: u0,
        total-rewards: u0,
        last-claim: u0,
        badges-list: (list)
      }
      (get-user-profile user)
    ))
    (new-detours (+ (get total-detours profile) u1))
    (new-reputation (calculate-reputation-score
      new-detours
      (get longest-streak profile)
      (get total-badges profile)
    ))
  )
    (map-set user-profiles
      { user: user }
      (merge profile {
        total-detours: new-detours,
        reputation-score: new-reputation,
        current-tier: (determine-tier new-reputation)
      })
    )
    
    (ok true)
  )
)

(define-public (claim-achievement-reward (achievement-id uint))
  (let (
    (achievement-data (unwrap! (get-achievement achievement-id) err-not-found))
    (profile (unwrap! (get-user-profile tx-sender) err-not-found))
    (reward (calculate-reward (get badge-type achievement-data) (get reputation-score profile)))
  )
    (asserts! (not (has-claimed-achievement tx-sender achievement-id)) err-already-claimed)
    (asserts! (>= (get total-detours profile) (get required-detours achievement-data)) err-insufficient-score)
    (asserts! (>= (get longest-streak profile) (get required-streak achievement-data)) err-insufficient-score)
    (asserts! (can-claim-reward tx-sender) err-cooldown-active)
    
    (map-set user-achievements
      { user: tx-sender, achievement-id: achievement-id }
      { claimed: true, claimed-at: stacks-block-height }
    )
    
    (map-set user-profiles
      { user: tx-sender }
      (merge profile {
        total-rewards: (+ (get total-rewards profile) reward),
        last-claim: stacks-block-height
      })
    )
    
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward))
    
    (ok reward)
  )
)

(define-public (create-achievement
  (achievement-id uint)
  (name (string-ascii 50))
  (description (string-ascii 200))
  (required-detours uint)
  (required-streak uint)
  (badge-type uint)
)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set achievements
      { achievement-id: achievement-id }
      {
        name: name,
        description: description,
        required-detours: required-detours,
        required-streak: required-streak,
        badge-type: badge-type,
        is-active: true
      }
    )
    
    (ok true)
  )
)

(define-public (update-streak (user principal) (success bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (update-user-streak user success)
    (ok true)
  )
)

(define-public (fund-reward-pool (amount uint))
  (begin
    (var-set reward-pool (+ (var-get reward-pool) amount))
    (ok true)
  )
)

(define-public (withdraw-from-pool (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount (var-get reward-pool)) err-insufficient-score)
    (var-set reward-pool (- (var-get reward-pool) amount))
    (ok true)
  )
)

;; title: lootbox-retrospective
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

