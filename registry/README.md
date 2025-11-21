# Community Registry

A Clarity smart contract for comprehensive membership management with tiered memberships, dues tracking, benefit management, and voting power allocation.

## Overview

Community Registry provides organizations with a transparent, automated membership system featuring four membership tiers, annual dues collection, benefit usage tracking, referral rewards, and governance voting weights. Perfect for professional associations, social clubs, DAOs, and community organizations.

## Features

- **Four-Tier Membership System**: Basic, Premium, Elite, and Lifetime tiers
- **Automated Dues Tracking**: Annual renewal reminders with payment tracking
- **Benefit Management**: Track usage limits per membership tier
- **Referral System**: Reward members who bring in new members
- **Weighted Voting**: Governance voting power based on membership level
- **Member Status Control**: Admin suspension and reactivation
- **Lifetime Memberships**: One-time payment with permanent benefits
- **Payment History**: Track total contributions per member

## Use Cases

- **Professional Associations**: CPA societies, bar associations, medical boards
- **Social Clubs**: Country clubs, yacht clubs, exclusive dining clubs
- **Alumni Networks**: University alumni associations with tiered benefits
- **DAOs & Web3 Communities**: Decentralized governance with weighted voting
- **Coworking Spaces**: Membership tiers with different access levels
- **Fitness Centers**: Gym memberships with various class access
- **Trade Unions**: Worker organizations with dues and benefit tracking
- **Homeowners Associations**: HOA membership and dues management

## Membership Tiers

| Tier | Annual Dues | Voting Weight | Max Benefits/Year | Approval Required |
|------|-------------|---------------|-------------------|-------------------|
| **Basic** | 100 tokens | 1 vote | 5 benefits | Auto-approved |
| **Premium** | 250 tokens | 3 votes | 15 benefits | Auto-approved |
| **Elite** | 500 tokens | 5 votes | 50 benefits | Admin approval |
| **Lifetime** | 0 (one-time)* | 10 votes | 1,000 benefits | Admin approval |

*Lifetime tier requires one-time payment but no annual renewals

## How Benefits Work

Members can use benefits based on their tier limits:

**Basic Member (5 benefits/year)**:
- Newsletter access
- Job board posting
- Directory listing
- Community forum access
- One event ticket

**Premium Member (15 benefits/year)**:
- All Basic benefits plus:
- Quarterly event access
- Networking sessions
- Educational webinars
- Mentorship matching
- Resource library access

**Elite Member (50 benefits/year)**:
- All Premium benefits plus:
- Monthly exclusive events
- Speaking opportunities
- Committee participation
- Leadership training
- Premium consulting hours

**Lifetime Member (1,000 benefits/year)**:
- All Elite benefits plus unlimited access

## Contract Functions

### Public Functions

#### `register-member`
Register as a new member with chosen tier.

**Parameters:**
- `tier` (uint): Membership tier (u1=Basic, u2=Premium, u3=Elite, u4=Lifetime)
- `referrer` (optional principal): Member who referred you (optional)

**Returns:** Success boolean

**Example:**
```clarity
;; Register as Premium member with referrer
(contract-call? .comm-registry register-member
    u2                                          ;; Premium tier
    (some 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)  ;; Referrer
)
;; Returns: (ok true)
```

#### `renew-membership`
Renew your annual membership (not needed for Lifetime tier).

**Returns:** Amount due (uint)

**Example:**
```clarity
;; Renew Premium membership
(contract-call? .comm-registry renew-membership)
;; Returns: (ok u250000000)  <- 250 tokens due
```

#### `upgrade-tier`
Upgrade to a higher membership tier.

**Parameters:**
- `new-tier` (uint): Target tier (must be higher than current)

**Returns:** Success boolean

**Restrictions:** Can only upgrade to higher tiers

**Example:**
```clarity
;; Upgrade from Basic to Premium
(contract-call? .comm-registry upgrade-tier u2)
;; Returns: (ok true)
```

#### `use-benefit`
Redeem a membership benefit.

**Parameters:**
- `benefit-type` (string-ascii 32): Type of benefit being used

**Returns:** Success boolean

**Restrictions:** Must be active member with available benefits, dues current

**Example:**
```clarity
;; Use a webinar benefit
(contract-call? .comm-registry use-benefit "educational-webinar")
;; Returns: (ok true)

;; Use event ticket
(contract-call? .comm-registry use-benefit "quarterly-event-ticket")
;; Returns: (ok true)
```

