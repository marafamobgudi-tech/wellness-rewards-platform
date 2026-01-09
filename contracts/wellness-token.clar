;; Wellness Rewards Platform Smart Contract
;; A tokenized health and wellness incentive system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-not-found (err u105))
(define-constant err-invalid-activity (err u106))
(define-constant err-daily-limit-reached (err u107))
(define-constant err-merchant-not-approved (err u108))
(define-constant err-product-unavailable (err u109))
(define-constant err-goal-not-active (err u110))
(define-constant err-invalid-parameters (err u111))
(define-constant err-contract-paused (err u112))

;; Token configuration
(define-constant token-name "Wellness Token")
(define-constant token-symbol "WELL")
(define-constant token-decimals u6)
(define-constant max-supply u1000000000000) ;; 1 million tokens with 6 decimals

;; Activity types
(define-constant activity-exercise u1)
(define-constant activity-meditation u2)
(define-constant activity-nutrition u3)
(define-constant activity-sleep u4)
(define-constant activity-hydration u5)

;; Data variables
(define-data-var total-supply uint u0)
(define-data-var platform-paused bool false)
(define-data-var next-activity-id uint u1)
(define-data-var next-goal-id uint u1)
(define-data-var next-product-id uint u1)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var total-fees-collected uint u0)

;; Activity reward rates (tokens per unit)
(define-data-var exercise-reward uint u100) ;; per 30 minutes
(define-data-var meditation-reward uint u75) ;; per 20 minutes
(define-data-var nutrition-reward uint u50) ;; per healthy meal
(define-data-var sleep-reward uint u80) ;; per 8 hours
(define-data-var hydration-reward uint u25) ;; per 2 liters

;; Daily activity limits
(define-data-var max-daily-activities uint u10)

;; Data maps
(define-map token-balances principal uint)
(define-map user-profiles 
  principal 
  {
    total-earned: uint,
    total-spent: uint,
    total-activities: uint,
    current-streak: uint,
    last-activity-day: uint,
    registration-block: uint,
    is-active: bool
  }
)

(define-map activity-logs
  uint
  {
    user: principal,
    activity-type: uint,
    value: uint,
    block-height: uint,
    validated: bool,
    tokens-earned: uint,
    validator: (optional principal)
  }
)

(define-map daily-activity-count
  {user: principal, day: uint}
  uint
)

(define-map wellness-goals
  uint
  {
    user: principal,
    goal-type: uint,
    target-value: uint,
    current-progress: uint,
    reward-amount: uint,
    start-block: uint,
    deadline-block: uint,
    completed: bool,
    active: bool
  }
)

(define-map merchant-profiles
  principal
  {
    business-name: (string-ascii 50),
    approved: bool,
    total-redemptions: uint,
    total-revenue: uint,
    settlement-balance: uint,
    registration-block: uint
  }
)

(define-map product-catalog
  uint
  {
    merchant: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    price: uint,
    available: bool,
    total-redeemed: uint
  }
)

(define-map redemption-records
  {user: principal, product-id: uint, block: uint}
  {
    tokens-spent: uint,
    fulfilled: bool
  }
)

(define-map admin-roles
  principal
  bool
)

;; Private functions
(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-admin)
  (or (is-contract-owner)
      (default-to false (map-get? admin-roles tx-sender)))
)

(define-private (get-current-day)
  (/ stacks-block-height u144) ;; Approximate days (144 blocks per day)
)

(define-private (mint-tokens (recipient principal) (amount uint))
  (let
    (
      (current-balance (get-balance recipient))
      (new-balance (+ current-balance amount))
      (new-supply (+ (var-get total-supply) amount))
    )
    (if (<= new-supply max-supply)
      (begin
        (map-set token-balances recipient new-balance)
        (var-set total-supply new-supply)
        (ok true)
      )
      err-invalid-amount
    )
  )
)

(define-private (burn-tokens (holder principal) (amount uint))
  (let
    (
      (current-balance (get-balance holder))
    )
    (if (>= current-balance amount)
      (begin
        (map-set token-balances holder (- current-balance amount))
        (var-set total-supply (- (var-get total-supply) amount))
        (ok true)
      )
      err-insufficient-balance
    )
  )
)

