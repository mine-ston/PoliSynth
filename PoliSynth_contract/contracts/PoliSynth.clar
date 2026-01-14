;; title: PoliSynth
;; version: 1.0.0
;; summary: Synthetic regulatory exposure protocol
;; description: Tokenizes government policy impact through oracle feeds on legislative
;;              changes and compliance environment shifts

;; ==================== TRAITS ====================

;; ==================== TOKEN DEFINITIONS ====================

;; Synthetic regulatory exposure token (SIP-010 compatible)
(define-fungible-token poli-synth-token)

;; ==================== CONSTANTS ====================

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-ORACLE-NOT-AUTHORIZED (err u103))
(define-constant ERR-POLICY-NOT-FOUND (err u104))
(define-constant ERR-POSITION-NOT-FOUND (err u105))
(define-constant ERR-INVALID-POLICY-ID (err u106))
(define-constant ERR-POLICY-INACTIVE (err u107))
(define-constant ERR-INSUFFICIENT-COLLATERAL (err u108))
(define-constant ERR-POSITION-ALREADY-EXISTS (err u109))
(define-constant ERR-INVALID-ORACLE-DATA (err u110))
(define-constant ERR-COOLDOWN-ACTIVE (err u111))

;; Protocol parameters
(define-constant MIN-COLLATERAL-RATIO u150) ;; 150% minimum collateralization
(define-constant LIQUIDATION-THRESHOLD u120) ;; 120% liquidation threshold
(define-constant PROTOCOL-FEE-BPS u50) ;; 0.5% protocol fee
(define-constant MAX-POLICY-IMPACT u10000) ;; Maximum policy impact score (basis points)
(define-constant COOLDOWN-BLOCKS u144) ;; ~24 hour cooldown between position updates

;; ==================== DATA VARIABLES ====================

;; Protocol state
(define-data-var protocol-paused bool false)
(define-data-var total-collateral-locked uint u0)
(define-data-var total-synthetic-minted uint u0)
(define-data-var policy-count uint u0)
(define-data-var oracle-update-block uint u0)
(define-data-var global-compliance-index uint u5000) ;; Base compliance index (50%)

;; ==================== DATA MAPS ====================

;; Authorized oracles for policy data feeds
(define-map authorized-oracles principal bool)

;; Policy registry - stores legislative/regulatory policies being tracked
(define-map policies
    uint
    {
        name: (string-ascii 64),
        sector: (string-ascii 32),
        impact-score: uint,           ;; Current impact score (0-10000 basis points)
        volatility: uint,             ;; Volatility factor for pricing
        last-updated: uint,           ;; Block height of last update
        active: bool,
        compliance-weight: uint       ;; Weight in compliance index calculation
    }
)

;; User positions - synthetic exposure positions
(define-map user-positions
    { user: principal, policy-id: uint }
    {
        collateral-amount: uint,      ;; STX collateral locked
        synthetic-amount: uint,       ;; Synthetic tokens minted
        entry-impact-score: uint,     ;; Impact score at position entry
        position-type: (string-ascii 5), ;; "LONG" or "SHORT"
        created-at: uint,
        last-updated: uint
    }
)

;; User total collateral tracking
(define-map user-collateral principal uint)

;; Policy impact history (simplified rolling average)
(define-map policy-impact-history
    { policy-id: uint, checkpoint: uint }
    { impact-score: uint, block-height: uint }
)

;; ==================== PRIVATE FUNCTIONS ====================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if caller is authorized oracle
(define-private (is-authorized-oracle (oracle principal))
    (default-to false (map-get? authorized-oracles oracle))
)

;; Calculate collateral ratio for a position
(define-private (calculate-collateral-ratio (collateral uint) (synthetic uint) (impact-score uint))
    (if (is-eq synthetic u0)
        u0
        (/ (* collateral u10000) (* synthetic (+ u100 (/ impact-score u100))))
    )
)

;; Calculate synthetic amount based on collateral and impact
(define-private (calculate-synthetic-amount (collateral uint) (impact-score uint))
    (/ (* collateral u10000) (* MIN-COLLATERAL-RATIO (+ u100 (/ impact-score u100))))
)

;; Calculate protocol fee
(define-private (calculate-fee (amount uint))
    (/ (* amount PROTOCOL-FEE-BPS) u10000)
)

;; ==================== PUBLIC FUNCTIONS ====================

;; Initialize protocol (owner only)
(define-public (initialize)
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-set authorized-oracles CONTRACT-OWNER true)
        (ok true)
    )
)

