// AI-assisted: Google Antigravity (Gemini), see AI Log #4
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'login_screen.dart';

/// Luxury fintech-inspired onboarding screen with a matte-charcoal to smoky-grey
/// to soft off-white vertical gradient, ShaderMask hero blend, frosted glass
/// feature pills, two-tone editorial copy, and a spring-bounce pill CTA.
class CardOnboardingScreen extends StatelessWidget {
  final Widget? hero;
  final VoidCallback? onContinue;

  const CardOnboardingScreen({
    super.key,
    this.hero,
    this.onContinue,
  });

  void _navigateToLogin(BuildContext context) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final handleContinue = onContinue ?? () => _navigateToLogin(context);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0.0, 0.42, 0.58, 0.78, 1.0],
            colors: [
              Color(0xFF121212),
              Color(0xFF121212),
              Color(0xFF5E5E5E),
              Color(0xFFF2F2F2),
              Color(0xFFF2F2F2),
            ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Centered Hero with bottom ShaderMask fade
                Expanded(
                  child: Center(
                    child: ShaderMask(
                      shaderCallback: (Rect bounds) {
                        return const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.0, 0.68, 1.0],
                          colors: [
                            Colors.white,
                            Colors.white,
                            Colors.transparent,
                          ],
                        ).createShader(bounds);
                      },
                      blendMode: BlendMode.dstIn,
                      child: hero ?? const _DefaultTransitHero(),
                    ),
                  ),
                ),

                // Frosted Glass Feature Pills
                const Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.start,
                  children: [
                    _FrostedFeaturePill(
                      icon: Icons.gps_fixed_rounded,
                      label: 'Live Road GPS',
                    ),
                    _FrostedFeaturePill(
                      icon: Icons.groups_rounded,
                      label: 'CrowdSync Alerts',
                    ),
                    _FrostedFeaturePill(
                      icon: Icons.schedule_rounded,
                      label: 'Smart Schedules',
                    ),
                    _FrostedFeaturePill(
                      icon: Icons.eco_outlined,
                      label: 'SDG 11 Mobility',
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // Two-Tone Editorial Copy
                Text(
                  'Get on board with myTransport',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF555555),
                  ),
                ),
                const SizedBox(height: 8),
                RichText(
                  text: TextSpan(
                    style: GoogleFonts.inter(
                      fontSize: 22,
                      height: 1.35,
                      letterSpacing: -0.3,
                    ),
                    children: const [
                      TextSpan(
                        text: 'Track UMT & Kuala Terengganu buses in real time.',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111111),
                        ),
                      ),
                      TextSpan(
                        text:
                            ' Check arrival times, live capacity, and route delays before you step out.',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF555555),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 26),

                // Bottom solid pill CTA (#141414, 56px, 0.97x spring bounce + haptics)
                _BouncePillCta(
                  label: 'Get Started',
                  onPressed: handleContinue,
                ),

                const SizedBox(height: 14),

                // Fine-print legal text with bold 'Privacy Notice'
                Text.rich(
                  TextSpan(
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      height: 1.4,
                      color: const Color(0xFF6B6B6B),
                    ),
                    children: const [
                      TextSpan(
                        text: 'By continuing, you acknowledge our ',
                      ),
                      TextSpan(
                        text: 'Privacy Notice',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF141414),
                        ),
                      ),
                      TextSpan(
                        text: ' and prototype transit data terms.',
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DefaultTransitHero extends StatelessWidget {
  const _DefaultTransitHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 210,
      height: 210,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(44),
        color: Colors.white.withValues(alpha: 0.06),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 1.2,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Image.asset(
          'assets/images/app_icon.png',
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class _FrostedFeaturePill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FrostedFeaturePill({
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(999);
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.28),
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: 0.14),
                  Colors.black.withValues(alpha: 0.28),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BouncePillCta extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;

  const _BouncePillCta({
    required this.label,
    required this.onPressed,
  });

  @override
  State<_BouncePillCta> createState() => _BouncePillCtaState();
}

class _BouncePillCtaState extends State<_BouncePillCta> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.lightImpact();
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutBack,
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            color: const Color(0xFF141414),
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
