import 'package:flutter/material.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/Service/DoctorDBLayer.dart';
import 'package:hospital_management_system/Model_Classes/doctor.dart';
import 'doctor_detail_screen.dart';

class DoctorsListScreen extends StatefulWidget {
  const DoctorsListScreen({super.key});

  @override
  State<DoctorsListScreen> createState() => _DoctorsListScreenState();
}

class _DoctorsListScreenState extends State<DoctorsListScreen> {
  late DoctorDBLayer _doctorService;
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  List<Doctor> _doctors = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _limit = 20;
  int _offset = 0;
  // Role fetching is not required for listing; removing unused field

  @override
  void initState() {
    super.initState();
    _doctorService = DoctorDBLayer();
    _fetchDoctors(reset: true);
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_hasMore || _isLoadingMore) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _fetchDoctors();
    }
  }

  Future<void> _fetchDoctors({bool reset = false}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _hasMore = true;
        _offset = 0;
        _doctors = [];
      });
    } else {
      if (!_hasMore) return;
      setState(() => _isLoadingMore = true);
    }
    try {
      final user = ApiService.instance.currentUser;
      if (user == null) {
        if (mounted) _showErrorAndPop('Please login first');
        return;
      }

      // Patients should view all doctors; server-side sort by experience desc
      final doctors = await _doctorService.fetchDoctorsPaged(
        search: _searchController.text,
        limit: _limit,
        offset: _offset,
      );

      if (mounted) {
        setState(() {
          _doctors.addAll(doctors);
          _offset += doctors.length;
          _hasMore = doctors.length == _limit;
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      print('Error fetching doctors: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
          _hasMore = false;
        });
        _showError('Failed to load doctors: ${e.toString()}');
      }
    }
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  void _showErrorAndPop(String msg) {
    if (!mounted) return;
    _showError(msg);
    Navigator.pop(context);
  }

  void _onSearchSubmit(String _) {
    _fetchDoctors(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7FCFF),
        elevation: 0,
        title: const Text('Find a Doctor', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: Colors.black87)),
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              height: 55,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                boxShadow: [BoxShadow(color: Colors.grey.withValues(alpha: 0.15), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: TextField(
                controller: _searchController,
                onSubmitted: _onSearchSubmit,
                decoration: InputDecoration(
                  hintText: 'Search by specialty...',
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF00ACC1)),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                ),
              ),
            ),
          ),

          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF00ACC1)))
                : _doctors.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _doctors.length + (_isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index >= _doctors.length) {
                            return const Padding(
                              padding: EdgeInsets.all(12.0),
                              child: Center(child: CircularProgressIndicator(color: Color(0xFF00ACC1))),
                            );
                          }
                          return _DoctorCard(doctor: _doctors[index]);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.medical_services_outlined, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 20),
          Text(
            _searchController.text.isEmpty ? 'No Doctors Available' : 'No doctors found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 10),
          Text(
            _searchController.text.isEmpty ? 'No doctors in the system yet' : 'Try different search terms',
            style: TextStyle(color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

class _DoctorCard extends StatelessWidget {
  final Doctor doctor;

  const _DoctorCard({required this.doctor});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DoctorDetailScreen(
              doctorData: {
                'doctor_id': doctor.doctorId,
                'full_name': doctor.fullName,
                'specialization': doctor.specialization,
                'experience_years': doctor.experienceYears,
                'consultation_fee': doctor.consultationFee,
                'qualification': doctor.qualification,
                'available_days': doctor.availableDays,
                'email': doctor.email,
                'phone_number': doctor.phoneNumber,
              },
            ),
          ),
        );
        if (result == true) {
          // Bubble up the booking success to ancestor screens (e.g., PatientDashboard)
          Navigator.pop(context, true);
        }
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 6),
            )
          ],
        ),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: 40,
              backgroundColor: const Color(0xFF00ACC1).withValues(alpha: 0.1),
              child: Text(
                doctor.fullName
                    .split(' ')
                    .map((e) => e[0])
                    .take(2)
                    .join()
                    .toUpperCase(),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF00ACC1),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dr. ${doctor.fullName}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    doctor.specialization,
                    style: const TextStyle(
                      color: Color(0xFF00ACC1),
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.work_history,
                          size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 4),
                      Text(
                        '${doctor.experienceYears} years',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      const SizedBox(width: 16),
                      Icon(Icons.attach_money,
                          size: 16, color: Colors.grey.shade600),
                      Text(
                        '\$${doctor.consultationFee}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const Icon(Icons.arrow_forward_ios,
                color: Color(0xFF00ACC1), size: 20),
          ],
        ),
      ),
    );
  }
}