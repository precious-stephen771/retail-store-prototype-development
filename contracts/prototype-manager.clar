(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-PROTOTYPE (err u101))
(define-constant ERR-DESIGN-PHASE-LOCKED (err u102))
(define-constant ERR-UNKNOWN-PROTOTYPE (err u103))

(define-map prototypes
  { prototype-id: uint }
  { name: (string-utf8 256), design-phase: uint, status: uint }
)

(define-map design-iterations
  { prototype-id: uint, iteration: uint }
  { material: (string-utf8 128), cost-estimate: uint, approved: bool }
)

(define-map cost-tracking
  { prototype-id: uint }
  { total-cost: uint, material-cost: uint, labor-cost: uint }
)

(define-map rollout-plans
  { prototype-id: uint }
  { target-locations: uint, estimated-timeline: uint, phase-count: uint }
)

(define-data-var prototype-counter uint u0)
(define-data-var total-portfolio-cost uint u0)

(define-public (create-prototype (name (string-utf8 256)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> (len name) u0) ERR-INVALID-PROTOTYPE)
    (let ((proto-id (var-get prototype-counter)))
      (map-set prototypes
        { prototype-id: proto-id }
        { name: name, design-phase: u1, status: u0 }
      )
      (var-set prototype-counter (+ proto-id u1))
      (ok proto-id)
    )
  )
)

(define-public (add-design-iteration (prototype-id uint) (iteration uint) (material (string-utf8 128)) (cost-estimate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (is-some (map-get? prototypes { prototype-id: prototype-id })) ERR-UNKNOWN-PROTOTYPE)
    (ok (map-set design-iterations
      { prototype-id: prototype-id, iteration: iteration }
      { material: material, cost-estimate: cost-estimate, approved: false }
    ))
  )
)

(define-public (approve-design (prototype-id uint) (iteration uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (if (is-some (map-get? design-iterations { prototype-id: prototype-id, iteration: iteration }))
      (begin
        (let ((iter (unwrap! (map-get? design-iterations { prototype-id: prototype-id, iteration: iteration }) ERR-DESIGN-PHASE-LOCKED)))
          (map-set design-iterations
            { prototype-id: prototype-id, iteration: iteration }
            { material: (get material iter), cost-estimate: (get cost-estimate iter), approved: true }
          )
        )
        (ok u1)
      )
      ERR-DESIGN-PHASE-LOCKED
    )
  )
)

(define-public (update-cost-estimate (prototype-id uint) (material-cost uint) (labor-cost uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (let ((total (+ material-cost labor-cost)))
      (map-set cost-tracking
        { prototype-id: prototype-id }
        { total-cost: total, material-cost: material-cost, labor-cost: labor-cost }
      )
      (var-set total-portfolio-cost (+ (var-get total-portfolio-cost) total))
      (ok total)
    )
  )
)

(define-public (set-rollout-plan (prototype-id uint) (target-locations uint) (timeline uint) (phase-count uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> target-locations u0) ERR-INVALID-PROTOTYPE)
    (ok (map-set rollout-plans
      { prototype-id: prototype-id }
      { target-locations: target-locations, estimated-timeline: timeline, phase-count: phase-count }
    ))
  )
)

(define-read-only (get-prototype (prototype-id uint))
  (map-get? prototypes { prototype-id: prototype-id })
)

(define-read-only (get-design-iteration (prototype-id uint) (iteration uint))
  (map-get? design-iterations { prototype-id: prototype-id, iteration: iteration })
)

(define-read-only (get-cost-data (prototype-id uint))
  (map-get? cost-tracking { prototype-id: prototype-id })
)

(define-read-only (get-rollout-plan (prototype-id uint))
  (map-get? rollout-plans { prototype-id: prototype-id })
)

(define-read-only (get-portfolio-cost)
  (var-get total-portfolio-cost)
)

