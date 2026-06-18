# Hospital Management System - Feature and Module Breakdown

Date: 2026-05-14

This document summarizes the current features, modules, and flows implemented in the Flutter app and its Supabase-backed data model. It is based on the code in lib/ and the schema in schema.sql.

## 1) Project Overview
- App name: MediChain HMS
- Frontend: Flutter (Material 3)
- Backend: Supabase (PostgreSQL + Auth)
- Data model: relational tables (users, hospitals, doctors, patients, staff, appointments, medical_records, prescriptions, visits)
- Roles: admin, staff, doctor, patient

## 2) Authentication and Role System
- Auth uses Supabase Auth (email/password).
- The app stores the role in the public users table and always reads the role from DB (not from auth metadata).
- Login requires selecting a role, then verifies the selected role matches the actual role stored in users.
- Role-based routing decides which dashboard or setup screen to show.

### Role-based routing
- Entry screen: RoleBasedRouter in main.dart
- If not logged in: onboarding intro
- If logged in and role exists: route to dashboard or profile setup based on completion
- Admin bypasses profile setup and goes straight to admin dashboard

### Profile completion logic
- Patient: profile considered complete when a patients row exists
- Doctor/Staff: profile considered complete when the row exists and hospital_id is not null

## 3) Database Model Summary (schema.sql)
### users
- id, email, full_name, phone_number, role, created_at, is_active
- role values: doctor, staff, patient, admin

### hospitals
- hospital_id, hospital_name, address, city, phone_number, email, license_number

### doctors
- doctor_id, user_id, specialization, qualification, experience_years, license_number
- hospital_id, available_days (JSONB), consultation_fee

### patients
- patient_id, user_id, date_of_birth, gender, blood_group, address
- emergency_contact_name, emergency_contact_phone
- assigned_doctor_id, registration_date, insurance_number, allergies, chronic_diseases
- hospital_id (nullable)

### staff
- staff_id, user_id, staff_type, department, hospital_id, shift, joining_date

### appointments
- appointment_id, patient_id, doctor_id, hospital_id
- appointment_date, time_slot, reason, status, notes, created_at
- status values used in app: requested, scheduled, completed, cancelled, no_show

### medical_records
- record_id, patient_id, test_type, sample_date, result_date
- test_details, results, conducted_by, attachment_urls, notes

### prescriptions
- prescription_id, patient_id, doctor_id, prescription_date
- diagnosis, additional_notes, follow_up_date
- medicines JSONB array

### visits
- visit_id, patient_id, doctor_id, visit_date, consultation_fee
- is_paid, appointment_id

## 4) Screens and Modules

### 4.1 Onboarding and Entry
- AnimatedOnboardingIntro: splash-like intro with logo and animation
- OnboardingScreen: static onboarding screen with CTA to login
- LoginPage: role selection required, email/password login, success animation
- RegisterPage: role selection (patient/doctor/staff), creates user profile and skeleton role row

### 4.2 Dashboards

#### Admin Dashboard
- Quick actions: add hospital, doctors, patients, appointments, records, prescriptions, visits
- Global stats: total hospitals, doctors, patients, appointments, today visits
- Insights charts: appointments vs visits (7 days), appointment status pie (30 days)
- Real-time updates via Supabase streams

#### Staff Dashboard
- Quick actions: patients, appointments, records, prescriptions, visits, profile
- Today stats: appointments, patients, records, visits
- Pending appointments list with approve/reject
- Real-time updates via Supabase streams

#### Doctor Dashboard
- Quick actions: patients, appointments, create medical record, create prescription, profile
- Today stats: appointments, total patients, prescriptions, visits
- Insights charts: appointments vs prescriptions (7 days), appointment status pie
- Real-time updates via Supabase streams

#### Patient Dashboard
- Quick actions: doctors, appointments, prescriptions, records, visits, profile
- My health overview: today appointments, prescriptions, upcoming visits, records
- Latest appointment highlight card with status badge
- Insights charts: appointments vs prescriptions, appointment status pie
- Real-time updates via Supabase streams

