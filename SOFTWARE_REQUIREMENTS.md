# MediChain HMS - Software Requirements Specification (SRS)

Date: 2026-05-19
Version: 1.0

## 1) Overview

MediChain HMS is a Flutter-based hospital management system with a Node.js + Express backend and MongoDB. The system supports role-based access for admin, staff, doctor, and patient users. The frontend communicates with the backend through REST APIs secured with JWT.

### 1.1 Goals
- Centralize hospital operations (appointments, visits, medical records, prescriptions).
- Provide role-specific dashboards and workflows.
- Maintain data integrity and clear audit-friendly workflows.
- Enable near real-time data visibility through periodic refresh.

### 1.2 Scope
In scope:
- Authentication, role-based routing, and profile setup.
- Core modules: hospitals, doctors, patients, staff, appointments, health records, medical records, prescriptions, visits.
- AI-assisted symptom classification and doctor discovery.
- Live queue metrics for doctor wait times.

Out of scope (current codebase):
- Billing, invoices, or payment gateway integration.
- Multi-tenant hospital chains with separate database isolation.
- Offline-first synchronization.

## 2) System Architecture

### 2.1 Frontend
- Flutter (Material 3)
- REST API client in [lib/Service/ApiService.dart](lib/Service/ApiService.dart)
- JWT stored in SharedPreferences
- Role-based routing in [lib/main.dart](lib/main.dart)

### 2.2 Backend
- Node.js + Express REST API
- MongoDB with Mongoose models
- JWT authentication and role checks
- Routes mounted in [backend/server.js](backend/server.js)

### 2.3 Data Flow (High Level)
1. User logs in or registers via `/api/auth`.
2. JWT is stored client-side and attached to all requests.
3. Frontend fetches data per role and renders dashboards and lists.
4. Periodic polling refreshes dashboards and key list screens.

## 3) User Roles and Access

### 3.1 Roles
- Admin: manages hospitals and system-wide data.
- Staff: handles patient intake, appointment approvals, and visits.
- Doctor: manages appointments, visits, medical records, and prescriptions.
- Patient: books appointments and views personal records.

### 3.2 Access Control
- JWT required for all API routes.
- Middleware `auth` verifies tokens.
- Middleware `roleCheck` enforces role-based restrictions for admin-only actions.

## 4) Functional Requirements by Module

### 4.1 Authentication and Profile Setup
- Register with role: patient, doctor, or staff.
- Login verifies password and role.
- Admin setup available only once (first user).
- Profile completion check determines dashboard or setup flow.

Key APIs:
- POST `/api/auth/register`
- POST `/api/auth/login`
- POST `/api/auth/setup-admin`
- GET `/api/auth/me`
- GET `/api/auth/profile-complete`

### 4.2 Admin Module
- Dashboard shows global counts and trends.
- Manage hospitals (create, update, delete).
- View system-wide doctors, patients, appointments, records, prescriptions, and visits.

Key screens:
- Admin Dashboard
- Add Hospital
- Hospitals List and Details

Key APIs:
- GET/POST/PUT/DELETE `/api/hospitals`
- GET `/api/doctors`, `/api/patients`, `/api/appointments`, `/api/health-records`

### 4.3 Staff Module
- Dashboard shows today stats and pending appointment approvals.
- Approve or reject requested appointments.
- Create and finalize visits.
- View staff profile.

Key screens:
- Staff Dashboard
- Appointments List
- Create Visit
- Staff Profile

Key APIs:
- GET `/api/appointments`
- PUT `/api/appointments/:id/status`
- GET/POST `/api/health-records`

### 4.4 Doctor Module
- Dashboard shows personal workload and trends.
- View appointments and update status (scheduled, completed, etc.).
- Create medical records (lab tests).
- Create prescriptions (medicines) using health records.
- Update doctor profile and availability.

Key screens:
- Doctor Dashboard
- Appointments List
- Create Medical Record
- Create Prescription
- Doctor Profile

Key APIs:
- GET `/api/appointments`
- PUT `/api/appointments/:id/status`
- POST `/api/health-records`
- GET `/api/medical-records`
- GET `/api/prescriptions`
- GET/PUT `/api/doctors/:id`

