/// Mirrors the web demo placement workflow until the backend provides placement endpoints.
class PlacementStore {
  static final List<Map<String, dynamic>> _rows = _webDemoRows();

  Future<List<Map<String, dynamic>>> list() async =>
      _rows.map((row) => Map<String, dynamic>.from(row)).toList();

  Future<List<Map<String, dynamic>>> confirmSelection(
    String id,
    String startDate,
  ) async {
    for (final row in _rows) {
      if (row['id'] == id) {
        row['stage'] = 'Selected';
        row['employmentStartDate'] = startDate;
        row['employerConfirmed'] = true;
        row['lastUpdated'] = DateTime.now().toIso8601String().substring(0, 10);
      }
    }
    return list();
  }

  Future<List<Map<String, dynamic>>> confirmEmployment(String id) async {
    for (final row in _rows) {
      if (row['id'] == id) {
        row['stage'] = 'Commenced Employment';
        row['candidateConfirmed'] = true;
        row['lastUpdated'] = DateTime.now().toIso8601String().substring(0, 10);
      }
    }
    return list();
  }

  static List<Map<String, dynamic>> _webDemoRows() => [
    {
      'id': 'PLC-001',
      'candidateId': '1',
      'candidateName': 'Abebe Kebede',
      'employerName': 'St. Gabriel General Hospital',
      'positionTitle': 'Senior ICU Nurse',
      'location': 'Addis Ababa',
      'stage': 'Commenced Employment',
      'interviewDate': '2024-11-25',
      'selectionDate': '2024-11-28',
      'offerAcceptedDate': '2024-11-30',
      'employmentStartDate': '2024-12-05',
      'followUpDate': '2025-03-05',
      'employerConfirmed': true,
      'candidateConfirmed': true,
      'lastUpdated': '2024-12-05',
    },
    {
      'id': 'PLC-002',
      'candidateId': '2',
      'candidateName': 'Sara Mohammed',
      'employerName': 'Rohobot Home Care',
      'positionTitle': 'Home Care Midwife',
      'location': 'Adama',
      'stage': 'Selected',
      'interviewDate': '2024-11-20',
      'selectionDate': '2024-11-27',
      'employmentStartDate': null,
      'followUpDate': null,
      'employerConfirmed': true,
      'candidateConfirmed': false,
      'lastUpdated': '2024-11-27',
    },
    {
      'id': 'PLC-003',
      'candidateId': '4',
      'candidateName': 'Elena Tesfaye',
      'employerName': 'Bethel Clinic',
      'positionTitle': 'General Practitioner',
      'location': 'Addis Ababa',
      'stage': 'Interviewed',
      'interviewDate': '2024-11-22',
      'selectionDate': null,
      'employmentStartDate': null,
      'followUpDate': null,
      'employerConfirmed': false,
      'candidateConfirmed': false,
      'unsuccessfulReason': 'Candidate lacked specific pediatric experience.',
      'lastUpdated': '2024-11-22',
    },
  ];
}
