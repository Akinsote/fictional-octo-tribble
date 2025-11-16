;; StellarForge - Cosmic Mining and Exploration Protocol
;; A space-themed DeFi protocol featuring:
;; - Stellar credits and cosmic expedition badges
;; - Galactic council governance system
;; - Asteroid mining and stardust accumulation
;; - Multi-commander authorization
;; - Interstellar resource management

;; ===================================
;; CONSTANTS AND ERROR CODES
;; ===================================

;; Error codes
(define-constant ERR-ACCESS-DENIED (err u100))
(define-constant ERR-RESOURCE-EXISTS (err u101))
(define-constant ERR-RESOURCE-MISSING (err u102))
(define-constant ERR-INVALID-QUANTITY (err u103))
(define-constant ERR-DEPLETED-RESERVES (err u104))
(define-constant ERR-INVALID-COORDINATES (err u105))
(define-constant ERR-SYSTEM-OFFLINE (err u106))
(define-constant ERR-INVALID-MISSION (err u107))
(define-constant ERR-MISSION-EXPIRED (err u108))
(define-constant ERR-MISSION-LOGGED (err u109))
(define-constant ERR-MIN-MISSION-TIME (err u110))
(define-constant ERR-NOT-AUTHORIZED (err u111))

;; System constants
(define-constant FLEET-COMMANDER tx-sender)
(define-constant STELLAR-DECIMALS u8)
(define-constant MIN-MISSION-TIME u1440) ;; ~1 day in blocks
(define-constant STARDUST-RATE u100) ;; Basis points (1%)
(define-constant MIN-MINING-DEPLOY u1000000) ;; 1 Stellar credit (with 6 decimals)

;; ===================================
;; DATA VARIABLES
;; ===================================

;; System state
(define-data-var system-offline bool false)
(define-data-var total-mining-deployed uint u0)
(define-data-var mission-counter uint u0)
(define-data-var council-quorum uint u5000) ;; 50% in basis points

;; ===================================
;; TOKEN DEFINITIONS
;; ===================================

;; Define fungible token for stellar credits
(define-fungible-token stellar-credit)

;; Define NFT for expedition badges
(define-non-fungible-token expedition-badge uint)

;; ===================================
;; DATA MAPS
;; ===================================

;; Mining deployment information
(define-map mining-deployments
  principal
  {
    amount: uint,
    deployed-at: uint,
    last-stardust-claim: uint
  }
)

;; Galactic missions (governance)
(define-map missions
  uint
  {
    commander: principal,
    title: (string-ascii 50),
    description: (string-ascii 500),
    affirmative: uint,
    negative: uint,
    launch-block: uint,
    deadline-block: uint,
    completed: bool,
    target-contract: principal,
    target-function: (string-ascii 50)
  }
)

;; Mission voting logs
(define-map mission-logs
  { mission-id: uint, pilot: principal }
  { vote: bool, power: uint }
)

;; Authorized commanders for fleet operations
(define-map authorized-commanders
  principal
  bool
)

;; Pilot badge collection
(define-map pilot-badges
  principal
  (list 100 uint)
)

;; Badge expedition data
(define-map expedition-data
  uint
  {
    pilot: principal,
    mining-deployed: uint,
    expedition-start: uint
  }
)

;; ===================================
;; PRIVATE HELPER FUNCTIONS
;; ===================================

(define-private (is-fleet-commander (user principal))
  (is-eq user FLEET-COMMANDER)
)

(define-private (is-authorized-commander (user principal))
  (default-to false (map-get? authorized-commanders user))
)

(define-private (calculate-stardust (mining-amount uint) (time-elapsed uint))
  ;; Stardust calculation: (amount * time * rate) / 10000
  (/ (* (* mining-amount time-elapsed) STARDUST-RATE) u10000)
)

(define-private (is-valid-coordinates (coords principal))
  (is-standard coords)
)

(define-private (get-current-block-height)
  burn-block-height
)

;; ===================================
;; READ-ONLY FUNCTIONS
;; ===================================

