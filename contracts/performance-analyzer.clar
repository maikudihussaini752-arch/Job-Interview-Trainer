;; title: performance-analyzer
;; version: 1.0.0
;; summary: Analyze interview responses and provide improvement tips
;; description: A comprehensive performance analysis system that evaluates interview
;;              responses and provides actionable feedback for improvement

;; constants
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-INVALID-PARAMS (err u400))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INSUFFICIENT-DATA (err u422))
(define-constant MIN-SCORE u1)
(define-constant MAX-SCORE u100)
(define-constant MIN-RATING u1)
(define-constant MAX-RATING u5)
(define-constant PERFORMANCE-THRESHOLD u70)

;; data vars
(define-data-var next-analysis-id uint u1)
(define-data-var next-session-id uint u1)
(define-data-var total-analyses uint u0)
(define-data-var admin principal 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; data maps
(define-map interview-responses
  { response-id: uint }
  {
    user: principal,
    question-id: uint,
    response-text: (string-ascii 1000),
    response-duration: uint,
    confidence-level: uint,
    clarity-score: uint,
    relevance-score: uint,
    timestamp: uint,
    session-id: uint
  }
)

(define-map performance-analysis
  { analysis-id: uint }
  {
    user: principal,
    response-id: uint,
    overall-score: uint,
    communication-score: uint,
    technical-accuracy: uint,
    confidence-rating: uint,
    improvement-areas: (list 5 (string-ascii 50)),
    strengths: (list 5 (string-ascii 50)),
    feedback-summary: (string-ascii 500),
    analyzed-at: uint
  }
)

(define-map user-performance-history
  { user: principal }
  {
    total-sessions: uint,
    avg-overall-score: uint,
    avg-communication-score: uint,
    avg-confidence-rating: uint,
    improvement-trend: (string-ascii 20),
    last-session-date: uint,
    best-performance-score: uint,
    areas-to-focus: (list 5 (string-ascii 50))
  }
)

(define-map session-performance
  { user: principal, session-id: uint }
  {
    total-questions: uint,
    avg-response-time: uint,
    session-score: uint,
    questions-answered: (list 20 uint),
    session-date: uint,
    session-type: (string-ascii 30),
    completion-status: (string-ascii 20)
  }
)

(define-map improvement-recommendations
  { user: principal, recommendation-id: uint }
  {
    focus-area: (string-ascii 50),
    priority: uint,
    description: (string-ascii 300),
    suggested-actions: (list 3 (string-ascii 100)),
    estimated-improvement-time: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map skill-assessments
  { user: principal, skill: (string-ascii 50) }
  {
    current-level: uint,
    target-level: uint,
    assessment-history: (list 10 uint),
    last-assessed: uint,
    improvement-rate: uint,
    practice-sessions: uint
  }
)

;; private functions
(define-private (is-admin (user principal))
  (is-eq user (var-get admin))
)

(define-private (is-valid-score (score uint))
  (and (>= score MIN-SCORE) (<= score MAX-SCORE))
)

(define-private (is-valid-rating (rating uint))
  (and (>= rating MIN-RATING) (<= rating MAX-RATING))
)

(define-private (calculate-overall-score (communication uint) (technical uint) (confidence uint))
  (let (
    (weighted-comm (* communication u4))
    (weighted-tech (* technical u3))
    (weighted-conf (* confidence u3))
    (total-weight u10)
  )
    (/ (+ weighted-comm weighted-tech weighted-conf) total-weight)
  )
)

(define-private (determine-improvement-trend (current-score uint) (previous-score uint))
  (if (> current-score (+ previous-score u10))
    "improving"
    (if (< current-score (- previous-score u10))
      "declining"
      "stable"
    )
  )
)

(define-private (calculate-confidence-impact (response-duration uint) (avg-duration uint))
  (let (
    (duration-ratio (if (> avg-duration u0) (/ (* response-duration u100) avg-duration) u100))
  )
    (if (< duration-ratio u80)
      u5  ;; Quick response indicates confidence
      (if (> duration-ratio u150)
        u2  ;; Very slow response indicates low confidence
        u3  ;; Normal response time
      )
    )
  )
)

(define-private (generate-feedback-summary (comm-score uint) (tech-score uint) (conf-rating uint))
  (if (>= (calculate-overall-score comm-score tech-score conf-rating) PERFORMANCE-THRESHOLD)
    "Strong performance with clear communication and good technical understanding. Continue practicing to maintain consistency."
    "Good foundation with room for improvement. Focus on clarity and confidence in responses to enhance overall performance."
  )
)

(define-private (identify-improvement-areas (comm-score uint) (tech-score uint) (conf-rating uint))
  (let (
    (areas (list))
  )
    (if (< comm-score u70)
      (unwrap-panic (as-max-len? (append areas "communication") u5))
      (if (< tech-score u70)
        (unwrap-panic (as-max-len? (append areas "technical-knowledge") u5))
        (if (< conf-rating u3)
          (unwrap-panic (as-max-len? (append areas "confidence") u5))
          areas
        )
      )
    )
  )
)

(define-private (identify-strengths (comm-score uint) (tech-score uint) (conf-rating uint))
  (let (
    (strengths (list))
  )
    (if (>= comm-score u80)
      (unwrap-panic (as-max-len? (append strengths "clear-communication") u5))
      (if (>= tech-score u80)
        (unwrap-panic (as-max-len? (append strengths "technical-expertise") u5))
        (if (>= conf-rating u4)
          (unwrap-panic (as-max-len? (append strengths "confidence") u5))
          strengths
        )
      )
    )
  )
)

(define-private (update-user-performance-history (user principal) (new-score uint) (session-id uint))
  (let (
    (current-history (default-to
      {
        total-sessions: u0,
        avg-overall-score: u0,
        avg-communication-score: u0,
        avg-confidence-rating: u0,
        improvement-trend: "new",
        last-session-date: u0,
        best-performance-score: u0,
        areas-to-focus: (list)
      }
      (map-get? user-performance-history { user: user })
    ))
    (new-sessions (+ (get total-sessions current-history) u1))
    (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
  )
    (map-set user-performance-history { user: user }
      (merge current-history {
        total-sessions: new-sessions,
        avg-overall-score: (/ (+ (* (get avg-overall-score current-history) (get total-sessions current-history)) new-score) new-sessions),
        improvement-trend: (determine-improvement-trend new-score (get avg-overall-score current-history)),
        last-session-date: current-time,
        best-performance-score: (if (> new-score (get best-performance-score current-history)) new-score (get best-performance-score current-history))
      })
    )
  )
)

;; public functions
(define-public (submit-interview-response
    (question-id uint)
    (response-text (string-ascii 1000))
    (response-duration uint)
    (confidence-level uint)
    (session-id uint))
  (begin
    (asserts! (> (len response-text) u10) ERR-INVALID-PARAMS)
    (asserts! (is-valid-rating confidence-level) ERR-INVALID-PARAMS)
    (asserts! (> response-duration u0) ERR-INVALID-PARAMS)
    
    (let (
      (response-id (var-get next-analysis-id))
      (current-time (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
      ;; Store the response
      (map-set interview-responses
        { response-id: response-id }
        {
          user: tx-sender,
          question-id: question-id,
          response-text: response-text,
          response-duration: response-duration,
          confidence-level: confidence-level,
          clarity-score: u0,  ;; Will be calculated in analysis
          relevance-score: u0,  ;; Will be calculated in analysis
          timestamp: current-time,
          session-id: session-id
        }
      )
      
      (var-set next-analysis-id (+ response-id u1))
      (ok response-id)
    )
  )
)

(define-public (analyze-performance
    (response-id uint)
    (clarity-score uint)
    (relevance-score uint)
    (communication-score uint)
    (technical-accuracy uint))
  (begin
    (asserts! (is-some (map-get? interview-responses { response-id: response-id })) ERR-NOT-FOUND)
    (asserts! (is-valid-score clarity-score) ERR-INVALID-PARAMS)
    (asserts! (is-valid-score relevance-score) ERR-INVALID-PARAMS)
    (asserts! (is-valid-score communication-score) ERR-INVALID-PARAMS)
    (asserts! (is-valid-score technical-accuracy) ERR-INVALID-PARAMS)
    
    (let (
      (response-data (unwrap-panic (map-get? interview-responses { response-id: response-id })))
      (user (get user response-data))
      (confidence-rating (get confidence-level response-data))
      (analysis-id (var-get next-analysis-id))
      (overall-score (calculate-overall-score communication-score technical-accuracy confidence-rating))
      (improvement-areas (identify-improvement-areas communication-score technical-accuracy confidence-rating))
      (strengths (identify-strengths communication-score technical-accuracy confidence-rating))
      (feedback (generate-feedback-summary communication-score technical-accuracy confidence-rating))
    )
      ;; Update response with scores
      (map-set interview-responses { response-id: response-id }
        (merge response-data {
          clarity-score: clarity-score,
          relevance-score: relevance-score
        })
      )
      
      ;; Create performance analysis
      (map-set performance-analysis
        { analysis-id: analysis-id }
        {
          user: user,
          response-id: response-id,
          overall-score: overall-score,
          communication-score: communication-score,
          technical-accuracy: technical-accuracy,
          confidence-rating: confidence-rating,
          improvement-areas: improvement-areas,
          strengths: strengths,
          feedback-summary: feedback,
          analyzed-at: (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1)))
        }
      )
      
      ;; Update user performance history
      (update-user-performance-history user overall-score (get session-id response-data))
      
      (var-set next-analysis-id (+ analysis-id u1))
      (var-set total-analyses (+ (var-get total-analyses) u1))
      
      (ok analysis-id)
    )
  )
)

(define-public (create-improvement-recommendation
    (user principal)
    (focus-area (string-ascii 50))
    (priority uint)
    (description (string-ascii 300))
    (suggested-actions (list 3 (string-ascii 100)))
    (estimated-time uint))
  (begin
    (asserts! (> (len focus-area) u0) ERR-INVALID-PARAMS)
    (asserts! (and (>= priority u1) (<= priority u5)) ERR-INVALID-PARAMS)
    (asserts! (> estimated-time u0) ERR-INVALID-PARAMS)
    
    (let (
      (recommendation-id (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))))
    )
      (map-set improvement-recommendations
        { user: user, recommendation-id: recommendation-id }
        {
          focus-area: focus-area,
          priority: priority,
          description: description,
          suggested-actions: suggested-actions,
          estimated-improvement-time: estimated-time,
          created-at: (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))),
          is-active: true
        }
      )
      (ok recommendation-id)
    )
  )
)

