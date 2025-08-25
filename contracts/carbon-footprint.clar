;; Sustainable Transportation Carbon Footprint and Offset Contract
;; Handles carbon emission calculation, offset credit management, and environmental impact tracking

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-USER-NOT-FOUND (err u501))
(define-constant ERR-INVALID-INPUT (err u502))
(define-constant ERR-OFFSET-NOT-FOUND (err u503))
(define-constant ERR-INSUFFICIENT-CREDITS (err u504))
(define-constant ERR-GOAL-NOT-FOUND (err u505))
(define-constant ERR-INVALID-TRANSPORT-TYPE (err u506))
(define-constant ERR-CERTIFICATE-EXPIRED (err u507))
(define-constant ERR-ALREADY-VERIFIED (err u508))

;; Carbon emission factors (grams CO2 per km per person)
(define-constant EMISSION-CAR-SOLO u200)
(define-constant EMISSION-CAR-SHARED u100) ;; Divided by passengers
(define-constant EMISSION-BUS u80)
(define-constant EMISSION-TRAIN u60)
(define-constant EMISSION-METRO u70)
(define-constant EMISSION-TRAM u75)
(define-constant EMISSION-FERRY u90)
(define-constant EMISSION-EV-GRID u50)     ;; EV charged from grid
(define-constant EMISSION-EV-GREEN u10)    ;; EV charged from renewable

;; Offset credit types and values (grams CO2 per credit)
(define-constant OFFSET-FORESTRY u1000)
(define-constant OFFSET-RENEWABLE u800)
(define-constant OFFSET-EFFICIENCY u600)
(define-constant OFFSET-DIRECT-CAPTURE u1200)

;; Data Variables
(define-data-var next-footprint-id uint u1)
(define-data-var next-offset-id uint u1)
(define-data-var next-goal-id uint u1)
(define-data-var total-emissions-tracked uint u0)
(define-data-var total-emissions-offset uint u0)
(define-data-var total-offset-credits uint u0)

;; Data Maps
(define-map user-carbon-footprint
  { user-id: uint }
  {
    total-emissions: uint,        ;; grams CO2
    total-savings: uint,          ;; grams CO2 saved vs car
    total-offsets-purchased: uint,
    total-offsets-earned: uint,
    net-carbon-impact: int,       ;; can be negative (carbon positive)
    last-updated: uint,
    tracking-since: uint
  }
)

(define-map carbon-activities
  { activity-id: uint }
  {
    user-id: uint,
    transport-type: (string-ascii 20),
    distance-km: uint,
    emissions-generated: uint,
    emissions-saved: uint,
    activity-date: uint,
    source-contract: (string-ascii 30),
    verified: bool
  }
)

(define-map offset-credits
  { offset-id: uint }
  {
    owner-id: uint,
    credit-type: (string-ascii 30),
    co2-amount: uint,             ;; grams CO2
    purchase-price: uint,
    purchase-date: uint,
    expiry-date: uint,
    issuer: (string-ascii 100),
    certificate-hash: (string-ascii 64),
    is-used: bool,
    used-date: (optional uint)
  }
)

(define-map sustainability-goals
  { goal-id: uint }
  {
    user-id: uint,
    goal-type: (string-ascii 30), ;; "reduction", "offset", "net-zero"
    target-amount: uint,
    current-progress: uint,
    deadline: uint,
    created-at: uint,
    status: (string-ascii 20),
    reward-amount: uint
  }
)

(define-map monthly-summaries
  { user-id: uint, year: uint, month: uint }
  {
    total-emissions: uint,
    total-savings: uint,
    total-distance: uint,
    primary-transport: (string-ascii 20),
    goal-progress: uint,
    offset-credits-used: uint
  }
)

(define-map transport-impact-factors
  { transport-type: (string-ascii 20) }
  {
    emission-factor: uint,        ;; grams CO2 per km
    capacity-factor: uint,        ;; average occupancy
    efficiency-rating: uint,      ;; 1-100 scale
    last-updated: uint
  }
)

(define-map offset-marketplace
  { listing-id: uint }
  {
    seller-id: uint,
    offset-id: uint,
    price-per-gram: uint,
    quantity-available: uint,
    listing-date: uint,
    expires-at: uint,
    is-active: bool
  }
)

;; Read-only functions

(define-read-only (get-user-carbon-footprint (user-id uint))
  (map-get? user-carbon-footprint { user-id: user-id })
)

(define-read-only (get-carbon-activity (activity-id uint))
  (map-get? carbon-activities { activity-id: activity-id })
)