(define-read-only (get-system-status)
  {
    name: "StellarForge Protocol",
    version: "1.0.0",
    offline: (var-get system-offline),
    total-mining-deployed: (var-get total-mining-deployed),
    council-quorum: (var-get council-quorum)
  }
)

(define-read-only (get-pilot-deployment (pilot principal))
  (map-get? mining-deployments pilot)
)

(define-read-only (get-credit-balance (pilot principal))
  (ft-get-balance stellar-credit pilot)
)

(define-read-only (get-total-credits)
  (ft-get-supply stellar-credit)
)

(define-read-only (get-mission (mission-id uint))
  (map-get? missions mission-id)
)

(define-read-only (get-mission-log (mission-id uint) (pilot principal))
  (map-get? mission-logs { mission-id: mission-id, pilot: pilot })
)

(define-read-only (calculate-pilot-stardust (pilot principal))
  (let (
    (deployment-info (map-get? mining-deployments pilot))
    (current-block (get-current-block-height))
  )
    (match deployment-info
      deployment-data
      (let (
        (time-elapsed (- current-block (get last-stardust-claim deployment-data)))
        (mining-amount (get amount deployment-data))
      )
        (calculate-stardust mining-amount time-elapsed)
      )
      u0
    )
  )
)

(define-read-only (get-pilot-badges (pilot principal))
  (default-to (list) (map-get? pilot-badges pilot))
)

(define-read-only (get-expedition-info (badge-id uint))
  (map-get? expedition-data badge-id)
)

;; ===================================
;; ADMIN FUNCTIONS
;; ===================================

(define-public (set-system-offline (offline bool))
  (begin
    (asserts! (is-fleet-commander tx-sender) ERR-ACCESS-DENIED)
    (var-set system-offline offline)
    (print { action: "system-status-changed", offline: offline })
    (ok true)
  )
)

(define-public (authorize-commander (commander principal))
  (begin
    (asserts! (is-fleet-commander tx-sender) ERR-ACCESS-DENIED)
    (asserts! (is-valid-coordinates commander) ERR-INVALID-COORDINATES)
    (map-set authorized-commanders commander true)
    (print { action: "commander-authorized", commander: commander })
    (ok true)
  )
)

(define-public (revoke-commander (commander principal))
  (begin
    (asserts! (is-fleet-commander tx-sender) ERR-ACCESS-DENIED)
    ;; FIX: Verify commander exists before deleting
    (asserts! (is-some (map-get? authorized-commanders commander)) ERR-NOT-AUTHORIZED)
    (map-delete authorized-commanders commander)
    (print { action: "commander-revoked", commander: commander })
    (ok true)
  )
)

(define-public (update-council-quorum (new-quorum uint))
  (begin
    (asserts! (or (is-fleet-commander tx-sender) (is-authorized-commander tx-sender)) ERR-ACCESS-DENIED)
    (asserts! (and (>= new-quorum u1000) (<= new-quorum u10000)) ERR-INVALID-QUANTITY)
    (var-set council-quorum new-quorum)
    (print { action: "council-quorum-updated", quorum: new-quorum })
    (ok true)
  )
)

;; ===================================
;; TOKEN FUNCTIONS
;; ===================================

(define-public (forge-stellar-credits (recipient principal) (amount uint))
  (begin
    (asserts! (or (is-fleet-commander tx-sender) (is-authorized-commander tx-sender)) ERR-ACCESS-DENIED)
    (asserts! (> amount u0) ERR-INVALID-QUANTITY)
    (asserts! (is-valid-coordinates recipient) ERR-INVALID-COORDINATES)
    (ft-mint? stellar-credit amount recipient)
  )
)

(define-public (transfer-stellar-credits (amount uint) (recipient principal))
  (begin
    (asserts! (not (var-get system-offline)) ERR-SYSTEM-OFFLINE)
    (asserts! (> amount u0) ERR-INVALID-QUANTITY)
    (asserts! (is-valid-coordinates recipient) ERR-INVALID-COORDINATES)
    (ft-transfer? stellar-credit amount tx-sender recipient)
  )
)

