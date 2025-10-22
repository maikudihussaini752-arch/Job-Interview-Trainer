;; title: question-generator
;; version: 1.0.0
;; summary: Generate relevant interview questions based on job type
;; description: A comprehensive question generation system that creates personalized
;;              interview questions based on industry, role, and experience level

;; constants
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-PARAMS (err u400))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INSUFFICIENT-DATA (err u422))
(define-constant MAX-QUESTIONS-PER-CATEGORY u100)
(define-constant MAX-CATEGORIES u50)
(define-constant MIN-DIFFICULTY u1)
(define-constant MAX-DIFFICULTY u5)

;; data vars
(define-data-var next-question-id uint u1)
(define-data-var next-category-id uint u1)
(define-data-var total-questions uint u0)
(define-data-var admin principal 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; data maps
(define-map interview-questions
  { question-id: uint }
  {
    text: (string-ascii 500),
    category: (string-ascii 50),
    industry: (string-ascii 50),
    difficulty: uint,
    question-type: (string-ascii 30),
    created-by: principal,
    usage-count: uint,
    effectiveness-score: uint
  }
)

(define-map question-categories
  { category: (string-ascii 50) }
  {
    description: (string-ascii 200),
    total-questions: uint,
    avg-difficulty: uint,
    created-by: principal,
    is-active: bool
  }
)

(define-map user-question-history
  { user: principal, session-id: uint }
  {
    questions-asked: (list 20 uint),
    timestamp: uint,
    industry-focus: (string-ascii 50),
    difficulty-level: uint,
    session-type: (string-ascii 30)
  }
)

(define-map industry-templates
  { industry: (string-ascii 50) }
  {
    common-categories: (list 10 (string-ascii 50)),
    typical-difficulty: uint,
    question-count: uint,
    focus-areas: (string-ascii 200)
  }
)

(define-map user-preferences
  { user: principal }
  {
    preferred-industries: (list 5 (string-ascii 50)),
    experience-level: uint,
    question-types: (list 5 (string-ascii 30)),
    difficulty-preference: uint,
    last-updated: uint
  }
)

(define-map question-feedback
  { question-id: uint, user: principal }
  {
    rating: uint,
    difficulty-rating: uint,
    relevance-score: uint,
    feedback-text: (optional (string-ascii 300)),
    timestamp: uint
  }
)

;; private functions
(define-private (is-admin (user principal))
  (is-eq user (var-get admin))
)

(define-private (is-valid-difficulty (difficulty uint))
  (and (>= difficulty MIN-DIFFICULTY) (<= difficulty MAX-DIFFICULTY))
)

(define-private (is-valid-category (category (string-ascii 50)))
  (and
    (> (len category) u0)
    (<= (len category) u50)
  )
)

(define-private (calculate-weighted-difficulty (base-difficulty uint) (user-level uint))
  (let (
    (adjustment (if (> user-level u3) u1 u0))
    (adjusted-difficulty (+ base-difficulty adjustment))
  )
    (if (> adjusted-difficulty MAX-DIFFICULTY) MAX-DIFFICULTY adjusted-difficulty)
  )
)

(define-private (update-question-usage (question-id uint))
  (match (map-get? interview-questions { question-id: question-id })
    question-data
    (map-set interview-questions
      { question-id: question-id }
      (merge question-data {
        usage-count: (+ (get usage-count question-data) u1)
      })
    )
    false
  )
)

(define-private (filter-questions-by-criteria (industry (string-ascii 50)) (difficulty uint) (category (optional (string-ascii 50))))
  ;; This would typically return filtered question IDs
  ;; For simplicity, we'll return a sample list
  (list u1 u2 u3 u4 u5)
)

(define-private (generate-session-id)
  (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))
)

(define-private (is-question-suitable (question-id uint) (user-level uint) (industry (string-ascii 50)))
  (match (map-get? interview-questions { question-id: question-id })
    question-data
    (and
      (is-eq (get industry question-data) industry)
      (<= (get difficulty question-data) (+ user-level u1))
      (>= (get difficulty question-data) (if (> user-level u1) (- user-level u1) u1))
    )
    false
  )
)

