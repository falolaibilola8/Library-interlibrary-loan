;; Interlibrary Loan Coordinator Smart Contract
;; Manages book sharing between libraries with request processing and shipping coordination

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-LIBRARY-NOT-FOUND (err u101))
(define-constant ERR-REQUEST-NOT-FOUND (err u102))
(define-constant ERR-MATERIAL-NOT-FOUND (err u103))
(define-constant ERR-SHIPMENT-NOT-FOUND (err u104))
(define-constant ERR-INVALID-STATUS (err u105))
(define-constant ERR-ALREADY-EXISTS (err u106))
(define-constant ERR-INVALID-PARAMETER (err u107))
(define-constant ERR-NOT-AVAILABLE (err u108))
(define-constant ERR-OVERDUE (err u109))

(define-constant DEFAULT-LOAN-PERIOD u2592000) ;; 30 days in seconds
(define-constant MAX-EXTENSION-DAYS u1296000) ;; 15 days in seconds

;; Data Variables
(define-data-var total-libraries uint u0)
(define-data-var total-requests uint u0)
(define-data-var total-materials uint u0)
(define-data-var total-shipments uint u0)
(define-data-var total-fulfilled uint u0)

;; Data Maps
(define-map libraries
    { library-id: uint }
    {
        library-address: principal,
        library-name: (string-ascii 100),
        institution-type: (string-ascii 50),
        location: (string-ascii 100),
        active: bool,
        total-loans: uint,
        total-borrows: uint,
        member-since: uint
    }
)

(define-map loan-requests
    { request-id: uint }
    {
        requesting-library-id: uint,
        patron-name: (string-ascii 100),
        material-title: (string-ascii 200),
        author: (string-ascii 100),
        isbn: (string-ascii 20),
        publication-year: (optional uint),
        material-type: (string-ascii 50),
        request-date: uint,
        priority-level: (string-ascii 20),
        status: (string-ascii 20),
        lending-library-id: (optional uint),
        notes: (optional (string-ascii 500))
    }
)

(define-map material-holdings
    { material-id: uint }
    {
        library-id: uint,
        title: (string-ascii 200),
        author: (string-ascii 100),
        isbn: (string-ascii 20),
        publication-year: uint,
        material-type: (string-ascii 50),
        collection-type: (string-ascii 50),
        available: bool,
        current-loan-id: (optional uint),
        total-loans: uint
    }
)

(define-map shipments
    { shipment-id: uint }
    {
        request-id: uint,
        from-library-id: uint,
        to-library-id: uint,
        material-id: uint,
        shipment-date: uint,
        carrier: (string-ascii 50),
        tracking-number: (string-ascii 100),
        estimated-delivery: uint,
        actual-delivery: (optional uint),
        condition-notes: (optional (string-ascii 500)),
        status: (string-ascii 20)
    }
)

(define-map due-dates
    { request-id: uint }
    {
        due-date: uint,
        loan-period: uint,
        extensions-granted: uint,
        is-overdue: bool,
        return-date: (optional uint)
    }
)

(define-map returns
    { request-id: uint }
    {
        return-shipment-id: uint,
        return-date: uint,
        condition-assessment: (string-ascii 500),
        damage-reported: bool,
        damage-description: (optional (string-ascii 500)),
        resolution-status: (string-ascii 20),
        completed: bool
    }
)

(define-map authorized-staff
    { user: principal }
    { library-id: uint, role: (string-ascii 50), authorized: bool }
)

;; Authorization Functions
(define-public (add-authorized-staff (user principal) (library-id uint) (role (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-staff { user: user } { library-id: library-id, role: role, authorized: true }))
    )
)

(define-read-only (is-authorized-for-library (user principal) (library-id uint))
    (match (map-get? authorized-staff { user: user })
        staff-info (and (get authorized staff-info) (is-eq (get library-id staff-info) library-id))
        false
    )
)

;; Library Management Functions
(define-public (register-library
    (library-address principal)
    (library-name (string-ascii 100))
    (institution-type (string-ascii 50))
    (location (string-ascii 100))
    (member-since uint))
    (let
        ((library-id (+ (var-get total-libraries) u1)))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> (len library-name) u0) ERR-INVALID-PARAMETER)
        (map-set libraries
            { library-id: library-id }
            {
                library-address: library-address,
                library-name: library-name,
                institution-type: institution-type,
                location: location,
                active: true,
                total-loans: u0,
                total-borrows: u0,
                member-since: member-since
            }
        )
        (var-set total-libraries library-id)
        (ok library-id)
    )
)

(define-read-only (get-library (library-id uint))
    (map-get? libraries { library-id: library-id })
)