#### `suspend-member`
Suspend a member (admin only).

**Parameters:**
- `member-address` (principal): Member to suspend

**Returns:** Success boolean

**Restrictions:** Only contract owner

**Example:**
```clarity
;; Suspend member for policy violation
(contract-call? .comm-registry suspend-member 
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE
)
```

#### `reactivate-member`
Reactivate a suspended member (admin only).

**Parameters:**
- `member-address` (principal): Member to reactivate

**Returns:** Success boolean

**Restrictions:** Only contract owner

**Example:**
```clarity
;; Reactivate member after issue resolved
(contract-call? .comm-registry reactivate-member 
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE
)
```

### Read-Only Functions

#### `get-member-info`
Retrieves complete member details.

**Parameters:**
- `member-address` (principal)

**Returns:** Member object
```clarity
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
```

#### `get-tier-info`
Retrieves tier configuration details.

**Parameters:**
- `tier` (uint)

**Returns:** Tier configuration object
```clarity
{
    name: (string-ascii 24),
    annual-dues: uint,
    voting-weight: uint,
    max-benefits: uint,
    requires-approval: bool
}
```

#### `get-benefit-usage`
Checks how many times a member has used a specific benefit.

**Parameters:**
- `member-address` (principal)
- `benefit-type` (string-ascii 32)

**Returns:** Benefit usage object
```clarity
{
    times-used: uint,
    last-used: uint
}
```

#### `get-referrals`
Lists all members referred by a member.

**Parameters:**
- `member-address` (principal)

**Returns:** List of referred member principals (up to 50)

#### `is-membership-current`
Checks if a member's dues are paid and membership is active.

**Parameters:**
- `member-address` (principal)

**Returns:** Boolean (true if active and current)

**Example:**
```clarity
(contract-call? .comm-registry is-membership-current tx-sender)
;; Returns: (ok true)  <- Membership is current
```

#### `get-voting-power`
Gets a member's voting weight for governance decisions.

**Parameters:**
- `member-address` (principal)

**Returns:** Voting weight (uint)

**Example:**
```clarity
;; Elite member has 5 votes
(contract-call? .comm-registry get-voting-power 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
;; Returns: (ok u5)
```

#### `get-total-members`
Returns total number of registered members.

**Returns:** Total member count (uint)

## Complete Workflow Examples

### New Member Registration Flow

```clarity
;; 1. Alice registers as a Basic member (no referrer)
(contract-call? .comm-registry register-member u1 none)
;; Returns: (ok true)
;; Alice pays 100 tokens, gets 5 benefits/year, 1 vote

;; 2. Check Alice's membership info
(contract-call? .comm-registry get-member-info 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
;; Returns: { tier: u1, joined-date: u1000, benefits-used: u0, is-active: true, ... }

;; 3. Bob registers as Premium with Alice as referrer
(contract-call? .comm-registry register-member 
    u2 
    (some 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)  ;; Alice's address
)
;; Returns: (ok true)
;; Bob pays 250 tokens, Alice's referral count increases

;; 4. Check Alice's referrals
(contract-call? .comm-registry get-referrals 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
;; Returns: (some ['SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE])  <- Bob's address
```

### Membership Renewal Flow

```clarity
;; 1. Check membership status (1 year later)
(contract-call? .comm-registry is-membership-current tx-sender)
;; Returns: (ok false)  <- Dues are overdue

;; 2. Check how much is due
(contract-call? .comm-registry get-member-info tx-sender)
;; Shows: next-due-date has passed

;; 3. Renew membership
(contract-call? .comm-registry renew-membership)
;; Returns: (ok u100000000)  <- 100 tokens charged

;; 4. Verify renewal
(contract-call? .comm-registry is-membership-current tx-sender)
;; Returns: (ok true)  <- Membership current for another year
```

### Benefit Usage Flow

```clarity
;; 1. Check available benefits
(contract-call? .comm-registry get-member-info tx-sender)
;; Shows: tier: u2 (Premium), benefits-used: u3

;; 2. Check tier limits
(contract-call? .comm-registry get-tier-info u2)
;; Shows: max-benefits: u15  <- Can use 12 more this year

;; 3. Use a webinar benefit
(contract-call? .comm-registry use-benefit "educational-webinar")
;; Returns: (ok true)

;; 4. Check benefit-specific usage
(contract-call? .comm-registry get-benefit-usage tx-sender "educational-webinar")
;; Returns: (some { times-used: u1, last-used: u1005000 })

;; 5. Use event ticket
(contract-call? .comm-registry use-benefit "quarterly-event")
;; Returns: (ok true)

;; 6. Updated benefits count
(contract-call? .comm-registry get-member-info tx-sender)
;; Shows: benefits-used: u5  <- Increased from u3
```

