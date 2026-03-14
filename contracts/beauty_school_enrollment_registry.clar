;; title: beauty_school_enrollment_registry
;; version: 1.0.0
;; summary: Smart contract for Beauty School Enrollment Registry

;; Error constants
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-ENROLLED u409)
(define-constant ERR-INVALID-INPUT u400)

;; Data structures
(define-map students
  { student-id: uint }
  {
    name: (string-ascii 100),
    email: (string-ascii 100),
    program: (string-ascii 50),
    enrolled-at: uint,
    status: (string-ascii 20),
    tuition-paid: uint
  }
)

(define-map enrollments
  { enrollment-id: uint }
  {
    student-id: uint,
    course-name: (string-ascii 100),
    start-date: uint,
    end-date: uint,
    instructor: principal,
    completed: bool
  }
)

(define-map instructors
  { instructor-principal: principal }
  {
    name: (string-ascii 100),
    specialty: (string-ascii 50),
    active: bool,
    joined-at: uint
  }
)

;; State variables
(define-data-var next-student-id uint u1)
(define-data-var next-enrollment-id uint u1)
(define-data-var school-owner principal tx-sender)

;; Enroll a new student in the beauty school
(define-public (enroll-student (name (string-ascii 100)) (email (string-ascii 100)) (program (string-ascii 50)))
  (let
    ((student-id (var-get next-student-id)))
    (map-set students
      { student-id: student-id }
      {
        name: name,
        email: email,
        program: program,
        enrolled-at: burn-block-height,
        status: "active",
        tuition-paid: u0
      }
    )
    (var-set next-student-id (+ student-id u1))
    (ok student-id)
  )
)

;; Add an instructor to the registry
(define-public (register-instructor (name (string-ascii 100)) (specialty (string-ascii 50)))
  (let ((caller tx-sender))
    (map-set instructors
      { instructor-principal: caller }
      {
        name: name,
        specialty: specialty,
        active: true,
        joined-at: burn-block-height
      }
    )
    (ok true)
  )
)

;; Create an enrollment linking student to course
(define-public (create-enrollment (student-id uint) (course-name (string-ascii 100)) (duration-blocks uint))
  (let
    ((enrollment-id (var-get next-enrollment-id))
     (end-block (+ burn-block-height duration-blocks)))
    (match (map-get? students { student-id: student-id })
      student-record
      (begin
        (map-set enrollments
          { enrollment-id: enrollment-id }
          {
            student-id: student-id,
            course-name: course-name,
            start-date: burn-block-height,
            end-date: end-block,
            instructor: tx-sender,
            completed: false
          }
        )
        (var-set next-enrollment-id (+ enrollment-id u1))
        (ok enrollment-id)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Mark enrollment as completed
(define-public (complete-enrollment (enrollment-id uint))
  (match (map-get? enrollments { enrollment-id: enrollment-id })
    enrollment-record
    (begin
      (map-set enrollments
        { enrollment-id: enrollment-id }
        (merge enrollment-record { completed: true })
      )
      (ok true)
    )
    (err ERR-NOT-FOUND)
  )
)

;; Update student tuition payment status
(define-public (record-tuition-payment (student-id uint) (amount uint))
  (match (map-get? students { student-id: student-id })
    student-record
    (begin
      (map-set students
        { student-id: student-id }
        (merge student-record { tuition-paid: (+ (get tuition-paid student-record) amount) })
      )
      (ok true)
    )
    (err ERR-NOT-FOUND)
  )
)

;; Read-only: Get student details
(define-read-only (get-student (student-id uint))
  (map-get? students { student-id: student-id })
)

;; Read-only: Get enrollment details
(define-read-only (get-enrollment (enrollment-id uint))
  (map-get? enrollments { enrollment-id: enrollment-id })
)

;; Read-only: Get instructor details
(define-read-only (get-instructor (instructor-principal principal))
  (map-get? instructors { instructor-principal: instructor-principal })
)