### 4.5 Patient Module
- Book appointments with doctor and time slot.
- View appointment status and history.
- View prescriptions and medical records.
- View visits and clinical summaries.
- Update patient profile.

Key screens:
- Patient Dashboard
- Appointment Booking
- Appointments List
- Prescriptions
- Medical Records
- Visits
- Patient Profile

Key APIs:
- POST `/api/appointments`
- GET `/api/appointments`
- GET `/api/prescriptions`
- GET `/api/medical-records`
- GET `/api/health-records`

### 4.6 Appointments Module
- Create appointment with conflict checks on doctor + date + time slot.
- Prevent duplicate bookings by the same patient for the same slot.
- Update status: requested, scheduled, completed, cancelled, noShow.
- Auto-assign doctor to patient on scheduled status.

Key APIs:
- GET `/api/appointments`
- POST `/api/appointments`
- PUT `/api/appointments/:id/status`

### 4.7 Health Records and Visits Module
- Unified collection for visits, lab tests, and prescriptions.
- Visit data stored as a health record with visit_date and financials.
- Lab tests stored as `lab_tests` inside health record.
- Prescriptions stored as `medicines` inside health record.

Key APIs:
- GET `/api/health-records`
- POST `/api/health-records`
- PUT `/api/health-records/:id`

### 4.8 Medical Records Module
- Medical records are lab tests extracted from health records.
- Endpoint flattens lab tests into a list for UI.

Key APIs:
- GET `/api/medical-records`

### 4.9 Prescriptions Module
- Prescriptions are extracted from health records with medicines.
- Endpoint returns derived prescription fields for UI.

Key APIs:
- GET `/api/prescriptions`

### 4.10 Doctors and Patients Directory
- Doctors list supports search and paging.
- Patients list supports role-based filtering.
- Staff directory lists staff with hospital and role.

Key APIs:
- GET `/api/doctors`
- GET `/api/patients`
- GET `/api/staff`

### 4.11 AI Symptom Classification
- Classify symptoms using Gemini.
- Suggest doctors based on specialty and availability.
- Support AI-assisted booking which creates an appointment.

Key APIs:
- POST `/api/ai/classify-symptoms`
- GET `/api/ai/find-doctors`
- POST `/api/ai/book`

### 4.12 Live Queue Metrics
- Tracks per-doctor queue and wait time metrics.
- Used for real-time queue insights.

Key APIs:
- GET `/api/live-queue`
- POST `/api/live-queue`

## 5) Data Model and Collections

All collections are stored in MongoDB and defined via Mongoose in [backend/models](backend/models).

### 5.1 users
Fields:
- email (unique)
- password_hash
- full_name
- phone_number
- role (admin, staff, doctor, patient)
- is_active
- created_at

Purpose:
- Primary authentication and role reference for all profiles.

### 5.2 hospitals
Fields:
- hospital_name
- address
- city
- phone_number
- email
- license_number

Purpose:
- Organization entity for doctors, staff, and patient assignment.

### 5.3 doctors
Fields:
- user_id (unique)
- hospital_id
- specialization
- qualification
- experience_years
- license_number
- consultation_fee
- available_days
- is_profile_complete

Purpose:
- Doctor profile and scheduling information.

### 5.4 patients
Fields:
- user_id (unique)
- hospital_id
- date_of_birth
- gender
- blood_group
- address
- emergency_contact { name, phone }
- assigned_doctor_id
- registration_date
- insurance_number
- allergies []
- chronic_diseases []
- is_profile_complete

Purpose:
- Patient profile and clinical metadata.

### 5.5 staffs
Fields:
- user_id (unique)
- hospital_id
- staff_type
- department
- shift
- joining_date
- is_profile_complete

Purpose:
- Staff profile and hospital assignment.

### 5.6 appointments
Fields:
- patient_id
- doctor_id
- hospital_id
- appointment_date
- time_slot
- raw_symptoms
- ai_classified_specialty
- ai_urgency_level (Low, Medium, High)
- is_critical
- predicted_wait_time_mins
- status (requested, scheduled, completed, cancelled, noShow)
- reason
- notes
- created_at