(define-public (update-skill-assessment
    (skill (string-ascii 50))
    (current-level uint)
    (target-level uint))
  (begin
    (asserts! (> (len skill) u0) ERR-INVALID-PARAMS)
    (asserts! (and (>= current-level u1) (<= current-level u10)) ERR-INVALID-PARAMS)
    (asserts! (and (>= target-level current-level) (<= target-level u10)) ERR-INVALID-PARAMS)
    
    (let (
      (current-assessment (default-to
        {
          current-level: u1,
          target-level: u5,
          assessment-history: (list),
          last-assessed: u0,
          improvement-rate: u0,
          practice-sessions: u0
        }
        (map-get? skill-assessments { user: tx-sender, skill: skill })
      ))
      (history (get assessment-history current-assessment))
      (updated-history (unwrap-panic (as-max-len? (append history current-level) u10)))
    )
      (map-set skill-assessments { user: tx-sender, skill: skill }
        (merge current-assessment {
          current-level: current-level,
          target-level: target-level,
          assessment-history: updated-history,
          last-assessed: (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))),
          practice-sessions: (+ (get practice-sessions current-assessment) u1)
        })
      )
      (ok true)
    )
  )
)

(define-public (complete-session
    (session-id uint)
    (questions-answered (list 20 uint))
    (avg-response-time uint)
    (session-type (string-ascii 30)))
  (begin
    (asserts! (> (len questions-answered) u0) ERR-INVALID-PARAMS)
    (asserts! (> avg-response-time u0) ERR-INVALID-PARAMS)
    (asserts! (> (len session-type) u0) ERR-INVALID-PARAMS)
    
    ;; Calculate session score based on performance
    (let (
      (session-score u75)  ;; Simplified calculation
    )
      (map-set session-performance
        { user: tx-sender, session-id: session-id }
        {
          total-questions: (len questions-answered),
          avg-response-time: avg-response-time,
          session-score: session-score,
          questions-answered: questions-answered,
          session-date: (unwrap-panic (get-stacks-block-info? time (- stacks-block-height u1))),
          session-type: session-type,
          completion-status: "completed"
        }
      )
      (ok session-score)
    )
  )
)

