(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))

(define-map demand-forecasts
  { forecast-id: uint }
  {
    route-id: (string-ascii 50),
    analyst: principal,
    period-start: uint,
    period-end: uint,
    projected-demand: uint,
    confidence-level: uint,
    created-at: uint
  }
)

(define-map capacity-evaluations
  { evaluation-id: uint }
  {
    fleet-id: (string-ascii 50),
    evaluator: principal,
    total-capacity: uint,
    utilized-capacity: uint,
    available-capacity: uint,
    efficiency-score: uint,
    evaluation-date: uint
  }
)

(define-map resource-allocations
  { allocation-id: uint }
  {
    route-id: (string-ascii 50),
    vehicle-count: uint,
    driver-count: uint,
    allocated-by: principal,
    start-period: uint,
    end-period: uint,
    status: (string-ascii 20)
  }
)

(define-map optimization-reports
  { report-id: uint }
  {
    consultant: principal,
    analysis-period: uint,
    cost-savings: uint,
    efficiency-gain: uint,
    recommendations: (string-ascii 200),
    generated-at: uint
  }
)

(define-data-var forecast-nonce uint u0)
(define-data-var evaluation-nonce uint u0)
(define-data-var allocation-nonce uint u0)
(define-data-var report-nonce uint u0)

(define-public (create-demand-forecast (route-id (string-ascii 50)) (period-start uint) (period-end uint) (projected-demand uint) (confidence-level uint))
  (let
    (
      (forecast-id (+ (var-get forecast-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (< period-start period-end) err-invalid-input)
    (map-set demand-forecasts
      { forecast-id: forecast-id }
      {
        route-id: route-id,
        analyst: tx-sender,
        period-start: period-start,
        period-end: period-end,
        projected-demand: projected-demand,
        confidence-level: confidence-level,
        created-at: burn-block-height
      }
    )
    (var-set forecast-nonce forecast-id)
    (ok forecast-id)
  )
)

(define-public (evaluate-capacity (fleet-id (string-ascii 50)) (total-capacity uint) (utilized-capacity uint))
  (let
    (
      (evaluation-id (+ (var-get evaluation-nonce) u1))
      (available (- total-capacity utilized-capacity))
      (efficiency (/ (* utilized-capacity u100) total-capacity))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= utilized-capacity total-capacity) err-invalid-input)
    (map-set capacity-evaluations
      { evaluation-id: evaluation-id }
      {
        fleet-id: fleet-id,
        evaluator: tx-sender,
        total-capacity: total-capacity,
        utilized-capacity: utilized-capacity,
        available-capacity: available,
        efficiency-score: efficiency,
        evaluation-date: burn-block-height
      }
    )
    (var-set evaluation-nonce evaluation-id)
    (ok evaluation-id)
  )
)

(define-public (allocate-resources (route-id (string-ascii 50)) (vehicle-count uint) (driver-count uint) (start-period uint) (end-period uint))
  (let
    (
      (allocation-id (+ (var-get allocation-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (< start-period end-period) err-invalid-input)
    (map-set resource-allocations
      { allocation-id: allocation-id }
      {
        route-id: route-id,
        vehicle-count: vehicle-count,
        driver-count: driver-count,
        allocated-by: tx-sender,
        start-period: start-period,
        end-period: end-period,
        status: "active"
      }
    )
    (var-set allocation-nonce allocation-id)
    (ok allocation-id)
  )
)

(define-public (update-allocation-status (allocation-id uint) (new-status (string-ascii 20)))
  (let
    (
      (allocation (unwrap! (map-get? resource-allocations { allocation-id: allocation-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set resource-allocations
      { allocation-id: allocation-id }
      (merge allocation { status: new-status })
    )
    (ok true)
  )
)

(define-public (generate-optimization-report (analysis-period uint) (cost-savings uint) (efficiency-gain uint) (recommendations (string-ascii 200)))
  (let
    (
      (report-id (+ (var-get report-nonce) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set optimization-reports
      { report-id: report-id }
      {
        consultant: tx-sender,
        analysis-period: analysis-period,
        cost-savings: cost-savings,
        efficiency-gain: efficiency-gain,
        recommendations: recommendations,
        generated-at: burn-block-height
      }
    )
    (var-set report-nonce report-id)
    (ok report-id)
  )
)

(define-read-only (get-forecast (forecast-id uint))
  (map-get? demand-forecasts { forecast-id: forecast-id })
)

(define-read-only (get-evaluation (evaluation-id uint))
  (map-get? capacity-evaluations { evaluation-id: evaluation-id })
)

(define-read-only (get-allocation (allocation-id uint))
  (map-get? resource-allocations { allocation-id: allocation-id })
)

(define-read-only (get-optimization-report (report-id uint))
  (map-get? optimization-reports { report-id: report-id })
)