;; Material Holdings Management
(define-public (add-material-holding
    (library-id uint)
    (title (string-ascii 200))
    (author (string-ascii 100))
    (isbn (string-ascii 20))
    (publication-year uint)
    (material-type (string-ascii 50))
    (collection-type (string-ascii 50)))
    (let
        ((material-id (+ (var-get total-materials) u1)))
        (asserts! (is-authorized-for-library tx-sender library-id) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (get-library library-id)) ERR-LIBRARY-NOT-FOUND)
        (map-set material-holdings
            { material-id: material-id }
            {
                library-id: library-id,
                title: title,
                author: author,
                isbn: isbn,
                publication-year: publication-year,
                material-type: material-type,
                collection-type: collection-type,
                available: true,
                current-loan-id: none,
                total-loans: u0
            }
        )
        (var-set total-materials material-id)
        (ok material-id)
    )
)

(define-read-only (get-material (material-id uint))
    (map-get? material-holdings { material-id: material-id })
)

(define-read-only (check-material-availability (material-id uint))
    (match (get-material material-id)
        material (ok (get available material))
        ERR-MATERIAL-NOT-FOUND
    )
)

;; Loan Request Processing
(define-public (submit-loan-request
    (requesting-library-id uint)
    (patron-name (string-ascii 100))
    (material-title (string-ascii 200))
    (author (string-ascii 100))
    (isbn (string-ascii 20))
    (publication-year (optional uint))
    (material-type (string-ascii 50))
    (request-date uint)
    (priority-level (string-ascii 20)))
    (let
        ((request-id (+ (var-get total-requests) u1)))
        (asserts! (is-authorized-for-library tx-sender requesting-library-id) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (get-library requesting-library-id)) ERR-LIBRARY-NOT-FOUND)
        (map-set loan-requests
            { request-id: request-id }
            {
                requesting-library-id: requesting-library-id,
                patron-name: patron-name,
                material-title: material-title,
                author: author,
                isbn: isbn,
                publication-year: publication-year,
                material-type: material-type,
                request-date: request-date,
                priority-level: priority-level,
                status: "pending",
                lending-library-id: none,
                notes: none
            }
        )
        (var-set total-requests request-id)
        (ok request-id)
    )
)

(define-public (approve-loan-request
    (request-id uint)
    (lending-library-id uint)
    (material-id uint))
    (let
        ((request (unwrap! (map-get? loan-requests { request-id: request-id }) ERR-REQUEST-NOT-FOUND))
         (material (unwrap! (get-material material-id) ERR-MATERIAL-NOT-FOUND))
         (lender (unwrap! (get-library lending-library-id) ERR-LIBRARY-NOT-FOUND))
         (borrower (unwrap! (get-library (get requesting-library-id request)) ERR-LIBRARY-NOT-FOUND)))
        (asserts! (is-authorized-for-library tx-sender lending-library-id) ERR-NOT-AUTHORIZED)
        (asserts! (get available material) ERR-NOT-AVAILABLE)
        (asserts! (is-eq (get status request) "pending") ERR-INVALID-STATUS)
        (map-set loan-requests
            { request-id: request-id }
            (merge request { status: "approved", lending-library-id: (some lending-library-id) })
        )
        (map-set material-holdings
            { material-id: material-id }
            (merge material { available: false, current-loan-id: (some request-id) })
        )
        (map-set libraries
            { library-id: lending-library-id }
            (merge lender { total-loans: (+ (get total-loans lender) u1) })
        )
        (map-set libraries
            { library-id: (get requesting-library-id request) }
            (merge borrower { total-borrows: (+ (get total-borrows borrower) u1) })
        )
        (ok true)
    )
)

(define-read-only (get-loan-request (request-id uint))
    (map-get? loan-requests { request-id: request-id })
)

;; Shipping Coordination
(define-public (schedule-shipment
    (request-id uint)
    (material-id uint)
    (shipment-date uint)
    (carrier (string-ascii 50))
    (tracking-number (string-ascii 100))
    (estimated-delivery uint))
    (let
        ((shipment-id (+ (var-get total-shipments) u1))
         (request (unwrap! (get-loan-request request-id) ERR-REQUEST-NOT-FOUND))
         (lending-library-id (unwrap! (get lending-library-id request) ERR-LIBRARY-NOT-FOUND)))
        (asserts! (is-authorized-for-library tx-sender lending-library-id) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status request) "approved") ERR-INVALID-STATUS)
        (map-set shipments
            { shipment-id: shipment-id }
            {
                request-id: request-id,
                from-library-id: lending-library-id,
                to-library-id: (get requesting-library-id request),
                material-id: material-id,
                shipment-date: shipment-date,
                carrier: carrier,
                tracking-number: tracking-number,
                estimated-delivery: estimated-delivery,
                actual-delivery: none,
                condition-notes: none,
                status: "in-transit"
            }
        )
        (map-set loan-requests
            { request-id: request-id }
            (merge request { status: "shipped" })
        )
        (var-set total-shipments shipment-id)
        (ok shipment-id)
    )
)