Purpose:
- Scheduling and queue management.

### 5.7 health_records
Fields:
- patient_id
- doctor_id
- visit_date
- appointment_id
- clinical_summary { diagnosis, notes }
- medicines []
- lab_tests []
- financials { consultation_fee, is_paid }
- created_at

Purpose:
- Unified record storage for visits, prescriptions, and lab tests.

### 5.8 live_queue_metrics
Fields:
- doctor_id
- current_patient_id
- total_waiting_count
- average_delay_duration_mins
- last_updated

Purpose:
- Real-time queue statistics per doctor.

## 6) Indexes and Rationale

Indexes are defined in Mongoose schemas and serve performance and integrity.

### 6.1 appointments
Indexes:
- `{ doctor_id: 1, appointment_date: 1, ai_urgency_level: -1 }`
  - Fast doctor schedule queries and urgency sorting.
- `{ patient_id: 1, appointment_date: -1 }`
  - Patient history and recent list views.
- `{ status: 1 }`
  - Filtering by requested/scheduled/completed.
- `{ is_critical: 1 }` (sparse)
  - Quick access to critical appointments without bloating index.

### 6.2 doctors
Indexes:
- `{ specialization: 1, available_days: 1 }`
  - Specialty search with availability filter.
- `{ hospital_id: 1 }`
  - Hospital scoped doctor lists.

### 6.3 patients
Indexes:
- `{ allergies: 1 }`
  - Future filtering by allergies.
- `{ hospital_id: 1 }`
  - Hospital scoped patient lists.

### 6.4 staff
Indexes:
- `{ hospital_id: 1 }`
  - Hospital scoped staff lists.

### 6.5 health_records
Indexes:
- `{ patient_id: 1, visit_date: -1 }`
  - Patient record timeline queries.
- `{ doctor_id: 1, visit_date: -1 }`
  - Doctor record review and visits.

### 6.6 live_queue_metrics
Indexes:
- `{ last_updated: 1 }` with TTL 86400 seconds
  - Automatically expires queue metrics older than 24 hours.

### 6.7 unique constraints
- `users.email` unique
- `doctors.user_id`, `patients.user_id`, `staff.user_id` unique

These enforce one profile per user and prevent duplicates.

## 7) Non-Functional Requirements

### 7.1 Security
- JWT authentication for all API routes.
- Passwords stored as bcrypt hashes.
- Role-based access checks on restricted routes.

### 7.2 Performance
- Indexes listed above for frequent queries.
- Pagination on doctors and prescriptions lists.
- Near real-time UI updates via polling at 30 seconds.

### 7.3 Reliability and Data Integrity
- Conflict checks on appointment booking to prevent double booking.
- Status validation for appointment transitions.
- Defensive null handling in controllers to satisfy schema validators.

### 7.4 Usability
- Role-specific dashboards and navigation.
- Search and filtering on key lists.
- Clear status labels and summaries.

## 8) API Summary

Base URL: from `API_BASE_URL` in [lib/Service/api_config.dart](lib/Service/api_config.dart)

Core endpoints:
- Auth: `/api/auth/*`
- Hospitals: `/api/hospitals`
- Doctors: `/api/doctors`
- Patients: `/api/patients`
- Staff: `/api/staff`
- Appointments: `/api/appointments`
- Health Records: `/api/health-records`
- Medical Records: `/api/medical-records`
- Prescriptions: `/api/prescriptions`
- AI: `/api/ai/*`
- Live Queue: `/api/live-queue`

## 9) Refresh and Real-Time Behavior

- Dashboards and key lists refresh automatically every 30 seconds when visible.
- Manual pull-to-refresh exists on several lists.
- This provides live data visibility without WebSocket complexity.

## 10) Assumptions and Notes

- Prescriptions and medical records are derived from the `health_records` collection.
- There is no dedicated `prescriptions` collection in the backend.
- The Flutter app relies on REST APIs for all data; no local caching beyond JWT and user metadata.
