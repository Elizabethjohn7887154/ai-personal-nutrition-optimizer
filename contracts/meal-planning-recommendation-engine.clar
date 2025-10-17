;; meal-planning-recommendation-engine
;; A smart contract that generates personalized meal plans based on metabolic profile data
;; version: 1.0
;; summary: Generates personalized meal plans optimized for nutritional targets and taste preferences
;; description: Uses computer vision to analyze food photos and estimate nutritional content, suggests ingredient substitutions to accommodate dietary restrictions, and creates shopping lists organized by store layout for efficient grocery runs.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-data (err u104))
(define-constant max-meal-count u7)
(define-constant max-ingredients-per-meal u20)

;; Data structures

;; User taste preferences
(define-map user-preferences
  { user: principal }
  {
    flavor-profiles: (list 5 (string-utf8 20)), ;; sweet, salty, sour, bitter, umami
    preferred-cuisines: (list 10 (string-utf8 30)),
    disliked-ingredients: (list 20 (string-utf8 30)),
    dietary-restrictions: (list 10 (string-utf8 30)),
    last-updated: uint
  }
)

;; Meal plan structure
(define-map meal-plans
  { user: principal, plan-id: uint }
  {
    name: (string-utf8 100),
    created-at: uint,
    expires-at: uint,
    is-active: bool,
    target-calories: uint,
    target-protein: uint, ;; in grams
    target-carbs: uint,   ;; in grams
    target-fat: uint,     ;; in grams
    days: uint            ;; number of days in the plan
  }
)

;; Individual meal structure
(define-map meals
  { plan-id: uint, day: uint, meal-number: uint }
  {
    name: (string-utf8 100),
    calories: uint,
    protein: uint,
    carbs: uint,
    fat: uint,
    ingredients: (list 20 (string-utf8 50)),
    preparation-time: uint,  ;; in minutes
    cooking-instructions: (optional (string-utf8 1000))
  }
)

;; Shopping list by store section
(define-map shopping-lists
  { user: principal, plan-id: uint }
  {
    produce: (list 50 (string-utf8 50)),
    meat-seafood: (list 30 (string-utf8 50)),
    dairy: (list 20 (string-utf8 50)),
    bakery: (list 20 (string-utf8 50)),
    pantry: (list 50 (string-utf8 50)),
    frozen: (list 20 (string-utf8 50)),
    other: (list 20 (string-utf8 50)),
    generated-at: uint
  }
)

;; Food photo analysis results
(define-map food-analysis
  { user: principal, photo-id: (string-utf8 50) }
  {
    food-name: (string-utf8 50),
    estimated-calories: uint,
    estimated-protein: uint,
    estimated-carbs: uint,
    estimated-fat: uint,
    confidence-score: uint,  ;; 0-100
    timestamp: uint
  }
)

;; Counter for plan IDs
(define-data-var last-plan-id uint u0)

;; Public functions

;; Set or update user preferences
(define-public (set-user-preferences
                (flavor-profiles (list 5 (string-utf8 20)))
                (preferred-cuisines (list 10 (string-utf8 30)))
                (disliked-ingredients (list 20 (string-utf8 30)))
                (dietary-restrictions (list 10 (string-utf8 30))))
  (let ((user tx-sender))
    (ok (map-set user-preferences
      { user: user }
      {
        flavor-profiles: flavor-profiles,
        preferred-cuisines: preferred-cuisines,
        disliked-ingredients: disliked-ingredients,
        dietary-restrictions: dietary-restrictions,
last-updated: u0
      }))))

;; Generate a new meal plan based on user preferences and nutritional targets
(define-public (generate-meal-plan
                (name (string-utf8 100))
                (days uint)
                (target-calories uint)
                (target-protein uint)
                (target-carbs uint)
                (target-fat uint)
                (duration-days uint))
(let ((user tx-sender)
        (new-plan-id (+ (var-get last-plan-id) u1))
        (current-time u0))
    
    ;; Input validation
    (asserts! (and (> days u0) (<= days u30)) err-invalid-data)
    (asserts! (> target-calories u0) err-invalid-data)
    (asserts! (> duration-days u0) err-invalid-data)
    
    ;; Create the meal plan
    (map-set meal-plans
      { user: user, plan-id: new-plan-id }
      {
        name: name,
        created-at: current-time,
expires-at: (+ current-time duration-days), ;; added as block height
        is-active: true,
        target-calories: target-calories,
        target-protein: target-protein,
        target-carbs: target-carbs,
        target-fat: target-fat,
        days: days
      })
    
    ;; Update plan ID counter
    (var-set last-plan-id new-plan-id)
    
    ;; Create an empty shopping list for this plan
    (map-set shopping-lists
      { user: user, plan-id: new-plan-id }
      {
        produce: (list),
        meat-seafood: (list),
        dairy: (list),
        bakery: (list),
        pantry: (list),
        frozen: (list),
        other: (list),
        generated-at: current-time
      })
    
    (ok new-plan-id)))

