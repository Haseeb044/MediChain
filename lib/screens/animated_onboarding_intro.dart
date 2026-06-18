import 'dart:ui';
import 'package:flutter/material.dart';

class AnimatedOnboardingIntro extends StatefulWidget {
  const AnimatedOnboardingIntro({super.key});

  @override
  State<AnimatedOnboardingIntro> createState() => _AnimatedOnboardingIntroState();
}

class _AnimatedOnboardingIntroState extends State<AnimatedOnboardingIntro> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    _scale = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDesktop = size.width >= 980;
    final horizontalPadding = isDesktop ? 48.0 : 24.0;

    return Scaffold(
      backgroundColor: const Color(0xFF0B2B34),
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0B2B34), Color(0xFF0E6B7F)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                top: -60,
                left: -40,
                child: _glowCircle(180, const Color(0xFF4DD0E1)),
              ),
              Positioned(
                bottom: -80,
                right: -40,
                child: _glowCircle(220, const Color(0xFFB2EBF2)),
              ),
              Align(
                alignment: Alignment.center,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 920),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _controller,
                          builder: (context, _) {
                            return Opacity(
                              opacity: _fade.value,
                              child: Transform.scale(
                                scale: 0.75 + 0.25 * _scale.value,
                                child: Container(
                                  width: 120,
                                  height: 120,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFF4DD0E1), Color(0xFF00ACC1)],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.2),
                                        blurRadius: 20,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.local_hospital,
                                    size: 58,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                        _buildPill('AI-Powered Care Hub'),
                        const SizedBox(height: 14),
                        const Text(
                          'Welcome to MediChain',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 36,
                            height: 1.15,
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Merriweather',
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Coordinate care, appointments, and records in one serene space.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70, height: 1.6, fontSize: 16),
                        ),
                        const SizedBox(height: 28),
                        _glassPanel(
                          child: Column(
                            children: [
                              _featureLine('Smart intake with AI triage cues'),
                              _featureLine('Clear handoffs for staff and clinicians'),
                              _featureLine('Real-time insights for every shift'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 32),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 360),
                          child: _buildNextButton(context, size),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Secure. Fast. Built for calm clinical flow.',
                          style: TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _glowCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(0.18),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.22),
            blurRadius: 50,
            spreadRadius: 8,
          ),
        ],
      ),
    );
  }

  Widget _glassPanel({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: child,
        ),
      ),
    );
  }

  Widget _buildPill(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withOpacity(0.18)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white70,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _featureLine(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome, color: Color(0xFF4DD0E1), size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextButton(BuildContext context, Size size) {
    return Container(
      width: double.infinity,
      height: (size.height * 0.065).clamp(0, 55),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: const LinearGradient(
          colors: [Color(0xFF4DD0E1), Color(0xFF00ACC1)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      child: TextButton(
        onPressed: () {
          Navigator.of(context).pushReplacementNamed('/onboarding');
        },
        style: TextButton.styleFrom(
          backgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          padding: EdgeInsets.zero,
        ),
        child: const Text(
          'Next',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