### 4.3 App Drawer (Navigation)
- Role-based menu items
- Profile shortcut for non-admin roles
- Logout confirmation
- Placeholder items: Settings, Help and Support

### 4.4 Doctors Module
- DoctorsListScreen: paged list, search by specialization, highest experience first
- DoctorDetailScreen: detailed profile, availability, fee, booking CTA
- DoctorProfileSetup: required profile fields and hospital selection
- DoctorProfileScreen: view/edit own profile and available days

### 4.5 Patients Module
- PatientsListScreen: patient directory with search and role-based actions
  - Doctor: create medical record, write prescription
  - Staff: create/finalize visit
- PatientProfileSetup: required demographics and emergency contact
- PatientProfileScreen: view/edit personal and medical info

### 4.6 Appointments Module
- AppointmentBookingScreen: patient booking
  - Select hospital and doctor
  - Date/time + time slot
  - Reason and notes
  - Conflict checks by doctor/date/time_slot
  - Status created as requested
- AppointmentsScreen: role-based list
  - Patient: only own appointments
  - Doctor: own appointments
  - Staff: hospital-scoped appointments
  - Admin: all appointments
  - Staff/Doctor can confirm or reject requested appointments
  - Patient can book again with same doctor

### 4.7 Medical Records Module
- MedicalRecordsScreen: role-based listing
  - Patient: own records
  - Doctor: records for assigned patients
  - Staff/Admin: latest records (limited)
- CreateMedicalRecordScreen: doctor creates record for assigned patients
  - Test type, dates, details, results, conducted_by, notes

### 4.8 Prescriptions Module
- PrescriptionsScreen: role-based listing
  - Patient: own prescriptions
  - Doctor: own prescriptions
  - Search by diagnosis
- CreatePrescriptionScreen: doctor issues prescription
  - Diagnosis, notes, optional follow-up date
  - Dynamic medicines list stored as JSONB

### 4.9 Visits Module
- VisitsScreen: role-based listing
  - Patient: own visits
  - Doctor: visits where doctor is assigned
  - Staff/Admin: all visits
- CreateVisitScreen: staff or doctor finalizes a visit
  - Select patient and doctor
  - Auto-select doctor based on latest appointment when possible
  - Auto-complete latest scheduled appointment when visit is created

### 4.10 Hospitals Module
- AddHospitalScreen: admin adds hospitals
- HospitalsListScreen: searchable list
- HospitalDetailScreen: view hospital details
  - Manage staff action (opens StaffListScreen)
  - Placeholder: reports, settings

### 4.11 Staff Module
- StaffListScreen: directory of staff with role and shift display
- StaffProfileSetup: staff onboarding fields (type, dept, hospital, shift)
- StaffProfileScreen: view/edit staff profile

## 5) Services and Data Layers
- SupabaseService: initialization, auth, role lookup, profile completion check, hospital list
- AppointmentDBLayer: create appointments, update status, auto-assign doctor on schedule
- DoctorDBLayer: list doctors, filter by hospital, paged search
- PatientDBLayer: basic CRUD (not used for joined UI lists)
- PrescriptionDBLayer: create prescriptions, update status if column exists
- MedicalRecordDBLayer2: insert records; schema tolerant
- VisitDBLayer: fetch visits with joined names
- AuditDBLayer: writes audit logs (planned)
- EmailService: placeholder for outbound email

## 6) UI and Shared Components
- app_theme.dart: consistent colors, spacing, typography, gradients
- dashboard_charts.dart: reusable line and pie charts
- success_animation.dart: login/register success overlay

## 7) Notes and Current Implementation Details
- Registration inserts skeleton role rows (patients/doctors/staff) and profile setup also inserts rows. If the DB enforces UNIQUE(user_id), inserts may fail unless data is cleaned or setup is changed to update.
- Appointments use status requested -> scheduled -> completed/cancelled/no_show.
- Some screens include placeholder actions (reports, settings, help).
- The app supports both joined and non-joined queries to handle RLS variations.
- The code assumes a relational schema today; for MongoDB migration, the feature list above shows what collections and relationships you must preserve.