### Upgrade Flow

```clarity
;; 1. Alice wants to upgrade from Basic to Elite
(contract-call? .comm-registry get-member-info tx-sender)
;; Shows: tier: u1 (Basic)

;; 2. Check Elite tier requirements
(contract-call? .comm-registry get-tier-info u3)
;; Shows: annual-dues: u500000000, requires-approval: true

;; 3. Upgrade to Elite tier
(contract-call? .comm-registry upgrade-tier u3)
;; Returns: (ok true)

;; 4. Verify upgrade
(contract-call? .comm-registry get-member-info tx-sender)
;; Shows: tier: u3 (Elite)

;; 5. Check new voting power
(contract-call? .comm-registry get-voting-power tx-sender)
;; Returns: (ok u5)  <- Increased from u1 to u5
```

### Governance Voting Example

```clarity
;; Implement voting using membership weights
(define-public (cast-vote (proposal-id uint) (vote bool))
    (let
        (
            (voting-power (unwrap! (contract-call? .comm-registry get-voting-power tx-sender) err-not-member))
            (is-current (unwrap! (contract-call? .comm-registry is-membership-current tx-sender) err-not-member))
        )
        (asserts! is-current err-membership-expired)
        ;; Record vote with weight
        (map-set votes { proposal: proposal-id, voter: tx-sender } 
            { vote: vote, weight: voting-power }
        )
        (ok voting-power)
    )
)
```

## Tier Comparison

### Basic Tier (Entry Level)
- **Best for**: New members, casual participants
- **Annual Cost**: 100 tokens
- **Benefits**: 5 per year
- **Voting**: 1 vote
- **Approval**: Automatic

### Premium Tier (Most Popular)
- **Best for**: Active members, regular participants
- **Annual Cost**: 250 tokens (2.5x Basic)
- **Benefits**: 15 per year (3x Basic)
- **Voting**: 3 votes (3x Basic)
- **Approval**: Automatic

### Elite Tier (High Engagement)
- **Best for**: Leaders, frequent users
- **Annual Cost**: 500 tokens (5x Basic)
- **Benefits**: 50 per year (10x Basic)
- **Voting**: 5 votes (5x Basic)
- **Approval**: Admin required

### Lifetime Tier (Forever Member)
- **Best for**: Founding members, major donors
- **Annual Cost**: 0 (one-time payment)
- **Benefits**: 1,000 per year (unlimited effectively)
- **Voting**: 10 votes (highest influence)
- **Approval**: Admin required

## Renewal Schedule

Assuming ~10 minute block times:

- **Renewal Period**: 52,560 blocks (~1 year)
- **Grace Period**: Implement separately if needed
- **Reminder Timing**: 5,000 blocks before due (~5 weeks)

