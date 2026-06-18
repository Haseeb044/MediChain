import 'package:flutter/material.dart';
import 'Service/ApiService.dart';
import 'Service/AuthService.dart';

// Screens
import 'screens/login_page.dart';
import 'screens/register_page.dart';
import 'screens/OnboardingScreen.dart';
import 'screens/animated_onboarding_intro.dart';
import 'screens/staff_dashboard.dart';
import 'screens/admin_dashboard.dart';
import 'screens/DoctorDashboard.dart';
import 'screens/PatientDashboard.dart';
import 'screens/appointments_screen.dart';
import 'screens/doctors_list_screen.dart';
import 'screens/patients_list_screen.dart';
import 'screens/records_list_screen.dart';
import 'screens/prescriptions_screen.dart';
import 'screens/staff_profile_screen.dart';
import 'screens/patient_profile_screen.dart';
import 'screens/doctor_profile_screen.dart';
import 'screens/visits_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'screens/patient_profile_setup.dart';
import 'screens/doctor_profile_setup.dart';
import 'screens/appointment_booking_screen.dart';
import 'screens/create_medical_record_screen.dart';
import 'screens/create_prescription_screen.dart';
import 'screens/create_visit_screen.dart';
import 'screens/add_hospital_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MediChain HMS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4DD0E1)),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const AnimatedOnboardingIntro(),
        '/auth_check': (context) => const RoleBasedRouter(),
        '/onboarding_intro': (context) => const AnimatedOnboardingIntro(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/login': (context) => const LoginPage(),
        '/register': (context) => const RegisterPage(),

        '/profile_setup': (context) => const ProfileSetupScreen(),
        '/patient_profile_setup': (context) => const PatientProfileSetup(),
        '/doctor_profile_setup': (context) => const DoctorProfileSetup(),

        '/staff_dashboard': (context) => const StaffDashboard(),
        '/admin_dashboard': (context) => const AdminDashboard(),
        '/patient_dashboard': (context) => const PatientDashboard(),
        '/doctor_dashboard': (context) => const DoctorDashboard(),

        '/appointments': (context) => const AppointmentsScreen(),
        '/doctors': (context) => const DoctorsListScreen(),
        '/patients': (context) => const PatientsListScreen(),
        '/records': (context) => const MedicalRecordsScreen(),
        '/prescriptions': (context) => const PrescriptionsScreen(),
        '/visits': (context) => const VisitsScreen(),
        '/add_hospital': (context) => const AddHospitalScreen(),

        '/staff_profile': (context) => const StaffProfileScreen(),
        '/patient_profile': (context) => const PatientProfileScreen(),
        '/doctor_profile': (context) => const DoctorProfileScreen(),

        '/create_medical_record': (context) => const CreateMedicalRecordScreen(),
        '/create_prescription': (context) => const CreatePrescriptionScreen(),
        '/create_visit': (context) => const CreateVisitScreen(patientData: {}),
      },

      onGenerateRoute: (settings) {
        if (settings.name == '/appointment_booking') {
          final doctorData = settings.arguments as Map<String, dynamic>?;
          return MaterialPageRoute(builder: (_) => AppointmentBookingScreen(doctorData: doctorData));
        }
        if (settings.name == '/create_medical_record') {
          return MaterialPageRoute(builder: (_) => const CreateMedicalRecordScreen());
        }
        if (settings.name == '/create_prescription') {
          return MaterialPageRoute(builder: (_) => const CreatePrescriptionScreen());
        }
        if (settings.name == '/create_visit') {
          final patientData = settings.arguments as Map<String, dynamic>?;
          return MaterialPageRoute(builder: (_) => CreateVisitScreen(patientData: patientData ?? {}));
        }
        return null;
      },
    );
  }
}

class RoleBasedRouter extends StatefulWidget {
  const RoleBasedRouter({super.key});
  @override
  State<RoleBasedRouter> createState() => _RoleBasedRouterState();
}

class _RoleBasedRouterState extends State<RoleBasedRouter> {
  bool _checking = true;
  String _targetRoute = '/onboarding_intro';

  @override
  void initState() {
    super.initState();
    _determineRoute();
  }

  Future<void> _determineRoute() async {
    await Future.delayed(const Duration(milliseconds: 600));

    final isLoggedIn = ApiService.instance.isAuthenticated;

    if (!isLoggedIn) {
      _targetRoute = '/onboarding_intro';
    } else {
      try {
        final role = await ApiService.instance.getUserRole();
        if (role == null) {
          await AuthService.logout();
          _targetRoute = '/onboarding_intro';
        } else {
          final isComplete = await ApiService.instance.isProfileComplete(role);
          if (isComplete) {
            _targetRoute = switch (role) {
              'patient' => '/patient_dashboard',
              'doctor' => '/doctor_dashboard',
              'staff' => '/staff_dashboard',
              'admin' => '/admin_dashboard',
              _ => '/staff_dashboard',
            };
          } else {
            _targetRoute = switch (role) {
              'patient' => '/patient_profile_setup',
              'doctor' => '/doctor_profile_setup',
              'staff' => '/profile_setup',
              'admin' => '/admin_dashboard',
              _ => '/profile_setup',
            };
          }
        }
      } catch (e) {
        print('Error determining route: $e');
        await AuthService.logout();
        _targetRoute = '/onboarding';
      }
    }

    if (mounted) setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        backgroundColor: Color(0xFFF7FCFF),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Color(0xFF4DD0E1)),
              SizedBox(height: 24),
              Text("Welcome back...", style: TextStyle(fontSize: 18)),
            ],
          ),
        ),
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.pushReplacementNamed(context, _targetRoute);
    });

    return const Scaffold(body: SizedBox.shrink());
  }
}