(define-private (calculate-activity-reward (activity-type uint) (value uint))
  (if (is-eq activity-type activity-exercise)
    (* (var-get exercise-reward) value)
    (if (is-eq activity-type activity-meditation)
      (* (var-get meditation-reward) value)
      (if (is-eq activity-type activity-nutrition)
        (* (var-get nutrition-reward) value)
        (if (is-eq activity-type activity-sleep)
          (* (var-get sleep-reward) value)
          (if (is-eq activity-type activity-hydration)
            (* (var-get hydration-reward) value)
            u0
          )
        )
      )
    )
  )
)

(define-private (update-streak (user principal))
  (let
    (
      (profile (unwrap! (map-get? user-profiles user) false))
      (current-day (get-current-day))
      (last-day (get last-activity-day profile))
    )
    (if (is-eq (+ last-day u1) current-day)
      (map-set user-profiles user (merge profile {current-streak: (+ (get current-streak profile) u1), last-activity-day: current-day}))
      (if (is-eq last-day current-day)
        true
        (map-set user-profiles user (merge profile {current-streak: u1, last-activity-day: current-day}))
      )
    )
    true
  )
)

;; Public functions

;; Initialize user profile
(define-public (register-user)
  (let
    (
      (existing-profile (map-get? user-profiles tx-sender))
    )
    (if (is-none existing-profile)
      (begin
        (map-set user-profiles tx-sender {
          total-earned: u0,
          total-spent: u0,
          total-activities: u0,
          current-streak: u0,
          last-activity-day: u0,
          registration-block: stacks-block-height,
          is-active: true
        })
        (ok true)
      )
      err-already-exists
    )
  )
)

;; Log wellness activity
(define-public (log-activity (activity-type uint) (value uint))
  (let
    (
      (activity-id (var-get next-activity-id))
      (current-day (get-current-day))
      (daily-count (default-to u0 (map-get? daily-activity-count {user: tx-sender, day: current-day})))
      (profile (unwrap! (map-get? user-profiles tx-sender) err-not-found))
      (reward-amount (calculate-activity-reward activity-type value))
    )
    (asserts! (not (var-get platform-paused)) err-contract-paused)
    (asserts! (< daily-count (var-get max-daily-activities)) err-daily-limit-reached)
    (asserts! (> value u0) err-invalid-amount)
    (asserts! (and (>= activity-type u1) (<= activity-type u5)) err-invalid-activity)
    
    ;; Create activity log
    (map-set activity-logs activity-id {
      user: tx-sender,
      activity-type: activity-type,
      value: value,
      block-height: stacks-block-height,
      validated: true,
      tokens-earned: reward-amount,
      validator: none
    })
    
    ;; Update daily count
    (map-set daily-activity-count {user: tx-sender, day: current-day} (+ daily-count u1))
    
    ;; Mint reward tokens
    (try! (mint-tokens tx-sender reward-amount))
    
    ;; Update user profile
    (map-set user-profiles tx-sender (merge profile {
      total-earned: (+ (get total-earned profile) reward-amount),
      total-activities: (+ (get total-activities profile) u1)
    }))
    
    ;; Update streak
    (update-streak tx-sender)
    
    ;; Increment activity ID
    (var-set next-activity-id (+ activity-id u1))
    
    (ok activity-id)
  )
)

;; Create wellness goal
(define-public (create-goal (goal-type uint) (target-value uint) (reward-amount uint) (duration-blocks uint))
  (let
    (
      (goal-id (var-get next-goal-id))
      (profile (unwrap! (map-get? user-profiles tx-sender) err-not-found))
    )
    (asserts! (> target-value u0) err-invalid-parameters)
    (asserts! (> duration-blocks u0) err-invalid-parameters)
    (asserts! (and (>= goal-type u1) (<= goal-type u5)) err-invalid-activity)
    
    (map-set wellness-goals goal-id {
      user: tx-sender,
      goal-type: goal-type,
      target-value: target-value,
      current-progress: u0,
      reward-amount: reward-amount,
      start-block: stacks-block-height,
      deadline-block: (+ stacks-block-height duration-blocks),
      completed: false,
      active: true
    })
    
    (var-set next-goal-id (+ goal-id u1))
    (ok goal-id)
  )
)

