# Reviewo - Academic Document Management Smart Contract

A blockchain-based solution for tracking research papers through their complete lifecycle, from submission to publication, with transparent peer review and institutional tracking.

## Overview

Reviewo is a smart contract built on the Stacks blockchain that provides an immutable, transparent system for managing academic documents through the publication process. It enables researchers, institutions, and journals to track document submissions, reviews, and status changes with complete auditability.

## Features

- **Document Submission**: Authors can submit research papers with metadata including title, journal, institution, and impact metrics
- **Stage Tracking**: Documents move through defined stages (Submitted → Under Review → Revision Requested → Accepted/Rejected)
- **Review Timeline**: Complete audit trail of all document events and status changes
- **Coordinator Management**: Assign and reassign document coordinators for review management
- **Institutional Tracking**: Track which institutions are involved at each stage
- **Impact Metrics**: Record citation counts and impact scores for research papers
- **Decentralized**: Leverages blockchain immutability for transparent academic record-keeping

## Document Lifecycle

Documents progress through the following stages:

1. **Submitted (0)**: Initial submission by author
2. **Under Review (1)**: Document is being reviewed by peers
3. **Revision Requested (2)**: Reviewers have requested changes
4. **Accepted (3)**: Document has been accepted for publication
5. **Rejected (4)**: Document has been rejected

## Contract Structure

### Data Structures

#### Documents Map
Stores core document information:
- `document-id`: Unique identifier
- `coordinator`: Principal managing the review process
- `author`: Original submitter
- `current-institution`: Current institution handling the document
- `journal-name`: Target journal for publication
- `stage`: Current stage in the review process
- `submitted-at`: Block height at submission
- `updated-at`: Block height of last update
- `title`: Document title (max 200 characters)
- `citation-count`: Number of citations
- `impact-score`: Calculated impact metric

#### Review Timeline Map
Tracks all events in a document's history:
- `document-id` + `milestone`: Composite key
- `event-type`: Type of event (SUBMITTED, UNDER_REVIEW, etc.)
- `reviewer`: Principal who performed the action
- `timestamp`: Block height when event occurred
- `institution`: Institution involved in the event
- `feedback`: Review comments or notes (max 200 characters)

## Functions

### Read-Only Functions

#### `get-document`
```clarity
(get-document (document-id uint))
```
Retrieves complete document information by ID.

**Returns**: Document data map or none

#### `get-review-milestone`
```clarity
(get-review-milestone (document-id uint) (milestone uint))
```
Retrieves a specific milestone event from the review timeline.

**Returns**: Milestone data map or none

#### `get-total-documents`
```clarity
(get-total-documents)
```
Returns the total number of documents submitted to the system.

**Returns**: uint

#### `get-next-document-id`
```clarity
(get-next-document-id)
```
Returns the ID that will be assigned to the next submitted document.

**Returns**: uint

#### `is-valid-stage`
```clarity
(is-valid-stage (stage uint))
```
Validates whether a given stage number is valid.

**Returns**: boolean

### Public Functions

#### `submit-document`
```clarity
(submit-document 
  (title (string-ascii 200))
  (journal-name (string-ascii 100))
  (current-institution (string-ascii 100))
  (citation-count uint)
  (impact-score uint))
```
Submits a new document to the system.

**Parameters**:
- `title`: Document title (required, non-empty)
- `journal-name`: Target journal (required, non-empty)
- `current-institution`: Submitting institution
- `citation-count`: Number of citations (must be > 0)
- `impact-score`: Impact metric score

**Returns**: `(ok document-id)` or error

**Errors**:
- `err-not-found (u101)`: Invalid parameters (empty title/journal or zero citations)

#### `update-document-stage`
```clarity
(update-document-stage 
  (document-id uint)
  (new-stage uint)
  (new-institution (string-ascii 100))
  (feedback (string-ascii 200)))
```
Updates a document's stage in the review process. Only callable by the document's coordinator.