**Example Timeline:**
```
Block 1,000 → Member joins
Block 53,560 → Dues due (52,560 blocks later)
Block 53,560+ → Member needs to renew or loses benefits
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u600 | err-owner-only | Only admin can perform action |
| u601 | err-not-found | Member or tier not found |
| u602 | err-already-member | Address already registered |
| u603 | err-not-member | Address not a member |
| u604 | err-dues-overdue | Membership dues are overdue |
| u605 | err-insufficient-tier | Tier level too low for action |
| u606 | err-invalid-parameters | Invalid input parameters |
| u607 | err-membership-expired | Membership no longer active |

## Security Considerations

- **One Membership Per Address**: Each address can only have one membership
- **Upgrade Only**: Cannot downgrade tiers, only upgrade
- **Admin Controls**: Only owner can suspend/reactivate members
- **Payment Tracking**: Full audit trail of all payments
- **Benefit Limits**: Hard caps prevent abuse
- **Referral Limits**: Maximum 50 referrals per member
- **Status Verification**: Benefits require active, current membership

## Integration Example

### Building a Member Dashboard

```clarity
;; Get complete member dashboard data
(define-read-only (get-member-dashboard (member principal))
    (let
        (
            (member-info (unwrap! (contract-call? .comm-registry get-member-info member) err-not-member))
            (tier-info (unwrap! (contract-call? .comm-registry get-tier-info (get tier member-info)) err-not-found))
            (voting-power (unwrap! (contract-call? .comm-registry get-voting-power member) err-not-member))
            (is-current (unwrap! (contract-call? .comm-registry is-membership-current member) err-not-member))
            (referrals (default-to (list) (contract-call? .comm-registry get-referrals member)))
        )
        (ok {
            member: member-info,
            tier: tier-info,
            voting-power: voting-power,
            is-current: is-current,
            referral-count: (len referrals),
            benefits-remaining: (- (get max-benefits tier-info) (get benefits-used member-info))
        })
    )
)
```

### Building a Voting System

```clarity
;; Weighted voting based on membership tier
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (let
        (
            (voter-weight (unwrap! (contract-call? .comm-registry get-voting-power tx-sender) err-not-member))
            (is-current (unwrap! (contract-call? .comm-registry is-membership-current tx-sender) err-not-member))
        )
        (asserts! is-current err-membership-expired)
        (map-set proposal-votes { proposal: proposal-id, voter: tx-sender }
            { vote: vote-for, weight: voter-weight, timestamp: stacks-block-height }
        )
        (ok voter-weight)
    )
)
```

## Best Practices

### For Organizations:
1. **Set Reasonable Dues**: Price tiers to reflect actual value provided
2. **Monitor Renewals**: Send reminders before due dates
3. **Track Benefits**: Use meaningful benefit-type strings
4. **Review Elite Applications**: Manually approve high-tier members
5. **Recognize Referrers**: Reward members who grow the community

### For Members:
1. **Renew Early**: Don't wait until last minute
2. **Track Benefits**: Know your usage limits
3. **Upgrade When Ready**: More benefits justify higher tiers
4. **Refer Friends**: Build your referral network
5. **Stay Active**: Use benefits or consider downgrading

### For Developers:
1. **Validate Inputs**: Always check membership status before actions
2. **Handle Errors**: Gracefully handle expired memberships
3. **Cache Reads**: Store frequently accessed data off-chain
4. **Monitor Usage**: Track benefit redemption patterns
5. **Plan Migrations**: Consider upgrade paths for contract changes

## Advantages Over Traditional Systems

✅ **Transparent Payments**: All dues visible on-chain  
✅ **Automated Tracking**: No manual spreadsheet management  
✅ **Tamper-Proof Records**: Immutable membership history  
✅ **Weighted Governance**: Fair voting based on commitment  
✅ **Referral Attribution**: Automatic credit for recruitment  
✅ **Global Access**: Anyone can join from anywhere  
✅ **No Intermediaries**: Direct organization-member relationship  

## Limitations

- **No Automatic Renewal**: Members must manually renew
- **No Refunds**: Contract doesn't handle automatic refund logic
- **Fixed Tiers**: Cannot dynamically create new tiers
- **No Partial Benefits**: Cannot track fractional benefit usage
- **Single Membership**: One address can only have one membership
- **No Family Plans**: Cannot share membership across addresses

## Future Enhancements

- **Auto-Renewal**: Subscription-style automatic renewals
- **Grace Periods**: Buffer time after dues expire
- **Refund System**: Handle cancellations and event refunds
- **Dynamic Tiers**: Admin can create new membership levels
- **Family Memberships**: Link multiple addresses to one membership
- **Benefit Marketplace**: Trade unused benefits
- **Achievement Badges**: NFT rewards for milestones
- **Discount Codes**: Promotional membership pricing
- **Corporate Memberships**: Multi-seat organization plans
- **Payment Plans**: Monthly instead of annual payments

## Real-World Examples

### Professional Association
```
Basic: $100/year - Newsletter, job board
Premium: $250/year - + Events, networking
Elite: $500/year - + Speaking, mentorship
Lifetime: $5,000 one-time - All benefits forever
```

### Country Club
```
Basic: Social membership only
Premium: Golf access, dining privileges
Elite: Full access + guest passes
Lifetime: Unlimited access, no renewals
```

### DAO Governance
```
Basic: 1 vote - Casual participants
Premium: 3 votes - Active contributors  
Elite: 5 votes - Core team members
Lifetime: 10 votes - Founders, major donors
```

## License

MIT License - feel free to use and modify for your projects.

## Contributing

Contributions welcome! Please ensure:
- Maintain 100-line contract constraint
- Preserve tier-based benefit logic
- Add comprehensive tests
- Update documentation
- Consider governance implications

## Support

For questions, issues, or feature requests, please open an issue in the repository.

---

**Built to empower communities with transparent, fair membership management.**