(define-public (confirm-shipment-receipt
    (shipment-id uint)
    (actual-delivery uint)
    (condition-notes (string-ascii 500)))
    (let
        ((shipment (unwrap! (map-get? shipments { shipment-id: shipment-id }) ERR-SHIPMENT-NOT-FOUND))
         (request (unwrap! (get-loan-request (get request-id shipment)) ERR-REQUEST-NOT-FOUND)))
        (asserts! (is-authorized-for-library tx-sender (get requesting-library-id request)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status shipment) "in-transit") ERR-INVALID-STATUS)
        (map-set shipments
            { shipment-id: shipment-id }
            (merge shipment {
                actual-delivery: (some actual-delivery),
                condition-notes: (some condition-notes),
                status: "delivered"
            })
        )
        (map-set loan-requests
            { request-id: (get request-id shipment) }
            (merge request { status: "fulfilled" })
        )
        (unwrap-panic (set-due-date (get request-id shipment) (+ actual-delivery DEFAULT-LOAN-PERIOD)))
        (var-set total-fulfilled (+ (var-get total-fulfilled) u1))
        (ok true)
    )
)

(define-read-only (get-shipment (shipment-id uint))
    (map-get? shipments { shipment-id: shipment-id })
)

;; Due Date Management
(define-private (set-due-date (request-id uint) (due-date uint))
    (ok (map-set due-dates
        { request-id: request-id }
        {
            due-date: due-date,
            loan-period: DEFAULT-LOAN-PERIOD,
            extensions-granted: u0,
            is-overdue: false,
            return-date: none
        }
    ))
)

(define-public (request-extension (request-id uint) (extension-days uint))
    (let
        ((due-info (unwrap! (map-get? due-dates { request-id: request-id }) ERR-REQUEST-NOT-FOUND))
         (request (unwrap! (get-loan-request request-id) ERR-REQUEST-NOT-FOUND)))
        (asserts! (is-authorized-for-library tx-sender (get requesting-library-id request)) ERR-NOT-AUTHORIZED)
        (asserts! (<= extension-days MAX-EXTENSION-DAYS) ERR-INVALID-PARAMETER)
        (asserts! (not (get is-overdue due-info)) ERR-OVERDUE)
        (map-set due-dates
            { request-id: request-id }
            (merge due-info {
                due-date: (+ (get due-date due-info) extension-days),
                extensions-granted: (+ (get extensions-granted due-info) u1)
            })
        )
        (ok true)
    )
)

(define-public (mark-overdue (request-id uint))
    (let
        ((due-info (unwrap! (map-get? due-dates { request-id: request-id }) ERR-REQUEST-NOT-FOUND)))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set due-dates
            { request-id: request-id }
            (merge due-info { is-overdue: true })
        )
        (ok true)
    )
)

(define-read-only (get-due-date (request-id uint))
    (map-get? due-dates { request-id: request-id })
)

;; Return Management
(define-public (process-return
    (request-id uint)
    (return-shipment-id uint)
    (return-date uint)
    (condition-assessment (string-ascii 500))
    (damage-reported bool)
    (damage-description (optional (string-ascii 500))))
    (let
        ((request (unwrap! (get-loan-request request-id) ERR-REQUEST-NOT-FOUND))
         (due-info (unwrap! (get-due-date request-id) ERR-REQUEST-NOT-FOUND)))
        (asserts! (is-authorized-for-library tx-sender (get requesting-library-id request)) ERR-NOT-AUTHORIZED)
        (map-set returns
            { request-id: request-id }
            {
                return-shipment-id: return-shipment-id,
                return-date: return-date,
                condition-assessment: condition-assessment,
                damage-reported: damage-reported,
                damage-description: damage-description,
                resolution-status: (if damage-reported "pending" "completed"),
                completed: (not damage-reported)
            }
        )
        (map-set due-dates
            { request-id: request-id }
            (merge due-info { return-date: (some return-date) })
        )
        (if (not damage-reported)
            (complete-loan request-id)
            (ok true)
        )
    )
)

(define-private (complete-loan (request-id uint))
    (let
        ((request (unwrap! (get-loan-request request-id) ERR-REQUEST-NOT-FOUND))
         (lending-library-id (unwrap! (get lending-library-id request) ERR-LIBRARY-NOT-FOUND)))
        (match (get current-loan-id (default-to
            { library-id: u0, title: "", author: "", isbn: "", publication-year: u0,
              material-type: "", collection-type: "", available: false, current-loan-id: none, total-loans: u0 }
            (get-material u1)))
            loan-id
            (if (is-eq loan-id request-id)
                (begin
                    (map-set material-holdings
                        { material-id: u1 }
                        (merge (unwrap-panic (get-material u1)) { available: true, current-loan-id: none })
                    )
                    (ok true)
                )
                (ok true)
            )
            (ok true)
        )
    )
)

(define-read-only (get-return (request-id uint))
    (map-get? returns { request-id: request-id })
)

;; Analytics Functions
(define-read-only (get-total-libraries)
    (ok (var-get total-libraries))
)

(define-read-only (get-total-requests)
    (ok (var-get total-requests))
)

(define-read-only (get-total-materials)
    (ok (var-get total-materials))
)

(define-read-only (get-total-shipments)
    (ok (var-get total-shipments))
)

(define-read-only (get-total-fulfilled)
    (ok (var-get total-fulfilled))
)