(define-public (consume-stellar-credits (amount uint))
  (begin
    (asserts! (> amount u0) ERR-INVALID-QUANTITY)
    (ft-burn? stellar-credit amount tx-sender)
  )
)

;; ===================================
;; MINING FUNCTIONS
;; ===================================

(define-public (deploy-mining-operation (amount uint))
  (let (
    (current-block (get-current-block-height))
    (existing-deployment (map-get? mining-deployments tx-sender))
    (badge-id (+ (var-get mission-counter) u1))
  )
    (asserts! (not (var-get system-offline)) ERR-SYSTEM-OFFLINE)
    (asserts! (>= amount MIN-MINING-DEPLOY) ERR-INVALID-QUANTITY)
    
    ;; Transfer credits to contract
    (try! (ft-transfer? stellar-credit amount tx-sender (as-contract tx-sender)))
    
    ;; Update deployment information
    (match existing-deployment
      current-deployment
      (map-set mining-deployments tx-sender {
        amount: (+ (get amount current-deployment) amount),
        deployed-at: (get deployed-at current-deployment),
        last-stardust-claim: current-block
      })
      (map-set mining-deployments tx-sender {
        amount: amount,
        deployed-at: current-block,
        last-stardust-claim: current-block
      })
    )
    
    ;; Update total mining deployed
    (var-set total-mining-deployed (+ (var-get total-mining-deployed) amount))
    
    ;; Mint expedition badge
    (try! (nft-mint? expedition-badge badge-id tx-sender))
    (map-set expedition-data badge-id {
      pilot: tx-sender,
      mining-deployed: amount,
      expedition-start: current-block
    })
    
    ;; Update pilot badges
    (let (
      (current-badges (get-pilot-badges tx-sender))
    )
      (map-set pilot-badges tx-sender (unwrap! (as-max-len? (append current-badges badge-id) u100) ERR-INVALID-QUANTITY))
    )
    
    (var-set mission-counter badge-id)
    (print { action: "mining-deployed", pilot: tx-sender, amount: amount, badge-id: badge-id })
    (ok badge-id)
  )
)

(define-public (recall-mining-operation (amount uint))
  (let (
    (deployment-info (unwrap! (map-get? mining-deployments tx-sender) ERR-RESOURCE-MISSING))
    (deployed-amount (get amount deployment-info))
  )
    (asserts! (not (var-get system-offline)) ERR-SYSTEM-OFFLINE)
    (asserts! (> amount u0) ERR-INVALID-QUANTITY)
    (asserts! (<= amount deployed-amount) ERR-DEPLETED-RESERVES)
    
    ;; Update deployment or remove if fully recalling
    (if (is-eq amount deployed-amount)
      (map-delete mining-deployments tx-sender)
      (map-set mining-deployments tx-sender {
        amount: (- deployed-amount amount),
        deployed-at: (get deployed-at deployment-info),
        last-stardust-claim: (get last-stardust-claim deployment-info)
      })
    )
    
    ;; Update total mining deployed
    (var-set total-mining-deployed (- (var-get total-mining-deployed) amount))
    
    ;; Transfer credits back to pilot
    (try! (as-contract (ft-transfer? stellar-credit amount tx-sender tx-sender)))
    
    (print { action: "mining-recalled", pilot: tx-sender, amount: amount })
    (ok true)
  )
)

(define-public (collect-stardust)
  (let (
    (deployment-info (unwrap! (map-get? mining-deployments tx-sender) ERR-RESOURCE-MISSING))
    (current-block (get-current-block-height))
    (stardust-amount (calculate-pilot-stardust tx-sender))
  )
    (asserts! (not (var-get system-offline)) ERR-SYSTEM-OFFLINE)
    (asserts! (> stardust-amount u0) ERR-INVALID-QUANTITY)
    
    ;; Update last stardust claim
    (map-set mining-deployments tx-sender (merge deployment-info { last-stardust-claim: current-block }))
    
    ;; Forge stardust credits
    (try! (as-contract (ft-mint? stellar-credit stardust-amount tx-sender)))
    
    (print { action: "stardust-collected", pilot: tx-sender, amount: stardust-amount })
    (ok stardust-amount)
  )
)

