;; title: dermatology_clinic_patient_registry
;; version: 1.0.0
;; summary: Smart contract for Dermatology Clinic Patient Registry

(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-INPUT u400)

(define-data-var total-patients uint u0)
(define-data-var clinic-name (string-ascii 100) "Dermatology Clinic")

(define-map patients
  { patient-id: uint }
  {
    name: (string-ascii 100),
    email: (string-ascii 100),
    phone: (string-ascii 20),
    skin-type: (string-ascii 30),
    registered-at: uint,
    last-visit: uint,
    active: bool
  }
)

(define-map appointments
  { appointment-id: uint }
  {
    patient-id: uint,
    appointment-date: uint,
    condition: (string-ascii 100),
    notes: (optional (string-ascii 256)),
    completed: bool
  }
)

(define-map patient-count
  { address: principal }
  { count: uint }
)

(define-public (register-patient (name (string-ascii 100)) (email (string-ascii 100)) (phone (string-ascii 20)) (skin-type (string-ascii 30)))
  (let
    (
      (patient-id (+ (var-get total-patients) u1))
      (caller tx-sender)
    )
    (if (is-eq (len name) u0)
      (err ERR-INVALID-INPUT)
      (begin
        (map-set patients
          { patient-id: patient-id }
          {
            name: name,
            email: email,
            phone: phone,
            skin-type: skin-type,
            registered-at: burn-block-height,
            last-visit: u0,
            active: true
          }
        )
        (var-set total-patients patient-id)
        (ok patient-id)
      )
    )
  )
)

(define-public (schedule-appointment (patient-id uint) (appointment-date uint) (condition (string-ascii 100)))
  (let
    (
      (appointment-id (+ patient-id burn-block-height))
      (patient (map-get? patients { patient-id: patient-id }))
    )
    (if (is-none patient)
      (err ERR-NOT-FOUND)
      (begin
        (map-set appointments
          { appointment-id: appointment-id }
          {
            patient-id: patient-id,
            appointment-date: appointment-date,
            condition: condition,
            notes: none,
            completed: false
          }
        )
        (ok appointment-id)
      )
    )
  )
)

(define-public (complete-appointment (appointment-id uint) (notes (string-ascii 256)))
  (let
    (
      (appointment (map-get? appointments { appointment-id: appointment-id }))
    )
    (match appointment
      appointment-data
      (begin
        (map-set appointments
          { appointment-id: appointment-id }
          (merge appointment-data { completed: true, notes: (some notes) })
        )
        (map-set patients
          { patient-id: (get patient-id appointment-data) }
          (merge (unwrap-panic (map-get? patients { patient-id: (get patient-id appointment-data) })) { last-visit: burn-block-height })
        )
        (ok true)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (deactivate-patient (patient-id uint))
  (let
    (
      (patient (map-get? patients { patient-id: patient-id }))
    )
    (if (not (is-eq tx-sender CONTRACT-OWNER))
      (err ERR-UNAUTHORIZED)
      (match patient
        patient-data
        (begin
          (map-set patients
            { patient-id: patient-id }
            (merge patient-data { active: false })
          )
          (ok true)
        )
        (err ERR-NOT-FOUND)
      )
    )
  )
)

(define-read-only (get-patient (patient-id uint))
  (map-get? patients { patient-id: patient-id })
)

(define-read-only (get-appointment (appointment-id uint))
  (map-get? appointments { appointment-id: appointment-id })
)

(define-read-only (get-total-patients)
  (ok (var-get total-patients))
)

(define-read-only (is-patient-active (patient-id uint))
  (match (map-get? patients { patient-id: patient-id })
    patient-data
    (ok (get active patient-data))
    (err ERR-NOT-FOUND)
  )
)
