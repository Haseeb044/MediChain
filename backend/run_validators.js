const { MongoClient } = require('mongodb');

const uri = "mongodb+srv://Haseeb0440:Haseeb0440@cluster0.2lpemqh.mongodb.net/medichain_hms?retryWrites=true&w=majority";

async function updateValidators() {
  const client = new MongoClient(uri);
  try {
    await client.connect();
    const db = client.db('medichain_hms');

    // 1. Doctors
    await db.command({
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
            experience_years: { bsonType: "number" },
            license_number: { bsonType: "string" },
            consultation_fee: { bsonType: "number" },
            available_days: { bsonType: "array", items: { bsonType: "string" } },
            is_profile_complete: { bsonType: "bool" }
          }
        }
      },
      validationLevel: "strict",
      validationAction: "error"
    });
    console.log("Doctors validator updated");

    // 2. Appointments
    await db.command({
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
            predicted_wait_time_mins: { bsonType: "number" },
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
    console.log("Appointments validator updated");

    // 3. Health Records
    await db.command({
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
                  duration_days: { bsonType: "number" },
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
                consultation_fee: { bsonType: "number" },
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
    console.log("Health Records validator updated");

    // 4. Live Queue Metrics
    await db.command({
      collMod: "live_queue_metrics",
      validator: {
        $jsonSchema: {
          bsonType: "object",
          required: ["doctor_id", "last_updated"],
          properties: {
            doctor_id: { bsonType: "objectId" },
            current_patient_id: { bsonType: "objectId" },
            total_waiting_count: { bsonType: "number" },
            average_delay_duration_mins: { bsonType: "number" },
            last_updated: { bsonType: "date" }
          }
        }
      },
      validationLevel: "strict",
      validationAction: "error"
    });
    console.log("Live Queue Metrics validator updated");

  } catch (error) {
    console.error("Error updating validators:", error);
  } finally {
    await client.close();
  }
}

updateValidators();
