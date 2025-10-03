;; Reviewo- Academic Document Management Smart Contract
;; Track research papers through their lifecycle with peer review and publication tracking

;; Define constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-stage (err u103))
(define-constant err-already-exists (err u104))

;; Define document stages
(define-constant stage-submitted u0)
(define-constant stage-under-review u1)
(define-constant stage-revision-requested u2)
(define-constant stage-accepted u3)
(define-constant stage-rejected u4)

;; Define data structures
(define-map documents
  { document-id: uint }
  {
    coordinator: principal,
    author: principal,
    current-institution: (string-ascii 100),
    journal-name: (string-ascii 100),
    stage: uint,
    submitted-at: uint,
    updated-at: uint,
    title: (string-ascii 200),
    citation-count: uint,
    impact-score: uint
  }
)

(define-map review-timeline
  { document-id: uint, milestone: uint }
  {
    event-type: (string-ascii 50),
    reviewer: principal,
    timestamp: uint,
    institution: (string-ascii 100),
    feedback: (string-ascii 200)
  }
)

(define-data-var next-document-id uint u1)
(define-data-var total-documents uint u0)

;; Read-only functions
(define-read-only (get-document (document-id uint))
  (map-get? documents { document-id: document-id })
)

(define-read-only (get-review-milestone (document-id uint) (milestone uint))
  (map-get? review-timeline { document-id: document-id, milestone: milestone })
)

(define-read-only (get-total-documents)
  (var-get total-documents)
)

(define-read-only (get-next-document-id)
  (var-get next-document-id)
)

(define-read-only (is-valid-stage (stage uint))
  (or
    (is-eq stage stage-submitted)
    (or
      (is-eq stage stage-under-review)
      (or
        (is-eq stage stage-revision-requested)
        (or
          (is-eq stage stage-accepted)
          (is-eq stage stage-rejected)
        )
      )
    )
  )
)

;; Public functions
(define-public (submit-document 
  (title (string-ascii 200))
  (journal-name (string-ascii 100))
  (current-institution (string-ascii 100))
  (citation-count uint)
  (impact-score uint))
  (let 
    (
      (document-id (var-get next-document-id))
      (current-time stacks-block-height)
    )
    (asserts! (> (len title) u0) err-not-found)
    (asserts! (> (len journal-name) u0) err-not-found)
    (asserts! (> citation-count u0) err-not-found)
    
    ;; Submit the document
    (map-set documents
      { document-id: document-id }
      {
        coordinator: tx-sender,
        author: tx-sender,
        current-institution: current-institution,
        journal-name: journal-name,
        stage: stage-submitted,
        submitted-at: current-time,
        updated-at: current-time,
        title: title,
        citation-count: citation-count,
        impact-score: impact-score
      }
    )
    
    ;; Add to review timeline
    (map-set review-timeline
      { document-id: document-id, milestone: u0 }
      {
        event-type: "SUBMITTED",
        reviewer: tx-sender,
        timestamp: current-time,
        institution: current-institution,
        feedback: "Document submitted"
      }
    )
    
    ;; Update counters
    (var-set next-document-id (+ document-id u1))
    (var-set total-documents (+ (var-get total-documents) u1))
    
    (ok document-id)
  )
)

(define-public (update-document-stage 
  (document-id uint)
  (new-stage uint)
  (new-institution (string-ascii 100))
  (feedback (string-ascii 200)))
  (let 
    (
      (document-data (unwrap! (map-get? documents { document-id: document-id }) err-not-found))
      (current-time stacks-block-height)
      (review-milestone (get-review-milestone-number document-id))
    )
    (asserts! (is-valid-stage new-stage) err-invalid-stage)
    (asserts! (is-eq (get coordinator document-data) tx-sender) err-unauthorized)
    
    ;; Update document
    (map-set documents
      { document-id: document-id }
      (merge document-data {
        stage: new-stage,
        current-institution: new-institution,
        updated-at: current-time
      })
    )
    
    ;; Add to review timeline
    (map-set review-timeline
      { document-id: document-id, milestone: review-milestone }
      {
        event-type: (stage-to-string new-stage),
        reviewer: tx-sender,
        timestamp: current-time,
        institution: new-institution,
        feedback: feedback
      }
    )
    
    (ok true)
  )
)

(define-public (reassign-document (document-id uint) (new-coordinator principal))
  (let 
    (
      (document-data (unwrap! (map-get? documents { document-id: document-id }) err-not-found))
      (current-time stacks-block-height)
      (review-milestone (get-review-milestone-number document-id))
    )
    (asserts! (is-eq (get coordinator document-data) tx-sender) err-unauthorized)
    
    ;; Reassign coordinator
    (map-set documents
      { document-id: document-id }
      (merge document-data {
        coordinator: new-coordinator,
        updated-at: current-time
      })
    )
    
    ;; Add to review timeline
    (map-set review-timeline
      { document-id: document-id, milestone: review-milestone }
      {
        event-type: "REASSIGNED",
        reviewer: tx-sender,
        timestamp: current-time,
        institution: (get current-institution document-data),
        feedback: "Coordinator reassigned"
      }
    )
    
    (ok true)
  )
)

(define-public (reject-document (document-id uint) (rejection-feedback (string-ascii 200)))
  (let 
    (
      (document-data (unwrap! (map-get? documents { document-id: document-id }) err-not-found))
      (current-time stacks-block-height)
      (review-milestone (get-review-milestone-number document-id))
    )
    (asserts! (is-eq (get coordinator document-data) tx-sender) err-unauthorized)
    
    ;; Mark as rejected
    (map-set documents
      { document-id: document-id }
      (merge document-data {
        stage: stage-rejected,
        updated-at: current-time
      })
    )
    
    ;; Add to review timeline
    (map-set review-timeline
      { document-id: document-id, milestone: review-milestone }
      {
        event-type: "REJECTED",
        reviewer: tx-sender,
        timestamp: current-time,
        institution: (get current-institution document-data),
        feedback: rejection-feedback
      }
    )
    
    (ok true)
  )
)

;; Private functions
(define-private (get-review-milestone-number (document-id uint))
  (let ((milestone u0))
    (+ milestone u1)
  )
)

(define-private (stage-to-string (stage uint))
  (if (is-eq stage stage-submitted)
    "SUBMITTED"
    (if (is-eq stage stage-under-review)
      "UNDER_REVIEW"
      (if (is-eq stage stage-revision-requested)
        "REVISION_REQUESTED"
        (if (is-eq stage stage-accepted)
          "ACCEPTED"
          "REJECTED"
        )
      )
    )
  )
)

;; Initialize contract
(begin
  (var-set next-document-id u1)
  (var-set total-documents u0)
)