(define-read-only (get-offset-credit (offset-id uint))
  (map-get? offset-credits { offset-id: offset-id })
)

(define-read-only (get-sustainability-goal (goal-id uint))
  (map-get? sustainability-goals { goal-id: goal-id })
)

(define-read-only (get-monthly-summary (user-id uint) (year uint) (month uint))
  (map-get? monthly-summaries { user-id: user-id, year: year, month: month })
)

(define-read-only (get-transport-impact-factor (transport-type (string-ascii 20)))
  (map-get? transport-impact-factors { transport-type: transport-type })
)

(define-read-only (get-total-emissions-tracked)
  (var-get total-emissions-tracked)
)

(define-read-only (get-total-emissions-offset)
  (var-get total-emissions-offset)
)

(define-read-only (get-total-offset-credits)
  (var-get total-offset-credits)
)

(define-read-only (calculate-transport-emissions (transport-type (string-ascii 20)) (distance-km uint) (passengers uint))
  (let
    (
      (base-emission (get-emission-factor transport-type))
      (adjusted-emission (if (and (is-eq transport-type "car") (> passengers u1))
        (/ base-emission passengers)
        base-emission
      ))
    )
    (* adjusted-emission distance-km)
  )
)

(define-read-only (calculate-carbon-savings (transport-type (string-ascii 20)) (distance-km uint))
  (let
    (
      (car-emissions (* EMISSION-CAR-SOLO distance-km))
      (transport-emissions (calculate-transport-emissions transport-type distance-km u1))
    )
    (if (> car-emissions transport-emissions)
      (- car-emissions transport-emissions)
      u0
    )
  )
)

(define-read-only (get-user-net-impact (user-id uint))
  (match (get-user-carbon-footprint user-id)
    footprint-data (ok (get net-carbon-impact footprint-data))
    ERR-USER-NOT-FOUND
  )
)

;; Private functions

(define-private (get-emission-factor (transport-type (string-ascii 20)))
  (if (is-eq transport-type "car")
    EMISSION-CAR-SOLO
    (if (is-eq transport-type "bus")
      EMISSION-BUS
      (if (is-eq transport-type "train")
        EMISSION-TRAIN
        (if (is-eq transport-type "metro")
          EMISSION-METRO
          (if (is-eq transport-type "tram")
            EMISSION-TRAM
            (if (is-eq transport-type "ferry")
              EMISSION-FERRY
              (if (is-eq transport-type "ev-grid")
                EMISSION-EV-GRID
                (if (is-eq transport-type "ev-green")
                  EMISSION-EV-GREEN
                  EMISSION-CAR-SOLO ;; default to car emissions
                )
              )
            )
          )
        )
      )
    )
  )
)

(define-private (is-valid-transport-type (transport-type (string-ascii 20)))
  (or
    (is-eq transport-type "car")
    (is-eq transport-type "bus")
    (is-eq transport-type "train")
    (is-eq transport-type "metro")
    (is-eq transport-type "tram")
    (is-eq transport-type "ferry")
    (is-eq transport-type "ev-grid")
    (is-eq transport-type "ev-green")
  )
)

(define-private (get-current-month)
  ;; Simplified month calculation
  (mod (/ block-height u4320) u12) ;; ~30 days per month
)

(define-private (get-current-year)
  ;; Simplified year calculation
  (+ u2024 (/ block-height u51840)) ;; ~365 days per year
)

(define-private (update-monthly-summary (user-id uint) (emissions uint) (savings uint) (distance uint) (transport-type (string-ascii 20)))
  (let
    (
      (current-year (get-current-year))
      (current-month (get-current-month))
      (existing-summary (default-to
        {
          total-emissions: u0,
          total-savings: u0,
          total-distance: u0,
          primary-transport: transport-type,
          goal-progress: u0,
          offset-credits-used: u0
        }
        (get-monthly-summary user-id current-year current-month)
      ))
    )
    (map-set monthly-summaries
      { user-id: user-id, year: current-year, month: current-month }
      {
        total-emissions: (+ (get total-emissions existing-summary) emissions),
        total-savings: (+ (get total-savings existing-summary) savings),
        total-distance: (+ (get total-distance existing-summary) distance),
        primary-transport: transport-type,
        goal-progress: (get goal-progress existing-summary),
        offset-credits-used: (get offset-credits-used existing-summary)
      }
    )
  )
)

;; Public functions

