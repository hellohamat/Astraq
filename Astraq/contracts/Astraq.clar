;; Astraq - Interstellar Fleet Management Smart Contract
;; A comprehensive space fleet management system for Stacks blockchain

;; Constants
(define-constant FLEET-ADMIRAL tx-sender)
(define-constant ERR-ADMIRAL-ONLY (err u400))
(define-constant ERR-CLEARANCE-DENIED (err u401))
(define-constant ERR-FLEET-NOT-FOUND (err u402))
(define-constant ERR-VESSEL-NOT-FOUND (err u403))
(define-constant ERR-INSUFFICIENT-FUEL (err u404))
(define-constant ERR-INVALID-CAPACITY (err u405))
(define-constant ERR-FLEET-EXISTS (err u406))
(define-constant ERR-INVALID-ALLOCATION (err u407))
(define-constant ERR-VESSEL-EXISTS (err u408))

;; Data Variables
(define-data-var next-fleet-id uint u1)
(define-data-var next-vessel-id uint u1)
(define-data-var federation-tax uint u420) ;; 4.2% in basis points (10000 = 100%)

;; Data Maps
(define-map space-fleets 
  { fleet-id: uint }
  {
    commander: principal,
    designation: (string-ascii 64),
    mission-brief: (string-ascii 256),
    total-firepower: uint,
    deployed-at: uint,
    is-operational: bool
  }
)

(define-map fleet-vessels
  { fleet-id: uint, vessel-id: uint }
  {
    ship-class: (string-ascii 12),
    vessel-name: (string-ascii 64),
    crew-capacity: uint,
    tactical-weight: uint,
    combat-rating: uint,
    last-maintenance: uint
  }
)

(define-map commander-fleets
  { commander: principal }
  { fleet-ids: (list 100 uint) }
)

(define-map vessel-registry
  { vessel-id: uint }
  {
    hull-designation: (string-ascii 12),
    model-name: (string-ascii 64),
    shipyard-origin: (optional principal),
    is-prototype: bool,
    engine-type: uint
  }
)

(define-map fleet-clearance
  { fleet-id: uint, officer: principal }
  { can-monitor: bool, can-command: bool, can-modify: bool }
)

;; Public Functions

;; Deploy new space fleet
(define-public (deploy-fleet (designation (string-ascii 64)) (mission-brief (string-ascii 256)))
  (let
    (
      (fleet-id (var-get next-fleet-id))
      (current-commander tx-sender)
    )
    (asserts! (> (len designation) u0) ERR-INVALID-CAPACITY)
    (asserts! (is-none (map-get? space-fleets { fleet-id: fleet-id })) ERR-FLEET-EXISTS)
    
    ;; Create fleet
    (map-set space-fleets
      { fleet-id: fleet-id }
      {
        commander: current-commander,
        designation: designation,
        mission-brief: mission-brief,
        total-firepower: u0,
        deployed-at: stacks-block-height,
        is-operational: true
      }
    )
    
    ;; Update commander fleets
    (match (map-get? commander-fleets { commander: current-commander })
      existing-fleets 
        (map-set commander-fleets
          { commander: current-commander }
          { fleet-ids: (unwrap! (as-max-len? (append (get fleet-ids existing-fleets) fleet-id) u100) ERR-INVALID-CAPACITY) }
        )
      (map-set commander-fleets
        { commander: current-commander }
        { fleet-ids: (list fleet-id) }
      )
    )
    
    ;; Increment fleet ID
    (var-set next-fleet-id (+ fleet-id u1))
    
    (ok fleet-id)
  )
)

;; Assign vessel to fleet
(define-public (assign-vessel-to-fleet 
  (fleet-id uint) 
  (ship-class (string-ascii 12))
  (vessel-name (string-ascii 64))
  (crew-capacity uint)
  (tactical-weight uint)
)
  (let
    (
      (vessel-id (var-get next-vessel-id))
      (fleet (unwrap! (map-get? space-fleets { fleet-id: fleet-id }) ERR-FLEET-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get commander fleet)) ERR-CLEARANCE-DENIED)
    (asserts! (> crew-capacity u0) ERR-INVALID-CAPACITY)
    (asserts! (<= tactical-weight u10000) ERR-INVALID-ALLOCATION)
    (asserts! (get is-operational fleet) ERR-CLEARANCE-DENIED)
    
    ;; Add vessel to fleet
    (map-set fleet-vessels
      { fleet-id: fleet-id, vessel-id: vessel-id }
      {
        ship-class: ship-class,
        vessel-name: vessel-name,
        crew-capacity: crew-capacity,
        tactical-weight: tactical-weight,
        combat-rating: crew-capacity,
        last-maintenance: stacks-block-height
      }
    )
    
    ;; Update fleet total firepower
    (map-set space-fleets
      { fleet-id: fleet-id }
      (merge fleet { total-firepower: (+ (get total-firepower fleet) crew-capacity) })
    )
    
    ;; Increment vessel ID
    (var-set next-vessel-id (+ vessel-id u1))
    
    (ok vessel-id)
  )
)

