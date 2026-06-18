const { GoogleGenerativeAI } = require('@google/generative-ai');

const SPECIALTIES = [
  'Cardiology', 'Dermatology', 'Neurology', 'Orthopedics',
  'Pediatrics', 'General Medicine', 'Ophthalmology', 'ENT',
  'Psychiatry', 'Gynecology', 'Gastroenterology', 'Pulmonology',
  'Endocrinology', 'Nephrology', 'Urology'
];

const classifySymptoms = async (symptoms) => {
  const apiKey = process.env.GEMINI_API_KEY;
  if (!apiKey || apiKey === 'your_gemini_api_key_here') {
    return fallbackClassification(symptoms);
  }

  try {
    const genAI = new GoogleGenerativeAI(apiKey);
    const model = genAI.getGenerativeModel({ model: 'gemini-2.0-flash' });

    const prompt = `Classify these symptoms into ONE medical specialty and assign urgency level.

Specialties: ${SPECIALTIES.join(', ')}

Urgency levels: "Low" (routine/checkup), "Medium" (non-urgent but needs attention), "High" (immediate/emergency)

Return ONLY valid JSON with no markdown or extra text:
{
  "specialty": "exact specialty name from list",
  "urgency": "Low|Medium|High",
  "confidence": 0.0-1.0
}

Symptoms: "${symptoms}"`;

    const result = await model.generateContent(prompt);
    const text = result.response.text().trim();

    const cleaned = text.replace(/```json?/gi, '').replace(/```/g, '').trim();
    const parsed = JSON.parse(cleaned);

    if (!SPECIALTIES.includes(parsed.specialty)) {
      parsed.specialty = 'General Medicine';
    }
    if (!['Low', 'Medium', 'High'].includes(parsed.urgency)) {
      parsed.urgency = 'Low';
    }

    return parsed;
  } catch (error) {
    console.error('Gemini API error:', error.message);
    return fallbackClassification(symptoms);
  }
};

const fallbackClassification = (symptoms) => {
  const text = symptoms.toLowerCase();

  if (text.includes('chest') || text.includes('heart') || text.includes('palpitation')) {
    return { specialty: 'Cardiology', urgency: 'High', confidence: 0.7 };
  }
  if (text.includes('headache') || text.includes('dizzy') || text.includes('brain')) {
    return { specialty: 'Neurology', urgency: 'Medium', confidence: 0.7 };
  }
  if (text.includes('rash') || text.includes('skin') || text.includes('acne')) {
    return { specialty: 'Dermatology', urgency: 'Low', confidence: 0.7 };
  }
  if (text.includes('bone') || text.includes('joint') || text.includes('fracture')) {
    return { specialty: 'Orthopedics', urgency: 'Medium', confidence: 0.7 };
  }
  if (text.includes('child') || text.includes('fever') || text.includes('cough')) {
    return { specialty: 'Pediatrics', urgency: 'Low', confidence: 0.7 };
  }
  if (text.includes('stomach') || text.includes('vomit') || text.includes('diarrhea')) {
    return { specialty: 'Gastroenterology', urgency: 'Medium', confidence: 0.7 };
  }
  if (text.includes('eye') || text.includes('vision') || text.includes('blur')) {
    return { specialty: 'Ophthalmology', urgency: 'Medium', confidence: 0.7 };
  }
  if (text.includes('ear') || text.includes('hearing') || text.includes('throat')) {
    return { specialty: 'ENT', urgency: 'Low', confidence: 0.7 };
  }
  if (text.includes('breath') || text.includes('lung') || text.includes('asthma')) {
    return { specialty: 'Pulmonology', urgency: 'High', confidence: 0.7 };
  }
  if (text.includes('urine') || text.includes('kidney') || text.includes('bladder')) {
    return { specialty: 'Urology', urgency: 'Medium', confidence: 0.7 };
  }
  if (text.includes('diabetes') || text.includes('thyroid') || text.includes('hormone')) {
    return { specialty: 'Endocrinology', urgency: 'Medium', confidence: 0.7 };
  }

  return { specialty: 'General Medicine', urgency: 'Low', confidence: 0.5 };
};

module.exports = { classifySymptoms, SPECIALTIES };