(define-public (initialize-user-footprint (user-id uint))
  (begin
    (asserts! (> user-id u0) ERR-USER-NOT-FOUND)
    (asserts! (is-none (get-user-carbon-footprint user-id)) ERR-INVALID-INPUT)

    (map-set user-carbon-footprint
      { user-id: user-id }
      {
        total-emissions: u0,
        total-savings: u0,
        total-offsets-purchased: u0,
        total-offsets-earned: u0,
        net-carbon-impact: 0,
        last-updated: block-height,
        tracking-since: block-height
      }
    )

    (ok true)
  )
)

(define-public (record-transport-activity
  (user-id uint)
  (transport-type (string-ascii 20))
  (distance-km uint)
  (passengers uint)
  (source-contract (string-ascii 30)))
  (let
    (
      (activity-id (var-get next-footprint-id))
      (emissions (calculate-transport-emissions transport-type distance-km passengers))
      (savings (calculate-carbon-savings transport-type distance-km))
      (footprint-data (unwrap! (get-user-carbon-footprint user-id) ERR-USER-NOT-FOUND))
    )
    ;; Only allow calls from system contracts
    (asserts! (is-eq contract-caller CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-transport-type transport-type) ERR-INVALID-TRANSPORT-TYPE)
    (asserts! (and (> distance-km u0) (< distance-km u1000)) ERR-INVALID-INPUT)

    ;; Record activity
    (map-set carbon-activities
      { activity-id: activity-id }
      {
        user-id: user-id,
        transport-type: transport-type,
        distance-km: distance-km,
        emissions-generated: emissions,
        emissions-saved: savings,
        activity-date: block-height,
        source-contract: source-contract,
        verified: true
      }
    )

    ;; Update user footprint
    (let
      (
        (new-total-emissions (+ (get total-emissions footprint-data) emissions))
        (new-total-savings (+ (get total-savings footprint-data) savings))
        (new-net-impact (- (to-int new-total-savings) (to-int new-total-emissions)))
      )
      (map-set user-carbon-footprint
        { user-id: user-id }
        (merge footprint-data
          {
            total-emissions: new-total-emissions,
            total-savings: new-total-savings,
            net-carbon-impact: new-net-impact,
            last-updated: block-height
          }
        )
      )
    )

    ;; Update monthly summary
    (update-monthly-summary user-id emissions savings distance-km transport-type)

    ;; Update global counters
    (var-set next-footprint-id (+ activity-id u1))
    (var-set total-emissions-tracked (+ (var-get total-emissions-tracked) emissions))

    (ok activity-id)
  )
)

(define-public (purchase-offset-credits
  (user-id uint)
  (credit-type (string-ascii 30))
  (co2-amount uint)
  (price uint)
  (issuer (string-ascii 100))
  (certificate-hash (string-ascii 64))
  (expiry-date uint))
  (let
    (
      (offset-id (var-get next-offset-id))
      (footprint-data (unwrap! (get-user-carbon-footprint user-id) ERR-USER-NOT-FOUND))
    )
    (asserts! (> user-id u0) ERR-USER-NOT-FOUND)
    (asserts! (and (> co2-amount u0) (< co2-amount u1000000)) ERR-INVALID-INPUT)
    (asserts! (> expiry-date block-height) ERR-INVALID-INPUT)

    ;; Create offset credit
    (map-set offset-credits
      { offset-id: offset-id }
      {
        owner-id: user-id,
        credit-type: credit-type,
        co2-amount: co2-amount,
        purchase-price: price,
        purchase-date: block-height,
        expiry-date: expiry-date,
        issuer: issuer,
        certificate-hash: certificate-hash,
        is-used: false,
        used-date: none
      }
    )

    ;; Update user footprint
    (map-set user-carbon-footprint
      { user-id: user-id }
      (merge footprint-data
        {
          total-offsets-purchased: (+ (get total-offsets-purchased footprint-data) co2-amount),
          net-carbon-impact: (- (get net-carbon-impact footprint-data) (to-int co2-amount)),
          last-updated: block-height
        }
      )
    )

    ;; Update counters
    (var-set next-offset-id (+ offset-id u1))
    (var-set total-offset-credits (+ (var-get total-offset-credits) co2-amount))

    (ok offset-id)
  )
)