;; Update vessel crew capacity
(define-public (update-vessel-capacity (fleet-id uint) (vessel-id uint) (new-capacity uint))
  (let
    (
      (fleet (unwrap! (map-get? space-fleets { fleet-id: fleet-id }) ERR-FLEET-NOT-FOUND))
      (vessel (unwrap! (map-get? fleet-vessels { fleet-id: fleet-id, vessel-id: vessel-id }) ERR-VESSEL-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get commander fleet)) ERR-CLEARANCE-DENIED)
    (asserts! (> new-capacity u0) ERR-INVALID-CAPACITY)
    (asserts! (get is-operational fleet) ERR-CLEARANCE-DENIED)
    
    (let
      (
        (old-capacity (get crew-capacity vessel))
        (capacity-difference (if (> new-capacity old-capacity) 
                             (- new-capacity old-capacity) 
                             (- old-capacity new-capacity)))
        (new-total-firepower (if (> new-capacity old-capacity)
                             (+ (get total-firepower fleet) capacity-difference)
                             (- (get total-firepower fleet) capacity-difference)))
      )
      
      ;; Update vessel
      (map-set fleet-vessels
        { fleet-id: fleet-id, vessel-id: vessel-id }
        (merge vessel { 
          crew-capacity: new-capacity, 
          combat-rating: new-capacity,
          last-maintenance: stacks-block-height 
        })
      )
      
      ;; Update fleet total firepower
      (map-set space-fleets
        { fleet-id: fleet-id }
        (merge fleet { total-firepower: new-total-firepower })
      )
      
      (ok true)
    )
  )
)

;; Decommission vessel from fleet
(define-public (decommission-vessel-from-fleet (fleet-id uint) (vessel-id uint))
  (let
    (
      (fleet (unwrap! (map-get? space-fleets { fleet-id: fleet-id }) ERR-FLEET-NOT-FOUND))
      (vessel (unwrap! (map-get? fleet-vessels { fleet-id: fleet-id, vessel-id: vessel-id }) ERR-VESSEL-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get commander fleet)) ERR-CLEARANCE-DENIED)
    (asserts! (get is-operational fleet) ERR-CLEARANCE-DENIED)
    
    ;; Remove vessel
    (map-delete fleet-vessels { fleet-id: fleet-id, vessel-id: vessel-id })
    
    ;; Update fleet total firepower
    (map-set space-fleets
      { fleet-id: fleet-id }
      (merge fleet { total-firepower: (- (get total-firepower fleet) (get combat-rating vessel)) })
    )
    
    (ok true)
  )
)

;; Grant fleet clearance
(define-public (grant-fleet-clearance 
  (fleet-id uint) 
  (officer principal) 
  (can-monitor bool) 
  (can-command bool) 
  (can-modify bool)
)
  (let
    (
      (fleet (unwrap! (map-get? space-fleets { fleet-id: fleet-id }) ERR-FLEET-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get commander fleet)) ERR-CLEARANCE-DENIED)
    
    (map-set fleet-clearance
      { fleet-id: fleet-id, officer: officer }
      { can-monitor: can-monitor, can-command: can-command, can-modify: can-modify }
    )
    
    (ok true)
  )
)

;; Stand down fleet
(define-public (stand-down-fleet (fleet-id uint))
  (let
    (
      (fleet (unwrap! (map-get? space-fleets { fleet-id: fleet-id }) ERR-FLEET-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get commander fleet)) ERR-CLEARANCE-DENIED)
    
    (map-set space-fleets
      { fleet-id: fleet-id }
      (merge fleet { is-operational: false })
    )
    
    (ok true)
  )
)

;; Reactivate fleet
(define-public (reactivate-fleet (fleet-id uint))
  (let
    (
      (fleet (unwrap! (map-get? space-fleets { fleet-id: fleet-id }) ERR-FLEET-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get commander fleet)) ERR-CLEARANCE-DENIED)
    
    (map-set space-fleets
      { fleet-id: fleet-id }
      (merge fleet { is-operational: true })
    )
    
    (ok true)
  )
)

;; Admin function to update federation tax
(define-public (set-federation-tax (new-tax uint))
  (begin
    (asserts! (is-eq tx-sender FLEET-ADMIRAL) ERR-ADMIRAL-ONLY)
    (asserts! (<= new-tax u1000) ERR-INVALID-ALLOCATION) ;; Max 10%
    (var-set federation-tax new-tax)
    (ok true)
  )
)

;; Read-only Functions

;; Get fleet details
(define-read-only (get-fleet (fleet-id uint))
  (map-get? space-fleets { fleet-id: fleet-id })
)

;; Get fleet vessel
(define-read-only (get-fleet-vessel (fleet-id uint) (vessel-id uint))
  (map-get? fleet-vessels { fleet-id: fleet-id, vessel-id: vessel-id })
)

;; Get commander fleets
(define-read-only (get-commander-fleets (commander principal))
  (map-get? commander-fleets { commander: commander })
)

;; Get fleet clearance
(define-read-only (get-fleet-clearance (fleet-id uint) (officer principal))
  (map-get? fleet-clearance { fleet-id: fleet-id, officer: officer })
)

;; Check if officer can access fleet
(define-read-only (can-access-fleet (fleet-id uint) (officer principal))
  (match (map-get? space-fleets { fleet-id: fleet-id })
    fleet
      (if (is-eq officer (get commander fleet))
        (ok true)
        (match (map-get? fleet-clearance { fleet-id: fleet-id, officer: officer })
          clearance (ok (get can-monitor clearance))
          (ok false)
        )
      )
    ERR-FLEET-NOT-FOUND
  )
)

;; Get federation tax
(define-read-only (get-federation-tax)
  (var-get federation-tax)
)

;; Get next fleet ID
(define-read-only (get-next-fleet-id)
  (var-get next-fleet-id)
)

;; Get next vessel ID
(define-read-only (get-next-vessel-id)
  (var-get next-vessel-id)
)

;; Get fleet admiral
(define-read-only (get-fleet-admiral)
  FLEET-ADMIRAL
)