;; title: AnalystScore
;; version: 1.0.0
;; summary: Vulnerability analyst reputation contract tracking finding accuracy, responsible disclosure compliance, and bounty quality
;; description: A reputation system for security analysts with multi-judge verification for findings and bounties

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-score (err u104))
(define-constant err-already-verified (err u105))
(define-constant err-insufficient-verifications (err u106))
(define-constant err-not-judge (err u107))

;; Minimum number of judge verifications required
(define-constant min-verifications u3)

;; data vars
(define-data-var next-finding-id uint u1)
(define-data-var next-bounty-id uint u1)

;; data maps

;; Track registered analysts
(define-map analysts
    principal
    {
        total-findings: uint,
        accurate-findings: uint,
        disclosure-violations: uint,
        total-bounties: uint,
        bounty-quality-score: uint,
        reputation-score: uint,
        registered-at: uint
    }
)

;; Track authorized judges
(define-map judges
    principal
    {
        authorized: bool,
        total-verifications: uint,
        authorized-at: uint
    }
)

;; Track individual findings
(define-map findings
    uint
    {
        analyst: principal,
        severity: (string-ascii 20),
        description: (string-utf8 500),
        verified: bool,
        accurate: bool,
        responsible-disclosure: bool,
        verification-count: uint,
        submitted-at: uint,
        verified-at: uint
    }
)

;; Track judge verifications for findings
(define-map finding-verifications
    {finding-id: uint, judge: principal}
    {
        accurate: bool,
        responsible-disclosure: bool,
        verified-at: uint
    }
)

;; Track bounties
(define-map bounties
    uint
    {
        analyst: principal,
        finding-id: uint,
        amount: uint,
        quality-rating: uint,
        verified: bool,
        verification-count: uint,
        submitted-at: uint
    }
)

;; Track judge verifications for bounties
(define-map bounty-verifications
    {bounty-id: uint, judge: principal}
    {
        quality-rating: uint,
        verified-at: uint
    }
)

;; private functions

;; Calculate reputation score based on accuracy, disclosure, and bounty quality
(define-private (calculate-reputation-score (total-findings uint) (accurate-findings uint) (violations uint) (bounty-quality uint))
    (let
        (
            (accuracy-rate (if (> total-findings u0)
                (* (/ (* accurate-findings u100) total-findings) u40)
                u0))
            (disclosure-penalty (* violations u5))
            (bounty-score (/ bounty-quality u2))
        )
        (if (>= accuracy-rate disclosure-penalty)
            (+ (- accuracy-rate disclosure-penalty) bounty-score)
            u0
        )
    )
)

;; Calculate average quality rating from verifications
(define-private (calculate-average-quality (bounty-id uint) (verification-count uint))
    (if (is-eq verification-count u0)
        u0
        (let
            (
                (total-rating (fold + (get-bounty-quality-ratings bounty-id verification-count) u0))
            )
            (/ total-rating verification-count)
        )
    )
)

;; Helper to get bounty quality ratings (simplified - in practice would iterate through verifications)
(define-private (get-bounty-quality-ratings (bounty-id uint) (count uint))
    (list u0)
)

;; read only functions

;; Get analyst profile
(define-read-only (get-analyst (analyst principal))
    (ok (map-get? analysts analyst))
)

;; Get finding details
(define-read-only (get-finding (finding-id uint))
    (ok (map-get? findings finding-id))
)

;; Get bounty details
(define-read-only (get-bounty (bounty-id uint))
    (ok (map-get? bounties bounty-id))
)

;; Check if address is authorized judge
(define-read-only (is-judge (address principal))
    (match (map-get? judges address)
        judge (ok (get authorized judge))
        (ok false)
    )
)

;; Get judge info
(define-read-only (get-judge (judge principal))
    (ok (map-get? judges judge))
)

;; Check if finding has been verified by specific judge
(define-read-only (has-judge-verified-finding (finding-id uint) (judge principal))
    (ok (is-some (map-get? finding-verifications {finding-id: finding-id, judge: judge})))
)

;; Check if bounty has been verified by specific judge
(define-read-only (has-judge-verified-bounty (bounty-id uint) (judge principal))
    (ok (is-some (map-get? bounty-verifications {bounty-id: bounty-id, judge: judge})))
)

;; public functions

;; Register as an analyst
(define-public (register-analyst)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? analysts caller)) err-already-exists)
        (ok (map-set analysts caller {
            total-findings: u0,
            accurate-findings: u0,
            disclosure-violations: u0,
            total-bounties: u0,
            bounty-quality-score: u0,
            reputation-score: u0,
            registered-at: stacks-block-height
        }))
    )
)

;; Add or remove judge (owner only)
(define-public (authorize-judge (judge principal) (authorized bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set judges judge {
            authorized: authorized,
            total-verifications: (default-to u0 (get total-verifications (map-get? judges judge))),
            authorized-at: stacks-block-height
        }))
    )
)

;; Submit a security finding
(define-public (submit-finding (severity (string-ascii 20)) (description (string-utf8 500)))
    (let
        (
            (finding-id (var-get next-finding-id))
            (caller tx-sender)
        )
        (asserts! (is-some (map-get? analysts caller)) err-not-found)
        (map-set findings finding-id {
            analyst: caller,
            severity: severity,
            description: description,
            verified: false,
            accurate: false,
            responsible-disclosure: true,
            verification-count: u0,
            submitted-at: stacks-block-height,
            verified-at: u0
        })
        (var-set next-finding-id (+ finding-id u1))
        (ok finding-id)
    )
)

