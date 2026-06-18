class MedicalRecord {
  final String recordId;
  final String patientId;
  final String testType;
  final DateTime sampleDate;
  final DateTime resultDate;
  final String testDetails;
  final String results;
  final String conductedBy;
  final List<String> attachmentUrls;
  final String notes;

  MedicalRecord({
    required this.recordId,
    this.patientId = '',
    this.testType = '',
    DateTime? sampleDate,
    DateTime? resultDate,
    this.testDetails = '',
    this.results = '',
    this.conductedBy = '',
    this.attachmentUrls = const [],
    this.notes = '',
  }) : sampleDate = sampleDate ?? DateTime.now(),
       resultDate = resultDate ?? DateTime.now();

  factory MedicalRecord.fromJson(Map<String, dynamic> json) {
    final labTests = json['lab_tests'] as List?;
    if (labTests != null && labTests.isNotEmpty) {
      final test = labTests[0] as Map<String, dynamic>;
      return MedicalRecord(
        recordId: (json['record_id'] ?? json['recordId'] ?? json['_id'] ?? '').toString(),
        patientId: (json['patient_id'] ?? json['patientId'] ?? '').toString(),
        testType: (test['test_type'] ?? test['testType'] ?? '').toString(),
        sampleDate: _parseDate(test['sample_date'] ?? test['sampleDate']),
        resultDate: _parseDate(test['result_date'] ?? test['resultDate']),
        testDetails: (test['test_details'] ?? test['testDetails'] ?? '').toString(),
        results: (test['results'] ?? '').toString(),
        conductedBy: (test['conducted_by'] ?? test['conductedBy'] ?? '').toString(),
        attachmentUrls: test['attachment_urls'] != null
            ? List<String>.from(test['attachment_urls'] as List)
            : test['attachmentUrls'] != null
                ? List<String>.from(test['attachmentUrls'] as List)
                : [],
        notes: (json['clinical_summary']?['notes'] ?? json['notes'] ?? '').toString(),
      );
    }

    return MedicalRecord(
      recordId: (json['record_id'] ?? json['recordId'] ?? json['_id'] ?? '').toString(),
      patientId: (json['patient_id'] ?? json['patientId'] ?? '').toString(),
      testType: (json['test_type'] ?? json['testType'] ?? '').toString(),
      sampleDate: _parseDate(json['sample_date'] ?? json['sampleDate']),
      resultDate: _parseDate(json['result_date'] ?? json['resultDate']),
      testDetails: (json['test_details'] ?? json['testDetails'] ?? '').toString(),
      results: (json['results'] ?? '').toString(),
      conductedBy: (json['conducted_by'] ?? json['conductedBy'] ?? '').toString(),
      attachmentUrls: json['attachment_urls'] != null
          ? List<String>.from(json['attachment_urls'] as List)
          : json['attachmentUrls'] != null
              ? List<String>.from(json['attachmentUrls'] as List)
              : [],
      notes: (json['notes'] ?? '').toString(),
    );
  }

  static DateTime _parseDate(dynamic v) {
    if (v == null) return DateTime.now();
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString()) ?? DateTime.now();
  }
}