;; Add a meal to a plan
(define-public (add-meal
                (plan-id uint)
                (day uint)
                (meal-number uint)
                (name (string-utf8 100))
                (calories uint)
                (protein uint)
                (carbs uint)
                (fat uint)
                (ingredients (list 20 (string-utf8 50)))
                (preparation-time uint)
                (cooking-instructions (optional (string-utf8 1000))))
  (let ((user tx-sender)
        (plan-data (unwrap! (map-get? meal-plans { user: user, plan-id: plan-id }) err-not-found)))
    
    ;; Input validation
    (asserts! (is-eq (get is-active plan-data) true) err-unauthorized)
    (asserts! (and (> day u0) (<= day (get days plan-data))) err-invalid-data)
    (asserts! (and (> meal-number u0) (<= meal-number max-meal-count)) err-invalid-data)
    (asserts! (<= (len ingredients) max-ingredients-per-meal) err-invalid-data)
    
    ;; Add the meal
    (ok (map-set meals
      { plan-id: plan-id, day: day, meal-number: meal-number }
      {
        name: name,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        ingredients: ingredients,
        preparation-time: preparation-time,
        cooking-instructions: cooking-instructions
      }))))

;; Record food photo analysis
(define-public (record-food-analysis
                (photo-id (string-utf8 50))
                (food-name (string-utf8 50))
                (estimated-calories uint)
                (estimated-protein uint)
                (estimated-carbs uint)
                (estimated-fat uint)
                (confidence-score uint))
  (let ((user tx-sender))
    
    ;; Input validation
    (asserts! (<= confidence-score u100) err-invalid-data)
    
    (ok (map-set food-analysis
      { user: user, photo-id: photo-id }
      {
        food-name: food-name,
        estimated-calories: estimated-calories,
        estimated-protein: estimated-protein,
        estimated-carbs: estimated-carbs,
        estimated-fat: estimated-fat,
        confidence-score: confidence-score,
timestamp: u0
      }))))

;; Update shopping list items
(define-public (update-shopping-list
                (plan-id uint)
                (produce (list 50 (string-utf8 50)))
                (meat-seafood (list 30 (string-utf8 50)))
                (dairy (list 20 (string-utf8 50)))
                (bakery (list 20 (string-utf8 50)))
                (pantry (list 50 (string-utf8 50)))
                (frozen (list 20 (string-utf8 50)))
                (other (list 20 (string-utf8 50))))
  (let ((user tx-sender)
        (plan-exists (is-some (map-get? meal-plans { user: user, plan-id: plan-id }))))
    
    (asserts! plan-exists err-not-found)
    
    (ok (map-set shopping-lists
      { user: user, plan-id: plan-id }
      {
        produce: produce,
        meat-seafood: meat-seafood,
        dairy: dairy,
        bakery: bakery,
        pantry: pantry,
        frozen: frozen,
        other: other,
generated-at: u0
      }))))

;; Suggest ingredient substitution based on dietary restrictions
(define-public (suggest-ingredient-substitution 
                (ingredient (string-utf8 50)) 
                (restriction (string-utf8 30)))
  (ok (get-substitution ingredient restriction)))

;; Deactivate a meal plan
(define-public (deactivate-meal-plan (plan-id uint))
  (let ((user tx-sender)
        (plan-data (unwrap! (map-get? meal-plans { user: user, plan-id: plan-id }) err-not-found)))
    
    (ok (map-set meal-plans
      { user: user, plan-id: plan-id }
      (merge plan-data { is-active: false })))))

;; Read-only functions

;; Get user preferences
(define-read-only (get-user-preferences (user principal))
  (map-get? user-preferences { user: user }))

;; Get meal plan details
(define-read-only (get-meal-plan (user principal) (plan-id uint))
  (map-get? meal-plans { user: user, plan-id: plan-id }))

