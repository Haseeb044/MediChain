import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:hospital_management_system/Service/AuthService.dart';
import 'package:hospital_management_system/Service/ApiService.dart';
import 'package:hospital_management_system/widgets/success_animation.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final ScrollController _pageScrollController = ScrollController();
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;
  bool _isPasswordVisible = false;
  String? _selectedRole;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedRole == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select your role to continue"),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final res = await AuthService.login(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
        role: _selectedRole,
      );

      final user = res['user'] as Map<String, dynamic>?;
      final actualRole = user?['role']?.toString();

      if (actualRole == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('User role not found. Please contact admin.'),
            backgroundColor: Colors.red,
          ),
        );
        await AuthService.logout();
        setState(() => _loading = false);
        return;
      }

      final isComplete = await ApiService.instance.isProfileComplete(actualRole);

      if (!mounted) return;

      if (isComplete) {
        await showGeneralDialog<void>(
          context: context,
          barrierDismissible: false,
          barrierLabel: 'Login Success',
          barrierColor: Colors.black54,
          transitionDuration: const Duration(milliseconds: 350),
          pageBuilder: (context, a1, a2) => const Center(
            child: SuccessAnimationWidget(message: 'Login successful! Redirecting...'),
          ),
        );
        final route = switch (actualRole) {
          'patient' => '/patient_dashboard',
          'doctor' => '/doctor_dashboard',
          'staff' => '/staff_dashboard',
          'admin' => '/admin_dashboard',
          _ => '/staff_dashboard',
        };
        Navigator.of(context).pushNamedAndRemoveUntil(route, (route) => false);
      } else {
        await showGeneralDialog<void>(
          context: context,
          barrierDismissible: false,
          barrierLabel: 'Login Success',
          barrierColor: Colors.black54,
          transitionDuration: const Duration(milliseconds: 350),
          pageBuilder: (context, a1, a2) => const Center(
            child: SuccessAnimationWidget(message: 'Login successful!\nRedirecting to profile setup...'),
          ),
        );
        final route = switch (actualRole) {
          'patient' => '/patient_profile_setup',
          'doctor' => '/doctor_profile_setup',
          'staff' => '/profile_setup',
          'admin' => '/admin_dashboard',
          _ => '/profile_setup',
        };
        Navigator.of(context).pushNamedAndRemoveUntil(route, (route) => false);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _pageScrollController.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Widget _buildInputField({
    required IconData icon,
    required String hintText,
    required TextEditingController controller,
    required String? Function(String?) validator,
    required bool isPassword,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 0,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextFormField(
        controller: controller,
        obscureText: isPassword && !_isPasswordVisible,
        keyboardType: isPassword ? TextInputType.text : TextInputType.emailAddress,
        validator: validator,
        style: const TextStyle(fontSize: 16),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(color: Colors.grey, fontSize: 16),
          prefixIcon: Icon(icon, color: const Color(0xFF4DD0E1)),
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                    _isPasswordVisible ? Icons.visibility : Icons.visibility_off,
                    color: Colors.grey,
                  ),
                  onPressed: () {
                    setState(() {
                      _isPasswordVisible = !_isPasswordVisible;
                    });
                  },
                )
              : null,
          fillColor: Colors.transparent,
          filled: true,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
        ),
      ),
    );
  }

  Widget _buildGradientButton({
    required String text,
    required VoidCallback onPressed,
    required bool isLoading,
  }) {
    return Container(
      width: double.infinity,
      height: 55,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: isLoading
            ? LinearGradient(colors: [Colors.grey.shade400, Colors.grey.shade500])
            : const LinearGradient(
                colors: [Color(0xFF4DD0E1), Color(0xFF00ACC1)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
      ),
      child: TextButton(
        onPressed: isLoading ? null : onPressed,
        style: TextButton.styleFrom(
          backgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          padding: EdgeInsets.zero,
        ),
        child: isLoading
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
              )
            : Text(
                text,
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
      ),
    );
  }

  Widget _buildSocialButton(String type) {
    return InkWell(
      onTap: () => print('$type login clicked'),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.grey.withOpacity(0.2), spreadRadius: 1, blurRadius: 8, offset: const Offset(0, 4)),
          ],
        ),
        child: Center(
          child: Image.network(
            type == 'google'
                ? 'https://img.icons8.com/color/48/000000/google-logo.png'
                : 'https://img.icons8.com/color/48/000000/facebook-new.png',
            height: 30,
            width: 30,
            errorBuilder: (_, __, ___) => Text(
              type == 'google' ? 'G' : 'F',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Colors.grey.shade700),
            ),
          ),
        ),
      ),
    );
  }

  Widget _roleChip(String role) {
    final selected = _selectedRole == role;
    return ChoiceChip(
      label: Text(role[0].toUpperCase() + role.substring(1)),
      selected: selected,
      onSelected: (val) {
        setState(() => _selectedRole = role);
      },
      selectedColor: const Color(0xFF00ACC1),
      backgroundColor: Colors.grey[100],
      labelStyle: TextStyle(
        color: selected ? Colors.white : Colors.black87,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FCFF),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = MediaQuery.of(context).size;
            final screenWidth = size.width;
            final screenHeight = size.height;
            final horizontalPadding = screenWidth * 0.06;

            return PrimaryScrollController(
              controller: _pageScrollController,
              child: ScrollConfiguration(
                behavior: const MaterialScrollBehavior().copyWith(
                  dragDevices: {
                    PointerDeviceKind.mouse,
                    PointerDeviceKind.touch,
                    PointerDeviceKind.stylus,
                    PointerDeviceKind.unknown,
                  },
                ),
                child: Scrollbar(
                  thumbVisibility: true,
                  interactive: true,
                  child: SingleChildScrollView(
                    primary: true,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 24),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 900),
                        child: _buildFullWidthFormCard(screenWidth, screenHeight),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFullWidthFormCard(double screenWidth, double screenHeight) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 28, offset: const Offset(0, 12)),
        ],
      ),
      child: _buildForm(screenWidth, screenHeight, true),
    );
  }

  Widget _buildForm(double screenWidth, double screenHeight, bool isDesktop) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Image.asset(
            'images/MediChain.jpg',
            height: (screenWidth * 0.3).clamp(0, 140),
            filterQuality: FilterQuality.high,
            isAntiAlias: true,
            fit: BoxFit.contain,
          ),
          SizedBox(height: (screenHeight * 0.06).clamp(0, 40)),
          const Text(
            'Log In',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 30),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Login as',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _roleChip('patient'),
              _roleChip('doctor'),
              _roleChip('staff'),
              // _roleChip('admin'),
            ],
          ),
          const SizedBox(height: 30),
          _buildInputField(
            icon: Icons.email_outlined,
            hintText: 'Email address',
            controller: _emailCtrl,
            isPassword: false,
            validator: (v) => v != null && v.contains('@') ? null : 'Enter a valid email',
          ),
          const SizedBox(height: 20),
          _buildInputField(
            icon: Icons.lock_outline,
            hintText: 'Password',
            controller: _passwordCtrl,
            isPassword: true,
            validator: (v) => v != null && v.length >= 6 ? null : 'Password too short',
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => print('Forgot Password clicked'),
              child: const Text(
                'Forgot Password?',
                style: TextStyle(color: Color(0xFF00ACC1), fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 30),
          _buildGradientButton(text: 'Sign In', onPressed: _submit, isLoading: _loading),
          SizedBox(height: (screenHeight * 0.05).clamp(0, 30)),
          const Row(
            children: [
              Expanded(child: Divider(color: Colors.grey)),
              Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Text('Or', style: TextStyle(color: Colors.grey))),
              Expanded(child: Divider(color: Colors.grey)),
            ],
          ),
          const SizedBox(height: 30),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _buildSocialButton('google'),
            const SizedBox(width: 30),
            _buildSocialButton('facebook'),
          ]),
          SizedBox(height: (screenHeight * 0.07).clamp(0, 40)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text("Don't Have an Account? ", style: TextStyle(color: Colors.black54)),
              InkWell(
                onTap: () => Navigator.of(context).pushReplacementNamed('/register'),
                child: const Text('Sign Up', style: TextStyle(color: Color(0xFF00ACC1), fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
