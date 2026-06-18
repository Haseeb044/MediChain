// ============================================================
// MediChain HMS - MongoDB Initialization Script
// Run this script in MongoDB Compass MongoDB Shell or mongosh
// ============================================================

// Switch to the target database


// ============================================================
// 2. COLLECTION SCHEMA VALIDATION & SETUP
// ============================================================

// --- 2.1 users Collection ---
db.createCollection("users", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["email", "password_hash", "full_name", "role"],
      properties: {
        email: { bsonType: "string", description: "Unique email" },
        password_hash: { bsonType: "string" },
        full_name: { bsonType: "string" },
        phone_number: { bsonType: "string" },
        role: { enum: ["admin", "staff", "doctor", "patient"] },
        is_active: { bsonType: "bool" },
        created_at: { bsonType: "date" }
      }
    }
  }
});

// --- 2.2 hospitals Collection ---
db.createCollection("hospitals", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["hospital_name"],
      properties: {
        hospital_name: { bsonType: "string" },
        address: { bsonType: "string" },
        city: { bsonType: "string" },
        phone_number: { bsonType: "string" },
        email: { bsonType: "string" },
        license_number: { bsonType: "string" }
      }
    }
  }
});

// --- 2.3 doctors Collection ---
db.createCollection("doctors", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["user_id", "specialization"],
      properties: {
        user_id: { bsonType: "objectId", description: "Reference to users" },
        hospital_id: { bsonType: "objectId", description: "Reference to hospitals" },
        specialization: { bsonType: "string" },
        qualification: { bsonType: "string" },
        experience_years: { bsonType: "double" },
        license_number: { bsonType: "string" },
        consultation_fee: { bsonType: "double" },
        available_days: { bsonType: "array", items: { bsonType: "string" } },
        is_profile_complete: { bsonType: "bool" }
      }
    }
  }
});

// --- 2.4 patients Collection ---
db.createCollection("patients", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["user_id"],
      properties: {
        user_id: { bsonType: "objectId", description: "Reference to users" },
        hospital_id: { bsonType: "objectId", description: "Reference to hospitals" },
        date_of_birth: { bsonType: "date" },
        gender: { bsonType: "string" },
        blood_group: { bsonType: "string" },
        address: { bsonType: "string" },
        emergency_contact: {
          bsonType: "object",
          properties: {
            name: { bsonType: "string" },
            phone: { bsonType: "string" }
          }
        },
        assigned_doctor_id: { bsonType: "objectId" },
        registration_date: { bsonType: "date" },
        insurance_number: { bsonType: "string" },
        allergies: { bsonType: "array", items: { bsonType: "string" } },
        chronic_diseases: { bsonType: "array", items: { bsonType: "string" } },
        is_profile_complete: { bsonType: "bool" }
      }
    }
  }
});

// --- 2.5 staff Collection ---
db.createCollection("staff", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["user_id"],
      properties: {
        user_id: { bsonType: "objectId", description: "Reference to users" },
        hospital_id: { bsonType: "objectId", description: "Reference to hospitals" },
        staff_type: { bsonType: "string" },
        department: { bsonType: "string" },
        shift: { bsonType: "string", enum: ["Morning", "Evening", "Night"] },
        joining_date: { bsonType: "date" },
        is_profile_complete: { bsonType: "bool" }
      }
    }
  }
});

// --- 2.6 appointments Collection (AI-Enhanced) ---
db.createCollection("appointments", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["patient_id", "doctor_id", "appointment_date", "status"],
      properties: {
        patient_id: { bsonType: "objectId", description: "Reference to patients" },
        doctor_id: { bsonType: "objectId", description: "Reference to doctors" },
        hospital_id: { bsonType: "objectId", description: "Reference to hospitals" },
        appointment_date: { bsonType: "date" },
        time_slot: { bsonType: "string" },
        raw_symptoms: { bsonType: "string" },
        ai_classified_specialty: { bsonType: "string" },
        ai_urgency_level: { bsonType: "string", enum: ["Low", "Medium", "High"] },
        is_critical: { bsonType: "bool" },
        predicted_wait_time_mins: { bsonType: "double" },
        status: { bsonType: "string", enum: ["requested", "scheduled", "completed", "cancelled", "noShow"] },
        reason: { bsonType: "string" },
        notes: { bsonType: "string" },
        created_at: { bsonType: "date" }
      }
    }
  }
});