;; Update goal progress
(define-public (update-goal-progress (goal-id uint) (progress-amount uint))
  (let
    (
      (goal (unwrap! (map-get? wellness-goals goal-id) err-not-found))
      (new-progress (+ (get current-progress goal) progress-amount))
    )
    (asserts! (is-eq (get user goal) tx-sender) err-not-authorized)
    (asserts! (get active goal) err-goal-not-active)
    (asserts! (not (get completed goal)) err-already-exists)
    (asserts! (<= stacks-block-height (get deadline-block goal)) err-invalid-parameters)
    
    (if (>= new-progress (get target-value goal))
      (begin
        ;; Goal completed - award bonus
        (try! (mint-tokens tx-sender (get reward-amount goal)))
        (map-set wellness-goals goal-id (merge goal {
          current-progress: new-progress,
          completed: true,
          active: false
        }))
        (ok true)
      )
      (begin
        ;; Update progress
        (map-set wellness-goals goal-id (merge goal {current-progress: new-progress}))
        (ok false)
      )
    )
  )
)

;; Transfer tokens
(define-public (transfer (amount uint) (recipient principal))
  (let
    (
      (sender-balance (get-balance tx-sender))
    )
    (asserts! (not (var-get platform-paused)) err-contract-paused)
    (asserts! (>= sender-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (burn-tokens tx-sender amount))
    (try! (mint-tokens recipient amount))
    (ok true)
  )
)

;; Register as merchant
(define-public (register-merchant (business-name (string-ascii 50)))
  (let
    (
      (existing-merchant (map-get? merchant-profiles tx-sender))
    )
    (asserts! (is-none existing-merchant) err-already-exists)
    
    (map-set merchant-profiles tx-sender {
      business-name: business-name,
      approved: false,
      total-redemptions: u0,
      total-revenue: u0,
      settlement-balance: u0,
      registration-block: stacks-block-height
    })
    (ok true)
  )
)

;; Add product to catalog (merchant only)
(define-public (add-product (name (string-ascii 100)) (description (string-ascii 500)) (price uint))
  (let
    (
      (product-id (var-get next-product-id))
      (merchant (unwrap! (map-get? merchant-profiles tx-sender) err-not-found))
    )
    (asserts! (get approved merchant) err-merchant-not-approved)
    (asserts! (> price u0) err-invalid-amount)
    
    (map-set product-catalog product-id {
      merchant: tx-sender,
      name: name,
      description: description,
      price: price,
      available: true,
      total-redeemed: u0
    })
    
    (var-set next-product-id (+ product-id u1))
    (ok product-id)
  )
)

;; Redeem tokens for product
(define-public (redeem-product (product-id uint))
  (let
    (
      (product (unwrap! (map-get? product-catalog product-id) err-not-found))
      (price (get price product))
      (merchant (get merchant product))
      (user-balance (get-balance tx-sender))
      (user-profile (unwrap! (map-get? user-profiles tx-sender) err-not-found))
      (merchant-profile (unwrap! (map-get? merchant-profiles merchant) err-not-found))
      (platform-fee (/ (* price (var-get platform-fee-percentage)) u100))
      (merchant-amount (- price platform-fee))
    )
    (asserts! (not (var-get platform-paused)) err-contract-paused)
    (asserts! (get available product) err-product-unavailable)
    (asserts! (>= user-balance price) err-insufficient-balance)
    
    ;; Burn tokens from user
    (try! (burn-tokens tx-sender price))
    
    ;; Credit merchant settlement balance
    (map-set merchant-profiles merchant (merge merchant-profile {
      total-redemptions: (+ (get total-redemptions merchant-profile) u1),
      total-revenue: (+ (get total-revenue merchant-profile) merchant-amount),
      settlement-balance: (+ (get settlement-balance merchant-profile) merchant-amount)
    }))
    
    ;; Collect platform fee
    (var-set total-fees-collected (+ (var-get total-fees-collected) platform-fee))
    
    ;; Update user profile
    (map-set user-profiles tx-sender (merge user-profile {
      total-spent: (+ (get total-spent user-profile) price)
    }))
    
    ;; Update product stats
    (map-set product-catalog product-id (merge product {
      total-redeemed: (+ (get total-redeemed product) u1)
    }))
    
    ;; Record redemption
    (map-set redemption-records {user: tx-sender, product-id: product-id, block: stacks-block-height} {
      tokens-spent: price,
      fulfilled: false
    })
    
    (ok true)
  )
)

;; Admin: Approve merchant
(define-public (approve-merchant (merchant principal))
  (let
    (
      (merchant-profile (unwrap! (map-get? merchant-profiles merchant) err-not-found))
    )
    (asserts! (is-admin) err-not-authorized)
    
    (map-set merchant-profiles merchant (merge merchant-profile {approved: true}))
    (ok true)
  )
)

;; Admin: Set activity reward rate
(define-public (set-activity-reward (activity-type uint) (reward uint))
  (begin
    (asserts! (is-admin) err-not-authorized)
    (asserts! (and (>= activity-type u1) (<= activity-type u5)) err-invalid-activity)
    
    (if (is-eq activity-type activity-exercise)
      (var-set exercise-reward reward)
      (if (is-eq activity-type activity-meditation)
        (var-set meditation-reward reward)
        (if (is-eq activity-type activity-nutrition)
          (var-set nutrition-reward reward)
          (if (is-eq activity-type activity-sleep)
            (var-set sleep-reward reward)
            (if (is-eq activity-type activity-hydration)
              (var-set hydration-reward reward)
              false
            )
          )
        )
      )
    )
    (ok true)
  )
)

;; Admin: Add admin role
(define-public (add-admin (new-admin principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (map-set admin-roles new-admin true)
    (ok true)
  )
)

;; Admin: Toggle platform pause
(define-public (toggle-pause)
  (begin
    (asserts! (is-admin) err-not-authorized)
    (var-set platform-paused (not (var-get platform-paused)))
    (ok (var-get platform-paused))
  )
)

;; Admin: Withdraw platform fees
(define-public (withdraw-fees (recipient principal))
  (let
    (
      (fees (var-get total-fees-collected))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (> fees u0) err-invalid-amount)
    
    (try! (mint-tokens recipient fees))
    (var-set total-fees-collected u0)
    (ok fees)
  )
)

;; Read-only functions

(define-read-only (get-balance (account principal))
  (default-to u0 (map-get? token-balances account))
)

(define-read-only (get-total-supply)
  (ok (var-get total-supply))
)

(define-read-only (get-name)
  (ok token-name)
)

(define-read-only (get-symbol)
  (ok token-symbol)
)

(define-read-only (get-decimals)
  (ok token-decimals)
)

(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-profiles user))
)