;; Get meal details
(define-read-only (get-meal (plan-id uint) (day uint) (meal-number uint))
  (map-get? meals { plan-id: plan-id, day: day, meal-number: meal-number }))

;; Get shopping list for a plan
(define-read-only (get-shopping-list (user principal) (plan-id uint))
  (map-get? shopping-lists { user: user, plan-id: plan-id }))

;; Get food analysis result
(define-read-only (get-food-analysis (user principal) (photo-id (string-utf8 50)))
  (map-get? food-analysis { user: user, photo-id: photo-id }))

;; Check if meal plan exists and is active
(define-read-only (is-plan-active (user principal) (plan-id uint))
  (match (map-get? meal-plans { user: user, plan-id: plan-id })
    plan-data (get is-active plan-data)
    false))

;; Get nutrition totals for a specific day in a plan
(define-read-only (get-daily-nutrition-totals (user principal) (plan-id uint) (day uint))
  (let ((plan-data (default-to { days: u0 } (map-get? meal-plans { user: user, plan-id: plan-id }))))
    (if (and (> day u0) (<= day (get days plan-data)))
        (some (calculate-daily-totals plan-id day))
        none)))

;; Private functions

;; Calculate daily nutrition totals
(define-private (calculate-daily-totals (plan-id uint) (day uint))
  {
    calories: (+ (meal-cal plan-id day u1) (meal-cal plan-id day u2) (meal-cal plan-id day u3)
                 (meal-cal plan-id day u4) (meal-cal plan-id day u5) (meal-cal plan-id day u6)
                 (meal-cal plan-id day u7)),
    protein: (+ (meal-pro plan-id day u1) (meal-pro plan-id day u2) (meal-pro plan-id day u3)
                (meal-pro plan-id day u4) (meal-pro plan-id day u5) (meal-pro plan-id day u6)
                (meal-pro plan-id day u7)),
    carbs: (+ (meal-carbs plan-id day u1) (meal-carbs plan-id day u2) (meal-carbs plan-id day u3)
              (meal-carbs plan-id day u4) (meal-carbs plan-id day u5) (meal-carbs plan-id day u6)
              (meal-carbs plan-id day u7)),
    fat: (+ (meal-fat plan-id day u1) (meal-fat plan-id day u2) (meal-fat plan-id day u3)
            (meal-fat plan-id day u4) (meal-fat plan-id day u5) (meal-fat plan-id day u6)
            (meal-fat plan-id day u7))
  })

;; Helpers to safely extract nutrient values from optional meals
(define-private (meal-cal (plan-id uint) (day uint) (meal-number uint))
  (match (map-get? meals { plan-id: plan-id, day: day, meal-number: meal-number })
    m (get calories m)
    u0))

(define-private (meal-pro (plan-id uint) (day uint) (meal-number uint))
  (match (map-get? meals { plan-id: plan-id, day: day, meal-number: meal-number })
    m (get protein m)
    u0))

(define-private (meal-carbs (plan-id uint) (day uint) (meal-number uint))
  (match (map-get? meals { plan-id: plan-id, day: day, meal-number: meal-number })
    m (get carbs m)
    u0))

(define-private (meal-fat (plan-id uint) (day uint) (meal-number uint))
  (match (map-get? meals { plan-id: plan-id, day: day, meal-number: meal-number })
    m (get fat m)
    u0))

;; Get ingredient substitution based on dietary restriction (simplified implementation)
(define-private (get-substitution (ingredient (string-utf8 50)) (restriction (string-utf8 30)))
  (if (is-eq restriction u"gluten-free") 
      (if (is-eq ingredient u"wheat flour") 
          u"almond flour"
          (if (is-eq ingredient u"bread crumbs") 
              u"gluten-free bread crumbs"
              (if (is-eq ingredient u"pasta")
                  u"gluten-free pasta"
                  ingredient)))
      (if (is-eq restriction u"dairy-free")
          (if (is-eq ingredient u"milk") 
              u"almond milk"
              (if (is-eq ingredient u"cheese") 
                  u"dairy-free cheese"
                  (if (is-eq ingredient u"butter")
                      u"coconut oil"
                      ingredient)))
          (if (is-eq restriction u"vegan")
              (if (is-eq ingredient u"beef") 
                  u"beyond meat"
                  (if (is-eq ingredient u"chicken") 
                      u"tofu"
                      (if (is-eq ingredient u"eggs")
                          u"flax egg"
                          (if (is-eq ingredient u"honey")
                              u"maple syrup"
                              ingredient))))
              ingredient))))
