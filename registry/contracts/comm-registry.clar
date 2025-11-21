;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u600))
(define-constant err-not-found (err u601))
(define-constant err-already-member (err u602))
(define-constant err-not-member (err u603))
(define-constant err-dues-overdue (err u604))
(define-constant err-insufficient-tier (err u605))
(define-constant err-invalid-parameters (err u606))
(define-constant err-membership-expired (err u607))

;; Data Variables
(define-data-var total-members uint u0)
(define-data-var renewal-period uint u52560) ;; ~1 year in blocks

;; Membership Tiers
(define-constant tier-basic u1)
(define-constant tier-premium u2)
(define-constant tier-elite u3)
(define-constant tier-lifetime u4)

;; Data Maps
(define-map members
    principal
    {
        tier: uint,
        joined-date: uint,
        last-payment: uint,
        next-due-date: uint,
        total-paid: uint,
        benefits-used: uint,
        is-active: bool,
        referral-count: uint
    }
)

(define-map tier-config
    uint
    {
        name: (string-ascii 24),
        annual-dues: uint,
        voting-weight: uint,
        max-benefits: uint,
        requires-approval: bool
    }
)

(define-map member-benefits
    { member: principal, benefit-type: (string-ascii 32) }
    {
        times-used: uint,
        last-used: uint
    }
)

(define-map referrals
    principal
    (list 50 principal)
)

;; Initialize tier configurations
(map-set tier-config tier-basic
    { name: "Basic", annual-dues: u100000000, voting-weight: u1, max-benefits: u5, requires-approval: false }
)

(map-set tier-config tier-premium
    { name: "Premium", annual-dues: u250000000, voting-weight: u3, max-benefits: u15, requires-approval: false }
)

(map-set tier-config tier-elite
    { name: "Elite", annual-dues: u500000000, voting-weight: u5, max-benefits: u50, requires-approval: true }
)

(map-set tier-config tier-lifetime
    { name: "Lifetime", annual-dues: u0, voting-weight: u10, max-benefits: u1000, requires-approval: true }
)

;; Private Functions
(define-private (is-valid-tier (tier uint))
    (and (>= tier tier-basic) (<= tier tier-lifetime))
)

(define-private (calculate-due-date)
    (+ stacks-block-height (var-get renewal-period))
)

;; Public Functions
(define-public (register-member (tier uint) (referrer (optional principal)))
    (let
        (
            (tier-info (unwrap! (map-get? tier-config tier) err-not-found))
            (referrer-list (default-to (list) (map-get? referrals (default-to tx-sender referrer))))
        )
        (asserts! (is-none (map-get? members tx-sender)) err-already-member)
        (asserts! (is-valid-tier tier) err-invalid-parameters)
        
        (map-set members tx-sender
            {
                tier: tier,
                joined-date: stacks-block-height,
                last-payment: stacks-block-height,
                next-due-date: (if (is-eq tier tier-lifetime) u0 (calculate-due-date)),
                total-paid: (get annual-dues tier-info),
                benefits-used: u0,
                is-active: true,
                referral-count: u0
            }
        )
        
        ;; Update referrer if provided
        (match referrer
            ref-principal 
                (match (map-get? members ref-principal)
                    ref-member 
                        (begin
                            (map-set members ref-principal 
                                (merge ref-member { referral-count: (+ (get referral-count ref-member) u1) })
                            )
                            (map-set referrals ref-principal 
                                (unwrap-panic (as-max-len? (append referrer-list tx-sender) u50))
                            )
                        )
                    true
                )
            true
        )
        
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
    )
)

(define-public (renew-membership)
    (let
        (
            (member (unwrap! (map-get? members tx-sender) err-not-member))
            (tier-info (unwrap! (map-get? tier-config (get tier member)) err-not-found))
        )
        (asserts! (not (is-eq (get tier member) tier-lifetime)) err-invalid-parameters)
        
        (map-set members tx-sender
            (merge member
                {
                    last-payment: stacks-block-height,
                    next-due-date: (calculate-due-date),
                    total-paid: (+ (get total-paid member) (get annual-dues tier-info)),
                    is-active: true
                }
            )
        )
        (ok (get annual-dues tier-info))
    )
)

(define-public (upgrade-tier (new-tier uint))
    (let
        (
            (member (unwrap! (map-get? members tx-sender) err-not-member))
            (new-tier-info (unwrap! (map-get? tier-config new-tier) err-not-found))
        )
        (asserts! (> new-tier (get tier member)) err-insufficient-tier)
        (asserts! (is-valid-tier new-tier) err-invalid-parameters)
        
        (map-set members tx-sender (merge member { tier: new-tier }))
        (ok true)
    )
)

(define-public (use-benefit (benefit-type (string-ascii 32)))
    (let
        (
            (member (unwrap! (map-get? members tx-sender) err-not-member))
            (tier-info (unwrap! (map-get? tier-config (get tier member)) err-not-found))
            (benefit-key { member: tx-sender, benefit-type: benefit-type })
            (benefit-record (default-to { times-used: u0, last-used: u0 } (map-get? member-benefits benefit-key)))
        )
        (asserts! (get is-active member) err-membership-expired)
        (asserts! (or (is-eq (get tier member) tier-lifetime) 
                     (< stacks-block-height (get next-due-date member))) err-dues-overdue)
        (asserts! (< (get benefits-used member) (get max-benefits tier-info)) err-insufficient-tier)
        
        (map-set member-benefits benefit-key
            {
                times-used: (+ (get times-used benefit-record) u1),
                last-used: stacks-block-height
            }
        )
        
        (map-set members tx-sender
            (merge member { benefits-used: (+ (get benefits-used member) u1) })
        )
        (ok true)
    )
)

(define-public (suspend-member (member-address principal))
    (let
        (
            (member (unwrap! (map-get? members member-address) err-not-member))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set members member-address (merge member { is-active: false }))
        (ok true)
    )
)

(define-public (reactivate-member (member-address principal))
    (let
        (
            (member (unwrap! (map-get? members member-address) err-not-member))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set members member-address (merge member { is-active: true }))
        (ok true)
    )
)

;; Read-only Functions
(define-read-only (get-member-info (member-address principal))
    (map-get? members member-address)
)

(define-read-only (get-tier-info (tier uint))
    (map-get? tier-config tier)
)

(define-read-only (get-benefit-usage (member-address principal) (benefit-type (string-ascii 32)))
    (map-get? member-benefits { member: member-address, benefit-type: benefit-type })
)

(define-read-only (get-referrals (member-address principal))
    (map-get? referrals member-address)
)

(define-read-only (is-membership-current (member-address principal))
    (match (map-get? members member-address)
        member 
            (ok (and 
                (get is-active member)
                (or (is-eq (get tier member) tier-lifetime)
                    (< stacks-block-height (get next-due-date member)))
            ))
        (err err-not-member)
    )
)

(define-read-only (get-voting-power (member-address principal))
    (match (map-get? members member-address)
        member
            (match (map-get? tier-config (get tier member))
                tier-info (ok (get voting-weight tier-info))
                (err err-not-found)
            )
        (err err-not-member)
    )
)

(define-read-only (get-total-members)
    (ok (var-get total-members))
)