;; Add authorized oracle (owner only)
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-set authorized-oracles oracle true)
        (ok true)
    )
)

;; Remove authorized oracle (owner only)
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-delete authorized-oracles oracle)
        (ok true)
    )
)

;; Register a new policy to track (oracle only)
(define-public (register-policy
    (name (string-ascii 64))
    (sector (string-ascii 32))
    (initial-impact uint)
    (volatility uint)
    (compliance-weight uint))
    (let
        (
            (policy-id (+ (var-get policy-count) u1))
        )
        (asserts! (is-authorized-oracle tx-sender) ERR-ORACLE-NOT-AUTHORIZED)
        (asserts! (<= initial-impact MAX-POLICY-IMPACT) ERR-INVALID-ORACLE-DATA)

        (map-set policies policy-id {
            name: name,
            sector: sector,
            impact-score: initial-impact,
            volatility: volatility,
            last-updated: stacks-block-height,
            active: true,
            compliance-weight: compliance-weight
        })

        (var-set policy-count policy-id)
        (ok policy-id)
    )
)

;; Update policy impact score (oracle only)
(define-public (update-policy-impact (policy-id uint) (new-impact uint))
    (let
        (
            (policy (unwrap! (map-get? policies policy-id) ERR-POLICY-NOT-FOUND))
            (checkpoint (/ stacks-block-height u1000))
        )
        (asserts! (is-authorized-oracle tx-sender) ERR-ORACLE-NOT-AUTHORIZED)
        (asserts! (<= new-impact MAX-POLICY-IMPACT) ERR-INVALID-ORACLE-DATA)
        (asserts! (get active policy) ERR-POLICY-INACTIVE)

        ;; Store historical checkpoint
        (map-set policy-impact-history
            { policy-id: policy-id, checkpoint: checkpoint }
            { impact-score: new-impact, block-height: stacks-block-height }
        )

        ;; Update current policy data
        (map-set policies policy-id (merge policy {
            impact-score: new-impact,
            last-updated: stacks-block-height
        }))

        (var-set oracle-update-block stacks-block-height)
        (ok true)
    )
)

;; Update global compliance index (oracle only)
(define-public (update-compliance-index (new-index uint))
    (begin
        (asserts! (is-authorized-oracle tx-sender) ERR-ORACLE-NOT-AUTHORIZED)
        (asserts! (<= new-index MAX-POLICY-IMPACT) ERR-INVALID-ORACLE-DATA)
        (var-set global-compliance-index new-index)
        (ok true)
    )
)

;; Open a synthetic position
(define-public (open-position
    (policy-id uint)
    (collateral-amount uint)
    (position-type (string-ascii 5)))
    (let
        (
            (policy (unwrap! (map-get? policies policy-id) ERR-POLICY-NOT-FOUND))
            (existing-position (map-get? user-positions { user: tx-sender, policy-id: policy-id }))
            (synthetic-amount (calculate-synthetic-amount collateral-amount (get impact-score policy)))
            (fee (calculate-fee collateral-amount))
            (net-collateral (- collateral-amount fee))
            (current-user-collateral (default-to u0 (map-get? user-collateral tx-sender)))
        )
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (get active policy) ERR-POLICY-INACTIVE)
        (asserts! (> collateral-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (is-none existing-position) ERR-POSITION-ALREADY-EXISTS)

        ;; Transfer collateral from user
        (try! (stx-transfer? collateral-amount tx-sender (as-contract tx-sender)))

        ;; Mint synthetic tokens
        (try! (ft-mint? poli-synth-token synthetic-amount tx-sender))

        ;; Record position
        (map-set user-positions
            { user: tx-sender, policy-id: policy-id }
            {
                collateral-amount: net-collateral,
                synthetic-amount: synthetic-amount,
                entry-impact-score: (get impact-score policy),
                position-type: position-type,
                created-at: stacks-block-height,
                last-updated: stacks-block-height
            }
        )

        ;; Update user collateral tracking
        (map-set user-collateral tx-sender (+ current-user-collateral net-collateral))

        ;; Update protocol totals
        (var-set total-collateral-locked (+ (var-get total-collateral-locked) net-collateral))
        (var-set total-synthetic-minted (+ (var-get total-synthetic-minted) synthetic-amount))

        (ok { synthetic-minted: synthetic-amount, collateral-locked: net-collateral })
    )
)