**Parameters**:
- `document-id`: ID of document to update
- `new-stage`: New stage number (must be valid)
- `new-institution`: Institution handling this stage
- `feedback`: Review comments or notes

**Returns**: `(ok true)` or error

**Errors**:
- `err-not-found (u101)`: Document doesn't exist
- `err-invalid-stage (u103)`: Invalid stage number
- `err-unauthorized (u102)`: Caller is not the coordinator

#### `reassign-document`
```clarity
(reassign-document (document-id uint) (new-coordinator principal))
```
Reassigns document coordination to a different principal. Only callable by current coordinator.

**Parameters**:
- `document-id`: ID of document to reassign
- `new-coordinator`: Principal of new coordinator

**Returns**: `(ok true)` or error

**Errors**:
- `err-not-found (u101)`: Document doesn't exist
- `err-unauthorized (u102)`: Caller is not the coordinator

#### `reject-document`
```clarity
(reject-document (document-id uint) (rejection-feedback (string-ascii 200)))
```
Marks a document as rejected. Only callable by the document's coordinator.

**Parameters**:
- `document-id`: ID of document to reject
- `rejection-feedback`: Explanation for rejection

**Returns**: `(ok true)` or error

**Errors**:
- `err-not-found (u101)`: Document doesn't exist
- `err-unauthorized (u102)`: Caller is not the coordinator

## Error Codes

| Code | Name | Description |
|------|------|-------------|
| u100 | `err-owner-only` | Action restricted to contract owner |
| u101 | `err-not-found` | Document not found or invalid parameters |
| u102 | `err-unauthorized` | Caller not authorized for this action |
| u103 | `err-invalid-stage` | Invalid stage number provided |
| u104 | `err-already-exists` | Resource already exists |

## Usage Examples

### Submitting a Document

```clarity
(contract-call? .studysync submit-document
  "Blockchain Applications in Academic Publishing"
  "Journal of Distributed Systems"
  "University of Technology"
  u15  ;; citation count
  u85  ;; impact score
)
;; Returns: (ok u1)
```

### Updating Document Stage

```clarity
(contract-call? .studysync update-document-stage
  u1  ;; document-id
  u1  ;; stage-under-review
  "Peer Review Institute"
  "Document forwarded to reviewers"
)
;; Returns: (ok true)
```

### Checking Document Status

```clarity
(contract-call? .studysync get-document u1)
;; Returns: Document data including current stage and metadata
```

### Viewing Review Timeline

```clarity
(contract-call? .studysync get-review-milestone u1 u0)
;; Returns: Initial submission milestone data
```

## Security Considerations

1. **Authorization**: Only document coordinators can update stages, reassign, or reject documents
2. **Immutability**: All timeline events are permanently recorded on the blockchain
3. **Validation**: Input validation ensures data integrity (non-empty titles, valid stages)
4. **Transparency**: All actions are publicly auditable via the blockchain

## Limitations

1. **Citation Count Validation**: The contract requires citation-count > 0, which may not be appropriate for new submissions
2. **Milestone Tracking**: The `get-review-milestone-number` function currently returns a fixed increment and doesn't track actual milestone counts
3. **String Limits**: Title (200 chars), institution/journal names (100 chars), and feedback (200 chars) have fixed limits
4. **Stage Transitions**: The contract doesn't enforce valid stage transition rules (e.g., can't go from rejected to accepted)

## Future Enhancements

- Implement proper milestone counter tracking
- Add multi-reviewer support for collaborative review
- Include document hash storage for content verification
- Add access control for different user roles (author, reviewer, editor)
- Implement stage transition validation rules
- Support document versioning for revisions
- Add search and filtering capabilities
- Include reputation scoring for reviewers and institutions

## Development

### Prerequisites
- Clarity CLI
- Stacks blockchain node or testnet access

### Testing
Deploy to Stacks testnet and interact using the Stacks CLI or web wallet.

### Deployment
```bash
clarinet deploy --testnet