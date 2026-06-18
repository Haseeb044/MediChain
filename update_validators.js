// ============================================================
// Run this in MongoDB Compass Shell or mongosh
// Switch to the target database first:
// use medichain_hms
// ============================================================

// 1. Fix doctors collection: experience_years int -> double
db.runCommand({
  collMod: "doctors",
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
  },
  validationLevel: "strict",
  validationAction: "error"
});

// 2. Fix appointments collection: predicted_wait_time_mins int -> double
db.runCommand({
  collMod: "appointments",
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
  },
  validationLevel: "strict",
  validationAction: "error"
});

// 3. Fix health_records collection: duration_days int -> double
db.runCommand({
  collMod: "health_records",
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
  },
  validationLevel: "strict",
  validationAction: "error"
});

// 4. Fix live_queue_metrics collection: int fields -> double
db.runCommand({
  collMod: "live_queue_metrics",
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
  },
  validationLevel: "strict",
  validationAction: "error"
});

print("=== All collection validators updated successfully ===");