;; Add collateral to existing position
(define-public (add-collateral (policy-id uint) (amount uint))
    (let
        (
            (position (unwrap! (map-get? user-positions { user: tx-sender, policy-id: policy-id }) ERR-POSITION-NOT-FOUND))
            (fee (calculate-fee amount))
            (net-amount (- amount fee))
            (new-collateral (+ (get collateral-amount position) net-amount))
            (current-user-collateral (default-to u0 (map-get? user-collateral tx-sender)))
        )
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        ;; Transfer additional collateral
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update position
        (map-set user-positions
            { user: tx-sender, policy-id: policy-id }
            (merge position {
                collateral-amount: new-collateral,
                last-updated: stacks-block-height
            })
        )

        ;; Update tracking
        (map-set user-collateral tx-sender (+ current-user-collateral net-amount))
        (var-set total-collateral-locked (+ (var-get total-collateral-locked) net-amount))

        (ok { new-collateral-total: new-collateral })
    )
)

;; Close position and withdraw collateral
(define-public (close-position (policy-id uint))
    (let
        (
            (position (unwrap! (map-get? user-positions { user: tx-sender, policy-id: policy-id }) ERR-POSITION-NOT-FOUND))
            (policy (unwrap! (map-get? policies policy-id) ERR-POLICY-NOT-FOUND))
            (collateral-to-return (get collateral-amount position))
            (synthetic-to-burn (get synthetic-amount position))
            (current-user-collateral (default-to u0 (map-get? user-collateral tx-sender)))
            (pnl (calculate-position-pnl
                (get entry-impact-score position)
                (get impact-score policy)
                (get position-type position)
                collateral-to-return))
        )
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)

        ;; Burn synthetic tokens
        (try! (ft-burn? poli-synth-token synthetic-to-burn tx-sender))

        ;; Return collateral (adjusted for PnL in production would involve more complex logic)
        (try! (as-contract (stx-transfer? collateral-to-return tx-sender (as-contract tx-sender))))

        ;; Clear position
        (map-delete user-positions { user: tx-sender, policy-id: policy-id })

        ;; Update tracking
        (map-set user-collateral tx-sender
            (if (>= current-user-collateral collateral-to-return)
                (- current-user-collateral collateral-to-return)
                u0))
        (var-set total-collateral-locked
            (if (>= (var-get total-collateral-locked) collateral-to-return)
                (- (var-get total-collateral-locked) collateral-to-return)
                u0))
        (var-set total-synthetic-minted
            (if (>= (var-get total-synthetic-minted) synthetic-to-burn)
                (- (var-get total-synthetic-minted) synthetic-to-burn)
                u0))

        (ok { collateral-returned: collateral-to-return, synthetic-burned: synthetic-to-burn, pnl: pnl })
    )
)

;; Liquidate undercollateralized position
(define-public (liquidate-position (user principal) (policy-id uint))
    (let
        (
            (position (unwrap! (map-get? user-positions { user: user, policy-id: policy-id }) ERR-POSITION-NOT-FOUND))
            (policy (unwrap! (map-get? policies policy-id) ERR-POLICY-NOT-FOUND))
            (collateral-ratio (calculate-collateral-ratio
                (get collateral-amount position)
                (get synthetic-amount position)
                (get impact-score policy)))
            (liquidation-bonus (/ (* (get collateral-amount position) u500) u10000)) ;; 5% bonus
            (collateral-to-liquidator (+ (/ (get collateral-amount position) u2) liquidation-bonus))
            (collateral-to-protocol (- (get collateral-amount position) collateral-to-liquidator))
            (target-collateral (default-to u0 (map-get? user-collateral user)))
        )
        (asserts! (not (var-get protocol-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (< collateral-ratio (* LIQUIDATION-THRESHOLD u100)) ERR-INSUFFICIENT-COLLATERAL)

        ;; Burn synthetic tokens from liquidator
        (try! (ft-burn? poli-synth-token (get synthetic-amount position) tx-sender))

        ;; Pay liquidator
        (try! (as-contract (stx-transfer? collateral-to-liquidator tx-sender (as-contract tx-sender))))

        ;; Clear position
        (map-delete user-positions { user: user, policy-id: policy-id })

        ;; Update tracking
        (map-set user-collateral user
            (if (>= target-collateral (get collateral-amount position))
                (- target-collateral (get collateral-amount position))
                u0))
        (var-set total-collateral-locked
            (if (>= (var-get total-collateral-locked) (get collateral-amount position))
                (- (var-get total-collateral-locked) (get collateral-amount position))
                u0))
        (var-set total-synthetic-minted
            (if (>= (var-get total-synthetic-minted) (get synthetic-amount position))
                (- (var-get total-synthetic-minted) (get synthetic-amount position))
                u0))

        (ok { liquidated-collateral: (get collateral-amount position), bonus-received: liquidation-bonus })
    )
)

;; Pause/unpause protocol (owner only)
(define-public (set-protocol-paused (paused bool))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set protocol-paused paused)
        (ok true)
    )
)

