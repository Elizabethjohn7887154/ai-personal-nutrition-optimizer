;; metabolic-profile-analyzer
;; A smart contract that processes and stores user metabolic profile data
;; version: 1.0
;; summary: Processes genetic data, microbiome test results, blood work, and continuous glucose monitoring
;; description: Identifies food sensitivities and optimal macro ratios for the user's metabolism, tracks how different foods affect energy levels and biomarkers, and updates recommendations as health metrics evolve.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-data (err u104))
(define-constant err-profile-locked (err u105))

;; Data structures

;; Metabolic profile structure
(define-map metabolic-profiles 
  { user: principal } 
  {
    genetic-data: (optional (string-utf8 500)),
    microbiome-data: (optional (string-utf8 500)),
    blood-work: (optional (string-utf8 500)),
    glucose-monitoring: (optional (string-utf8 500)),
    last-updated: uint,
    is-locked: bool,
    food-sensitivities: (list 20 (string-utf8 30)),
    optimal-macros: {
      protein-percent: uint,
      carb-percent: uint,
      fat-percent: uint
    }
  }
)

;; Energy metrics tracking for specific foods
(define-map food-energy-metrics
  { user: principal, food-id: (string-utf8 30) }
  {
    energy-level: uint,  ;; Scale of 1-10
    glucose-impact: int, ;; Positive or negative impact on glucose
    timestamp: uint
  }
)

;; Access control for third-party apps
(define-map access-grants
  { user: principal, app-id: principal }
  {
    can-read: bool,
    can-write: bool,
    granted-at: uint,
    expires-at: uint
  }
)

;; Initialize food categories for classification
(define-data-var food-categories (list 10 (string-utf8 20)) 
  (list 
    u"protein" 
    u"vegetables" 
    u"fruits" 
    u"grains" 
    u"dairy" 
    u"fats" 
    u"sugars" 
    u"processed" 
    u"beverages" 
    u"supplements"
  )
)

;; Public functions

;; Create or update metabolic profile
(define-public (set-metabolic-profile 
                (genetic-data (optional (string-utf8 500)))
                (microbiome-data (optional (string-utf8 500)))
                (blood-work (optional (string-utf8 500)))
                (glucose-monitoring (optional (string-utf8 500)))
                (food-sensitivities (list 20 (string-utf8 30)))
                (protein-percent uint)
                (carb-percent uint)
                (fat-percent uint))
  (let ((user tx-sender))
    (asserts! (and (<= protein-percent u100) 
                  (<= carb-percent u100) 
                  (<= fat-percent u100)
                  (is-eq (+ protein-percent carb-percent fat-percent) u100))
              err-invalid-data)
    
    (asserts! (not (is-profile-locked user)) err-profile-locked)
    
    (ok (map-set metabolic-profiles
      { user: user }
      {
        genetic-data: genetic-data,
        microbiome-data: microbiome-data,
        blood-work: blood-work,
        glucose-monitoring: glucose-monitoring,
last-updated: u0,
        is-locked: false,
        food-sensitivities: food-sensitivities,
        optimal-macros: {
          protein-percent: protein-percent,
          carb-percent: carb-percent,
          fat-percent: fat-percent
        }
      }))))

;; Record energy level after consuming specific food
(define-public (record-food-energy-impact (food-id (string-utf8 30)) (energy-level uint) (glucose-impact int))
  (let ((user tx-sender))
    (asserts! (and (>= energy-level u1) (<= energy-level u10)) err-invalid-data)
    (asserts! (profile-exists user) err-not-found)
    
    (ok (map-set food-energy-metrics
      { user: user, food-id: food-id }
      {
        energy-level: energy-level,
        glucose-impact: glucose-impact,
timestamp: u0
      }))))

;; Lock profile to prevent changes (for privacy or data integrity)
(define-public (lock-profile)
  (let ((user tx-sender)
        (profile-data (unwrap! (map-get? metabolic-profiles { user: user }) err-not-found)))
    
    (ok (map-set metabolic-profiles
      { user: user }
      (merge profile-data { is-locked: true })))))

;; Unlock profile to allow changes
(define-public (unlock-profile)
  (let ((user tx-sender)
        (profile-data (unwrap! (map-get? metabolic-profiles { user: user }) err-not-found)))
    
    (ok (map-set metabolic-profiles
      { user: user }
      (merge profile-data { is-locked: false })))))

;; Grant access to a third-party app
(define-public (grant-app-access (app-id principal) (can-read bool) (can-write bool) (duration uint))
(let ((user tx-sender)
        (current-time u0))
    
    (ok (map-set access-grants
      { user: user, app-id: app-id }
      {
        can-read: can-read,
        can-write: can-write,
        granted-at: current-time,
        expires-at: (+ current-time duration)
      }))))

;; Revoke access from a third-party app
(define-public (revoke-app-access (app-id principal))
  (let ((user tx-sender))
    (map-delete access-grants { user: user, app-id: app-id })
    (ok true)))

;; Get food sensitivity score for a specific food
(define-public (get-food-sensitivity-score (food-id (string-utf8 30)))
  (let ((user tx-sender)
        (profile-data (unwrap! (map-get? metabolic-profiles { user: user }) err-not-found))
        (sensitivities (get food-sensitivities profile-data)))
    
    (ok (if (is-some (index-of sensitivities food-id)) u10 u0))))

;; Read-only functions

;; Check if a profile exists
(define-read-only (profile-exists (user principal))
  (is-some (map-get? metabolic-profiles { user: user })))

;; Check if a profile is locked
(define-read-only (is-profile-locked (user principal))
  (default-to false (get is-locked (map-get? metabolic-profiles { user: user }))))

;; Get a user's optimal macro ratios
(define-read-only (get-optimal-macros (user principal))
  (get optimal-macros (map-get? metabolic-profiles { user: user })))

;; Check if an app has access to a user's data
(define-read-only (has-app-access (user principal) (app-id principal))
(let ((access (map-get? access-grants { user: user, app-id: app-id }))
        (current-time u0))
    (and 
      (is-some access)
      (< current-time (get expires-at (unwrap-panic access)))
      (get can-read (unwrap-panic access)))))

;; Get all food sensitivities for a user
(define-read-only (get-food-sensitivities (user principal))
  (default-to (list) (get food-sensitivities (map-get? metabolic-profiles { user: user }))))

;; Get energy impact metrics for a specific food
(define-read-only (get-food-energy-metrics (user principal) (food-id (string-utf8 30)))
  (map-get? food-energy-metrics { user: user, food-id: food-id }))

;; Get available food categories for classification
(define-read-only (get-food-categories)
  (var-get food-categories))

;; Private functions

;; Helper function to validate metabolic data format (simplified)
(define-private (is-valid-data (data (string-utf8 500)))
  (> (len data) u0))