(define-public (use-offset-credits (user-id uint) (offset-id uint) (amount uint))
  (let
    (
      (credit-data (unwrap! (get-offset-credit offset-id) ERR-OFFSET-NOT-FOUND))
      (footprint-data (unwrap! (get-user-carbon-footprint user-id) ERR-USER-NOT-FOUND))
    )
    (asserts! (is-eq (get owner-id credit-data) user-id) ERR-NOT-AUTHORIZED)
    (asserts! (not (get is-used credit-data)) ERR-ALREADY-VERIFIED)
    (asserts! (> (get expiry-date credit-data) block-height) ERR-CERTIFICATE-EXPIRED)
    (asserts! (<= amount (get co2-amount credit-data)) ERR-INSUFFICIENT-CREDITS)

    ;; Mark credit as used
    (map-set offset-credits
      { offset-id: offset-id }
      (merge credit-data
        {
          is-used: true,
          used-date: (some block-height)
        }
      )
    )

    ;; Update global offset counter
    (var-set total-emissions-offset (+ (var-get total-emissions-offset) amount))

    (ok true)
  )
)

(define-public (create-sustainability-goal
  (user-id uint)
  (goal-type (string-ascii 30))
  (target-amount uint)
  (deadline uint)
  (reward-amount uint))
  (let
    (
      (goal-id (var-get next-goal-id))
    )
    (asserts! (> user-id u0) ERR-USER-NOT-FOUND)
    (asserts! (> target-amount u0) ERR-INVALID-INPUT)
    (asserts! (> deadline block-height) ERR-INVALID-INPUT)

    (map-set sustainability-goals
      { goal-id: goal-id }
      {
        user-id: user-id,
        goal-type: goal-type,
        target-amount: target-amount,
        current-progress: u0,
        deadline: deadline,
        created-at: block-height,
        status: "active",
        reward-amount: reward-amount
      }
    )

    (var-set next-goal-id (+ goal-id u1))
    (ok goal-id)
  )
)

(define-public (update-goal-progress (goal-id uint) (progress-amount uint))
  (let
    (
      (goal-data (unwrap! (get-sustainability-goal goal-id) ERR-GOAL-NOT-FOUND))
      (new-progress (+ (get current-progress goal-data) progress-amount))
      (target (get target-amount goal-data))
    )
    ;; Only allow calls from system contracts
    (asserts! (is-eq contract-caller CONTRACT-OWNER) ERR-NOT-AUTHORIZED)

    (map-set sustainability-goals
      { goal-id: goal-id }
      (merge goal-data
        {
          current-progress: new-progress,
          status: (if (>= new-progress target) "completed" "active")
        }
      )
    )

    (ok (>= new-progress target))
  )
)

(define-public (award-offset-credits (user-id uint) (amount uint) (reason (string-ascii 100)))
  (let
    (
      (offset-id (var-get next-offset-id))
      (footprint-data (unwrap! (get-user-carbon-footprint user-id) ERR-USER-NOT-FOUND))
    )
    ;; Only contract owner can award credits
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> amount u0) ERR-INVALID-INPUT)

    ;; Create earned offset credit
    (map-set offset-credits
      { offset-id: offset-id }
      {
        owner-id: user-id,
        credit-type: "earned",
        co2-amount: amount,
        purchase-price: u0,
        purchase-date: block-height,
        expiry-date: (+ block-height u52560), ;; 1 year expiry
        issuer: "system",
        certificate-hash: "earned-credit",
        is-used: false,
        used-date: none
      }
    )

    ;; Update user footprint
    (map-set user-carbon-footprint
      { user-id: user-id }
      (merge footprint-data
        {
          total-offsets-earned: (+ (get total-offsets-earned footprint-data) amount),
          net-carbon-impact: (- (get net-carbon-impact footprint-data) (to-int amount)),
          last-updated: block-height
        }
      )
    )

    (var-set next-offset-id (+ offset-id u1))
    (var-set total-offset-credits (+ (var-get total-offset-credits) amount))

    (ok offset-id)
  )
)

(define-public (generate-impact-report (user-id uint))
  (let
    (
      (footprint-data (unwrap! (get-user-carbon-footprint user-id) ERR-USER-NOT-FOUND))
      (current-year (get-current-year))
      (current-month (get-current-month))
      (monthly-data (get-monthly-summary user-id current-year current-month))
    )
    (ok {
      total-emissions: (get total-emissions footprint-data),
      total-savings: (get total-savings footprint-data),
      net-impact: (get net-carbon-impact footprint-data),
      offset-credits: (+ (get total-offsets-purchased footprint-data) (get total-offsets-earned footprint-data)),
      tracking-period: (- block-height (get tracking-since footprint-data)),
      monthly-emissions: (match monthly-data summary (get total-emissions summary) u0),
      monthly-savings: (match monthly-data summary (get total-savings summary) u0)
    })
  )
)