;; Deactivate a policy (owner only)
(define-public (deactivate-policy (policy-id uint))
    (let
        (
            (policy (unwrap! (map-get? policies policy-id) ERR-POLICY-NOT-FOUND))
        )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-set policies policy-id (merge policy { active: false }))
        (ok true)
    )
)

;; ==================== SIP-010 TOKEN FUNCTIONS ====================

;; Transfer tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (try! (ft-transfer? poli-synth-token amount sender recipient))
        (match memo to-print (print to-print) 0x)
        (ok true)
    )
)

;; ==================== READ-ONLY FUNCTIONS ====================

;; Get token name
(define-read-only (get-name)
    (ok "PoliSynth Regulatory Token")
)

;; Get token symbol
(define-read-only (get-symbol)
    (ok "PSYNTH")
)

;; Get token decimals
(define-read-only (get-decimals)
    (ok u6)
)

;; Get token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance poli-synth-token account))
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (ft-get-supply poli-synth-token))
)

;; Get token URI
(define-read-only (get-token-uri)
    (ok (some u"https://polisynth.io/token-metadata.json"))
)

;; Get policy details
(define-read-only (get-policy (policy-id uint))
    (map-get? policies policy-id)
)

;; Get user position
(define-read-only (get-user-position (user principal) (policy-id uint))
    (map-get? user-positions { user: user, policy-id: policy-id })
)

;; Get user total collateral
(define-read-only (get-user-collateral (user principal))
    (default-to u0 (map-get? user-collateral user))
)

;; Get protocol statistics
(define-read-only (get-protocol-stats)
    {
        total-collateral: (var-get total-collateral-locked),
        total-synthetic: (var-get total-synthetic-minted),
        policy-count: (var-get policy-count),
        compliance-index: (var-get global-compliance-index),
        paused: (var-get protocol-paused),
        last-oracle-update: (var-get oracle-update-block)
    }
)

;; Check if oracle is authorized
(define-read-only (is-oracle-authorized (oracle principal))
    (default-to false (map-get? authorized-oracles oracle))
)

;; Calculate position health (collateral ratio)
(define-read-only (get-position-health (user principal) (policy-id uint))
    (let
        (
            (position (map-get? user-positions { user: user, policy-id: policy-id }))
            (policy (map-get? policies policy-id))
        )
        (match position pos
            (match policy pol
                (ok (calculate-collateral-ratio
                    (get collateral-amount pos)
                    (get synthetic-amount pos)
                    (get impact-score pol)))
                ERR-POLICY-NOT-FOUND)
            ERR-POSITION-NOT-FOUND)
    )
)

;; Calculate potential PnL for a position
(define-read-only (calculate-position-pnl
    (entry-impact uint)
    (current-impact uint)
    (position-type (string-ascii 5))
    (collateral uint))
    (let
        (
            (impact-change (if (> current-impact entry-impact)
                (- current-impact entry-impact)
                (- entry-impact current-impact)))
            (is-positive-change (> current-impact entry-impact))
            (is-long (is-eq position-type "LONG"))
        )
        ;; LONG profits when impact increases, SHORT profits when impact decreases
        (if (is-eq is-positive-change is-long)
            (/ (* collateral impact-change) u10000) ;; Profit
            u0) ;; Loss (simplified - would be negative in full implementation)
    )
)

;; Get historical impact for a policy at checkpoint
(define-read-only (get-policy-impact-history (policy-id uint) (checkpoint uint))
    (map-get? policy-impact-history { policy-id: policy-id, checkpoint: checkpoint })
)

;; Get global compliance index
(define-read-only (get-compliance-index)
    (var-get global-compliance-index)
)

;; Check if position is liquidatable
(define-read-only (is-position-liquidatable (user principal) (policy-id uint))
    (let
        (
            (health-result (get-position-health user policy-id))
        )
        (match health-result
            health (< health (* LIQUIDATION-THRESHOLD u100))
            err-val false)
    )
)