;; Judge verifies a finding
(define-public (verify-finding (finding-id uint) (accurate bool) (responsible-disclosure bool))
    (let
        (
            (caller tx-sender)
            (judge-info (unwrap! (map-get? judges caller) err-not-judge))
            (finding (unwrap! (map-get? findings finding-id) err-not-found))
            (analyst-info (unwrap! (map-get? analysts (get analyst finding)) err-not-found))
        )
        (asserts! (get authorized judge-info) err-unauthorized)
        (asserts! (is-none (map-get? finding-verifications {finding-id: finding-id, judge: caller})) err-already-verified)

        ;; Record judge verification
        (map-set finding-verifications {finding-id: finding-id, judge: caller} {
            accurate: accurate,
            responsible-disclosure: responsible-disclosure,
            verified-at: stacks-block-height
        })

        ;; Update finding verification count
        (let
            (
                (new-verification-count (+ (get verification-count finding) u1))
                (is-fully-verified (>= new-verification-count min-verifications))
            )
            (map-set findings finding-id (merge finding {
                verification-count: new-verification-count,
                verified: is-fully-verified,
                accurate: (and is-fully-verified accurate),
                responsible-disclosure: (and is-fully-verified responsible-disclosure),
                verified-at: (if is-fully-verified stacks-block-height (get verified-at finding))
            }))

            ;; Update analyst stats if fully verified
            (if is-fully-verified
                (begin
                    (map-set analysts (get analyst finding) {
                        total-findings: (+ (get total-findings analyst-info) u1),
                        accurate-findings: (if accurate (+ (get accurate-findings analyst-info) u1) (get accurate-findings analyst-info)),
                        disclosure-violations: (if responsible-disclosure (get disclosure-violations analyst-info) (+ (get disclosure-violations analyst-info) u1)),
                        total-bounties: (get total-bounties analyst-info),
                        bounty-quality-score: (get bounty-quality-score analyst-info),
                        reputation-score: (calculate-reputation-score
                            (+ (get total-findings analyst-info) u1)
                            (if accurate (+ (get accurate-findings analyst-info) u1) (get accurate-findings analyst-info))
                            (if responsible-disclosure (get disclosure-violations analyst-info) (+ (get disclosure-violations analyst-info) u1))
                            (get bounty-quality-score analyst-info)
                        ),
                        registered-at: (get registered-at analyst-info)
                    })
                    (ok true)
                )
                (ok false)
            )
        )
    )
)

;; Submit a bounty claim
(define-public (submit-bounty (finding-id uint) (amount uint))
    (let
        (
            (bounty-id (var-get next-bounty-id))
            (caller tx-sender)
            (finding (unwrap! (map-get? findings finding-id) err-not-found))
        )
        (asserts! (is-some (map-get? analysts caller)) err-not-found)
        (asserts! (is-eq caller (get analyst finding)) err-unauthorized)
        (asserts! (get verified finding) err-insufficient-verifications)

        (map-set bounties bounty-id {
            analyst: caller,
            finding-id: finding-id,
            amount: amount,
            quality-rating: u0,
            verified: false,
            verification-count: u0,
            submitted-at: stacks-block-height
        })
        (var-set next-bounty-id (+ bounty-id u1))
        (ok bounty-id)
    )
)

;; Judge verifies a bounty quality (1-100 scale)
(define-public (verify-bounty (bounty-id uint) (quality-rating uint))
    (let
        (
            (caller tx-sender)
            (judge-info (unwrap! (map-get? judges caller) err-not-judge))
            (bounty (unwrap! (map-get? bounties bounty-id) err-not-found))
            (analyst-info (unwrap! (map-get? analysts (get analyst bounty)) err-not-found))
        )
        (asserts! (get authorized judge-info) err-unauthorized)
        (asserts! (<= quality-rating u100) err-invalid-score)
        (asserts! (is-none (map-get? bounty-verifications {bounty-id: bounty-id, judge: caller})) err-already-verified)

        ;; Record judge verification
        (map-set bounty-verifications {bounty-id: bounty-id, judge: caller} {
            quality-rating: quality-rating,
            verified-at: stacks-block-height
        })

        ;; Update bounty verification count
        (let
            (
                (new-verification-count (+ (get verification-count bounty) u1))
                (is-fully-verified (>= new-verification-count min-verifications))
            )
            (map-set bounties bounty-id (merge bounty {
                verification-count: new-verification-count,
                verified: is-fully-verified,
                quality-rating: (if is-fully-verified quality-rating (get quality-rating bounty))
            }))

            ;; Update analyst stats if fully verified
            (if is-fully-verified
                (let
                    (
                        (new-bounty-quality (+ (get bounty-quality-score analyst-info) quality-rating))
                        (new-total-bounties (+ (get total-bounties analyst-info) u1))
                    )
                    (map-set analysts (get analyst bounty) {
                        total-findings: (get total-findings analyst-info),
                        accurate-findings: (get accurate-findings analyst-info),
                        disclosure-violations: (get disclosure-violations analyst-info),
                        total-bounties: new-total-bounties,
                        bounty-quality-score: new-bounty-quality,
                        reputation-score: (calculate-reputation-score
                            (get total-findings analyst-info)
                            (get accurate-findings analyst-info)
                            (get disclosure-violations analyst-info)
                            new-bounty-quality
                        ),
                        registered-at: (get registered-at analyst-info)
                    })
                    (ok true)
                )
                (ok false)
            )
        )
    )
)