;; public functions
(define-public (add-question 
    (text (string-ascii 500))
    (category (string-ascii 50))
    (industry (string-ascii 50))
    (difficulty uint)
    (question-type (string-ascii 30)))
  (begin
    (asserts! (> (len text) u10) ERR-INVALID-PARAMS)
    (asserts! (is-valid-category category) ERR-INVALID-PARAMS)
    (asserts! (is-valid-difficulty difficulty) ERR-INVALID-PARAMS)
    (asserts! (> (len industry) u0) ERR-INVALID-PARAMS)
    (asserts! (> (len question-type) u0) ERR-INVALID-PARAMS)
    
    (let (
      (question-id (var-get next-question-id))
    )
      ;; Add the question
      (map-set interview-questions
        { question-id: question-id }
        {
          text: text,
          category: category,
          industry: industry,
          difficulty: difficulty,
          question-type: question-type,
          created-by: tx-sender,
          usage-count: u0,
          effectiveness-score: u0
        }
      )
      
      ;; Update category stats
      (let (
        (current-category (default-to
          { description: "", total-questions: u0, avg-difficulty: u0, created-by: tx-sender, is-active: true }
          (map-get? question-categories { category: category })
        ))
      )
        (map-set question-categories { category: category }
          (merge current-category {
            total-questions: (+ (get total-questions current-category) u1)
          })
        )
      )
      
      ;; Update counters
      (var-set next-question-id (+ question-id u1))
      (var-set total-questions (+ (var-get total-questions) u1))
      
      (ok question-id)
    )
  )
)

(define-public (create-question-category (category (string-ascii 50)) (description (string-ascii 200)))
  (begin
    (asserts! (is-valid-category category) ERR-INVALID-PARAMS)
    (asserts! (is-none (map-get? question-categories { category: category })) ERR-ALREADY-EXISTS)
    
    (map-set question-categories
      { category: category }
      {
        description: description,
        total-questions: u0,
        avg-difficulty: u0,
        created-by: tx-sender,
        is-active: true
      }
    )
    
    (var-set next-category-id (+ (var-get next-category-id) u1))
    (ok true)
  )
)

(define-public (generate-question-set 
    (industry (string-ascii 50))
    (difficulty uint)
    (question-count uint)
    (category (optional (string-ascii 50))))
  (begin
    (asserts! (> (len industry) u0) ERR-INVALID-PARAMS)
    (asserts! (is-valid-difficulty difficulty) ERR-INVALID-PARAMS)
    (asserts! (and (> question-count u0) (<= question-count u20)) ERR-INVALID-PARAMS)
    
    (let (
      (session-id (generate-session-id))
      (user tx-sender)
      (question-ids (filter-questions-by-criteria industry difficulty category))
    )
      ;; Record the session
      (map-set user-question-history
        { user: user, session-id: session-id }
        {
          questions-asked: question-ids,
          timestamp: session-id,
          industry-focus: industry,
          difficulty-level: difficulty,
          session-type: "practice"
        }
      )
      
      ;; Update usage count for each question
      (map update-question-usage question-ids)
      
      (ok {
        session-id: session-id,
        question-ids: question-ids,
        industry: industry,
        difficulty: difficulty,
        total-questions: (len question-ids)
      })
    )
  )
)

(define-public (set-user-preferences
    (preferred-industries (list 5 (string-ascii 50)))
    (experience-level uint)
    (question-types (list 5 (string-ascii 30)))
    (difficulty-preference uint))
  (begin
    (asserts! (and (>= experience-level u1) (<= experience-level u5)) ERR-INVALID-PARAMS)
    (asserts! (is-valid-difficulty difficulty-preference) ERR-INVALID-PARAMS)
    
    (map-set user-preferences
      { user: tx-sender }
      {
        preferred-industries: preferred-industries,
        experience-level: experience-level,
        question-types: question-types,
        difficulty-preference: difficulty-preference,
        last-updated: (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))
      }
    )
    (ok true)
  )
)