;; ===================================
;; GOVERNANCE FUNCTIONS
;; ===================================

(define-public (launch-mission 
  (title (string-ascii 50)) 
  (description (string-ascii 500)) 
  (mission-duration uint)
  (target-contract principal)
  (target-function (string-ascii 50))
)
  (let (
    (mission-id (+ (var-get mission-counter) u1))
    (current-block (get-current-block-height))
    (deployment-info (unwrap! (map-get? mining-deployments tx-sender) ERR-RESOURCE-MISSING))
  )
    (asserts! (not (var-get system-offline)) ERR-SYSTEM-OFFLINE)
    (asserts! (>= mission-duration MIN-MISSION-TIME) ERR-MIN-MISSION-TIME)
    (asserts! (>= (get amount deployment-info) MIN-MINING-DEPLOY) ERR-DEPLETED-RESERVES)
    ;; FIX: Validate target-contract is a valid principal
    (asserts! (is-valid-coordinates target-contract) ERR-INVALID-COORDINATES)
    
    (map-set missions mission-id {
      commander: tx-sender,
      title: title,
      description: description,
      affirmative: u0,
      negative: u0,
      launch-block: current-block,
      deadline-block: (+ current-block mission-duration),
      completed: false,
      target-contract: target-contract,
      target-function: target-function
    })
    
    (var-set mission-counter mission-id)
    (print { 
      action: "mission-launched", 
      commander: tx-sender, 
      mission-id: mission-id,
      title: title,
      description: description,
      target-contract: target-contract,
      target-function: target-function
    })
    (ok mission-id)
  )
)

(define-public (log-mission-vote (mission-id uint) (affirmative bool))
  (let (
    (mission (unwrap! (map-get? missions mission-id) ERR-RESOURCE-MISSING))
    (deployment-info (unwrap! (map-get? mining-deployments tx-sender) ERR-RESOURCE-MISSING))
    (current-block (get-current-block-height))
    (vote-power (get amount deployment-info))
    (existing-log (map-get? mission-logs { mission-id: mission-id, pilot: tx-sender }))
  )
    (asserts! (not (var-get system-offline)) ERR-SYSTEM-OFFLINE)
    (asserts! (<= current-block (get deadline-block mission)) ERR-MISSION-EXPIRED)
    (asserts! (is-none existing-log) ERR-MISSION-LOGGED)
    (asserts! (> vote-power u0) ERR-DEPLETED-RESERVES)
    
    ;; Record vote log
    (map-set mission-logs { mission-id: mission-id, pilot: tx-sender } { vote: affirmative, power: vote-power })
    
    ;; Update mission vote counts
    (if affirmative
      (map-set missions mission-id (merge mission { affirmative: (+ (get affirmative mission) vote-power) }))
      (map-set missions mission-id (merge mission { negative: (+ (get negative mission) vote-power) }))
    )
    
    (print { action: "vote-logged", pilot: tx-sender, mission-id: mission-id, affirmative: affirmative, power: vote-power })
    (ok true)
  )
)

;; ===================================
;; NFT FUNCTIONS
;; ===================================

(define-public (transfer-expedition-badge (badge-id uint) (recipient principal))
  (begin
    (asserts! (is-valid-coordinates recipient) ERR-INVALID-COORDINATES)
    (try! (nft-transfer? expedition-badge badge-id tx-sender recipient))
    (print { action: "badge-transferred", from: tx-sender, to: recipient, badge-id: badge-id })
    (ok true)
  )
)

;; ===================================
;; INITIALIZATION
;; ===================================

;; Initialize system with initial credits for the fleet commander
(begin
  (try! (ft-mint? stellar-credit u1000000000 FLEET-COMMANDER)) ;; 1,000,000 credits with 6 decimals
  (map-set authorized-commanders FLEET-COMMANDER true)
  (print { action: "system-initialized", commander: FLEET-COMMANDER })
)