(define-read-only (get-activity-log (activity-id uint))
  (ok (map-get? activity-logs activity-id))
)

(define-read-only (get-daily-activity-count (user principal) (day uint))
  (ok (default-to u0 (map-get? daily-activity-count {user: user, day: day})))
)

(define-read-only (get-goal (goal-id uint))
  (ok (map-get? wellness-goals goal-id))
)

(define-read-only (get-merchant-profile (merchant principal))
  (ok (map-get? merchant-profiles merchant))
)

(define-read-only (get-product (product-id uint))
  (ok (map-get? product-catalog product-id))
)

(define-read-only (get-activity-reward-rate (activity-type uint))
  (ok 
    (if (is-eq activity-type activity-exercise)
      (var-get exercise-reward)
      (if (is-eq activity-type activity-meditation)
        (var-get meditation-reward)
        (if (is-eq activity-type activity-nutrition)
          (var-get nutrition-reward)
          (if (is-eq activity-type activity-sleep)
            (var-get sleep-reward)
            (if (is-eq activity-type activity-hydration)
              (var-get hydration-reward)
              u0
            )
          )
        )
      )
    )
  )
)

(define-read-only (is-platform-paused)
  (ok (var-get platform-paused))
)

(define-read-only (get-platform-fees)
  (ok (var-get total-fees-collected))
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; title: wellness-token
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