(define-public (submit-question-feedback
    (question-id uint)
    (rating uint)
    (difficulty-rating uint)
    (relevance-score uint)
    (feedback-text (optional (string-ascii 300))))
  (begin
    (asserts! (is-some (map-get? interview-questions { question-id: question-id })) ERR-NOT-FOUND)
    (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-PARAMS)
    (asserts! (and (>= difficulty-rating u1) (<= difficulty-rating u5)) ERR-INVALID-PARAMS)
    (asserts! (and (>= relevance-score u1) (<= relevance-score u5)) ERR-INVALID-PARAMS)
    
    (map-set question-feedback
      { question-id: question-id, user: tx-sender }
      {
        rating: rating,
        difficulty-rating: difficulty-rating,
        relevance-score: relevance-score,
        feedback-text: feedback-text,
        timestamp: (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))
      }
    )
    (ok true)
  )
)

(define-public (update-industry-template
    (industry (string-ascii 50))
    (common-categories (list 10 (string-ascii 50)))
    (typical-difficulty uint)
    (focus-areas (string-ascii 200)))
  (begin
    (asserts! (> (len industry) u0) ERR-INVALID-PARAMS)
    (asserts! (is-valid-difficulty typical-difficulty) ERR-INVALID-PARAMS)
    
    (let (
      (current-template (default-to
        { common-categories: (list), typical-difficulty: u3, question-count: u0, focus-areas: "" }
        (map-get? industry-templates { industry: industry })
      ))
    )
      (map-set industry-templates { industry: industry }
        (merge current-template {
          common-categories: common-categories,
          typical-difficulty: typical-difficulty,
          focus-areas: focus-areas
        })
      )
      (ok true)
    )
  )
)

;; read only functions
(define-read-only (get-question (question-id uint))
  (map-get? interview-questions { question-id: question-id })
)

(define-read-only (get-question-category (category (string-ascii 50)))
  (map-get? question-categories { category: category })
)

(define-read-only (get-user-preferences (user principal))
  (map-get? user-preferences { user: user })
)

(define-read-only (get-user-session (user principal) (session-id uint))
  (map-get? user-question-history { user: user, session-id: session-id })
)

(define-read-only (get-industry-template (industry (string-ascii 50)))
  (map-get? industry-templates { industry: industry })
)

(define-read-only (get-question-feedback (question-id uint) (user principal))
  (map-get? question-feedback { question-id: question-id, user: user })
)

(define-read-only (get-personalized-recommendations (user principal))
  (match (map-get? user-preferences { user: user })
    user-prefs
    (let (
      (experience-level (get experience-level user-prefs))
      (preferred-industries (get preferred-industries user-prefs))
      (difficulty-pref (get difficulty-preference user-prefs))
    )
      (some {
        recommended-difficulty: (calculate-weighted-difficulty difficulty-pref experience-level),
        focus-industries: preferred-industries,
        suggested-categories: (list "technical" "behavioral" "situational"),
        experience-level: experience-level,
        next-session-type: (if (> experience-level u3) "advanced" "standard")
      })
    )
    none
  )
)

(define-read-only (get-question-analytics (question-id uint))
  (match (map-get? interview-questions { question-id: question-id })
    question-data
    (some {
      question-id: question-id,
      usage-count: (get usage-count question-data),
      effectiveness-score: (get effectiveness-score question-data),
      difficulty: (get difficulty question-data),
      category: (get category question-data),
      industry: (get industry question-data),
      type: (get question-type question-data)
    })
    none
  )
)

(define-read-only (get-category-statistics (category (string-ascii 50)))
  (match (map-get? question-categories { category: category })
    category-data
    (some {
      total-questions: (get total-questions category-data),
      avg-difficulty: (get avg-difficulty category-data),
      is-active: (get is-active category-data),
      description: (get description category-data)
    })
    none
  )
)

(define-read-only (get-total-questions)
  (var-get total-questions)
)

(define-read-only (suggest-next-questions (user principal) (industry (string-ascii 50)))
  (match (map-get? user-preferences { user: user })
    user-prefs
    (let (
      (experience-level (get experience-level user-prefs))
      (suitable-difficulty (calculate-weighted-difficulty (get difficulty-preference user-prefs) experience-level))
    )
      (some {
        suggested-difficulty: suitable-difficulty,
        recommended-count: (if (> experience-level u3) u8 u5),
        focus-areas: (if (is-eq industry "technology") "algorithms and system design" "industry-specific skills"),
        session-duration: (if (> experience-level u3) u45 u30),
        preparation-tips: "Review common patterns and practice articulating your thoughts clearly"
      })
    )
    none
  )
)