// --- 2.7 health_records Collection (Unified NoSQL) ---
db.createCollection("health_records", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["patient_id", "doctor_id", "visit_date"],
      properties: {
        patient_id: { bsonType: "objectId", description: "Reference to patients" },
        doctor_id: { bsonType: "objectId", description: "Reference to doctors" },
        visit_date: { bsonType: "date" },
        appointment_id: { bsonType: "objectId" },
        clinical_summary: {
          bsonType: "object",
          properties: {
            diagnosis: { bsonType: "string" },
            notes: { bsonType: "string" }
          }
        },
        medicines: {
          bsonType: "array",
          items: {
            bsonType: "object",
            properties: {
              name: { bsonType: "string" },
              dosage: { bsonType: "string" },
              frequency: { bsonType: "string" },
              duration_days: { bsonType: "double" },
              instructions: { bsonType: "string" }
            }
          }
        },
        lab_tests: {
          bsonType: "array",
          items: {
            bsonType: "object",
            properties: {
              test_type: { bsonType: "string" },
              sample_date: { bsonType: "date" },
              result_date: { bsonType: "date" },
              test_details: { bsonType: "string" },
              results: { bsonType: "string" },
              conducted_by: { bsonType: "string" },
              attachment_urls: { bsonType: "array", items: { bsonType: "string" } },
              status: { bsonType: "string" }
            }
          }
        },
        financials: {
          bsonType: "object",
          properties: {
            consultation_fee: { bsonType: "double" },
            is_paid: { bsonType: "bool" }
          }
        },
        created_at: { bsonType: "date" }
      }
    }
  }
});

// --- 2.8 live_queue_metrics Collection (Ephemeral) ---
db.createCollection("live_queue_metrics", {
  validator: {
    $jsonSchema: {
      bsonType: "object",
      required: ["doctor_id", "last_updated"],
      properties: {
        doctor_id: { bsonType: "objectId" },
        current_patient_id: { bsonType: "objectId" },
        total_waiting_count: { bsonType: "double" },
        average_delay_duration_mins: { bsonType: "double" },
        last_updated: { bsonType: "date" }
      }
    }
  }
});

// ============================================================
// 3. ADVANCED INDEX CONFIGURATIONS
// ============================================================

// 3.1 UNIQUE KEY INDEX: Prevents email conflicts during registration/login
print("Creating unique index on users.email...");
db.users.createIndex({ email: 1 }, { unique: true });

// 3.2 MULTIKEY INDEX: Indexes allergies array for fast doctor dashboard warnings
print("Creating multikey index on patients.allergies...");
db.patients.createIndex({ allergies: 1 });

// 3.3 COMPOUND INDEX (AI Triage Queue): Pre-sorts queue by doctor, date, urgency
print("Creating compound index on appointments...");
db.appointments.createIndex({
  doctor_id: 1,
  appointment_date: 1,
  ai_urgency_level: -1
});

// 3.4 COMPOUND INDEX (Specialty Search): Optimizes AI doctor matching engine
print("Creating compound index on doctors.specialization + available_days...");
db.doctors.createIndex({ specialization: 1, available_days: 1 });

// 3.5 SPARSE INDEX: Indexes ONLY critical emergencies for ER views
print("Creating sparse index on appointments.is_critical...");
db.appointments.createIndex({ is_critical: 1 }, { sparse: true });

// 3.6 TTL INDEX: Auto-purges queue metrics after 24 hours (86400 seconds)
print("Creating TTL index on live_queue_metrics.last_updated...");
db.live_queue_metrics.createIndex({ last_updated: 1 }, { expireAfterSeconds: 86400 });

// ============================================================
// 4. ADDITIONAL PERFORMANCE INDEXES
// ============================================================

// Reference indexes for frequent lookups
db.appointments.createIndex({ patient_id: 1, appointment_date: -1 });
db.appointments.createIndex({ status: 1 });
db.health_records.createIndex({ patient_id: 1, visit_date: -1 });
db.health_records.createIndex({ doctor_id: 1, visit_date: -1 });
db.doctors.createIndex({ user_id: 1 }, { unique: true });
db.patients.createIndex({ user_id: 1 }, { unique: true });
db.staff.createIndex({ user_id: 1 }, { unique: true });
db.doctors.createIndex({ hospital_id: 1 });
db.patients.createIndex({ hospital_id: 1 });
db.staff.createIndex({ hospital_id: 1 });

print("");
print("=== MediChain HMS MongoDB Setup Complete ===");
print("Collections created: users, hospitals, doctors, patients, staff, appointments, health_records, live_queue_metrics");
print("Advanced indexes applied: Unique, Multikey, Compound (x2), Sparse, TTL");
print("");

// ============================================================
// 5. VERIFICATION QUERIES (Run in MongoDB Shell)
// ============================================================

// Verification 1: Prove AI Triage Compound Index efficiency
// db.appointments.find({
//   doctor_id: ObjectId("REPLACE_WITH_ACTUAL_DOCTOR_ID"),
//   appointment_date: ISODate("2026-05-16T00:00:00Z")
// }).sort({ ai_urgency_level: -1 }).explain("executionStats");
//
// Verification 2: Prove Sparse Index isolates critical cases
// db.appointments.find({ is_critical: true }).explain("executionStats");
//
// Verification 3: List all indexes
// db.users.getIndexes();
// db.appointments.getIndexes();
// db.doctors.getIndexes();
// db.patients.getIndexes();
// db.live_queue_metrics.getIndexes();

print("Verification queries are in the comments above.");
print("To run verification, uncomment the queries and replace ObjectId placeholders.");