;; read only functions
(define-read-only (get-interview-response (response-id uint))
  (map-get? interview-responses { response-id: response-id })
)

(define-read-only (get-performance-analysis (analysis-id uint))
  (map-get? performance-analysis { analysis-id: analysis-id })
)

(define-read-only (get-user-performance-history (user principal))
  (map-get? user-performance-history { user: user })
)

(define-read-only (get-session-performance (user principal) (session-id uint))
  (map-get? session-performance { user: user, session-id: session-id })
)

(define-read-only (get-improvement-recommendations (user principal) (recommendation-id uint))
  (map-get? improvement-recommendations { user: user, recommendation-id: recommendation-id })
)

(define-read-only (get-skill-assessment (user principal) (skill (string-ascii 50)))
  (map-get? skill-assessments { user: user, skill: skill })
)

(define-read-only (get-performance-insights (user principal))
  (match (map-get? user-performance-history { user: user })
    history
    (let (
      (avg-score (get avg-overall-score history))
      (sessions (get total-sessions history))
      (trend (get improvement-trend history))
      (best-score (get best-performance-score history))
    )
      (some {
        performance-level: (if (>= avg-score u80) "excellent"
                             (if (>= avg-score u70) "good"
                               (if (>= avg-score u60) "average" "needs-improvement"))),
        total-sessions: sessions,
        average-score: avg-score,
        best-performance: best-score,
        improvement-trend: trend,
        experience-level: (if (> sessions u20) "experienced"
                            (if (> sessions u10) "intermediate" "beginner")),
        next-focus: (if (< avg-score u70) "fundamental-skills" "advanced-techniques")
      })
    )
    none
  )
)

(define-read-only (calculate-readiness-score (user principal))
  (match (map-get? user-performance-history { user: user })
    history
    (let (
      (avg-score (get avg-overall-score history))
      (sessions (get total-sessions history))
      (trend (get improvement-trend history))
      (confidence-multiplier (if (is-eq trend "improving") u110 u100))
      (experience-bonus (if (> sessions u15) u5 u0))
    )
      (some {
        readiness-percentage: (/ (* avg-score confidence-multiplier) u100),
        confidence-level: (if (> avg-score u80) "high"
                           (if (> avg-score u65) "medium" "low")),
        recommended-action: (if (> avg-score u75)
                              "Ready for real interviews"
                              "Continue practicing to build confidence"),
        areas-to-improve: (get areas-to-focus history),
        estimated-prep-time: (if (> avg-score u70) u2 u4)
      })
    )
    none
  )
)

(define-read-only (get-total-analyses)
  (var-get total-analyses)
)

(define-read-only (generate-practice-plan (user principal))
  (match (map-get? user-performance-history { user: user })
    history
    (let (
      (avg-score (get avg-overall-score history))
      (focus-areas (get areas-to-focus history))
      (sessions (get total-sessions history))
    )
      (some {
        weekly-sessions: (if (< avg-score u60) u5 u3),
        session-duration: (if (> sessions u10) u45 u30),
        focus-areas: focus-areas,
        difficulty-level: (if (> avg-score u75) "advanced"
                           (if (> avg-score u60) "intermediate" "beginner")),
        practice-types: (list "technical-questions" "behavioral-scenarios" "mock-interviews"),
        milestone-targets: (list u70 u80 u90),
        estimated-timeline: (if (< avg-score u50) u8 u4)
      })
    )
    none
  )
)
