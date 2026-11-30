
import 'package:flutter/material.dart';

import '../config/app_colors.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  late Animation<double> _logoFade;
  late Animation<double> _logoScale;

  late Animation<double> _nameFade;
  late Animation<Offset> _nameSlide;

  late Animation<double> _taglineFade;
  late Animation<double> _loadingFade;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    // Logo fade in
    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.0,
        0.45,
        curve: Curves.easeIn,
      ),
    );

    // Logo zoom in
    _logoScale = Tween<double>(
      begin: 0.75,
      end: 1.0,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.0,
          0.55,
          curve: Curves.easeOutBack,
        ),
      ),
    );

    // Nama MENKO fade in
    _nameFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.3,
        0.7,
        curve: Curves.easeIn,
      ),
    );

    // Nama MENKO slide ke atas
    _nameSlide = Tween<Offset>(
      begin: const Offset(0, 0.35),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0.3,
          0.7,
          curve: Curves.easeOutCubic,
        ),
      ),
    );

    // Tagline muncul
    _taglineFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.5,
        0.8,
        curve: Curves.easeIn,
      ),
    );

    // Loading muncul belakangan
    _loadingFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(
        0.7,
        1.0,
        curve: Curves.easeIn,
      ),
    );

    _startAnimation();
  }

  // Menjalankan animasi dan pindah ke login
  Future<void> _startAnimation() async {
    await _controller.forward();

    // Jeda sebentar setelah animasi selesai
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 600;

            final mascotSize = isDesktop ? 240.0 : 200.0;
            final nameWidth = isDesktop ? 300.0 : 250.0;
            final nameHeight = isDesktop ? 90.0 : 75.0;

            return Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Logo animation
                    FadeTransition(
                      opacity: _logoFade,
                      child: ScaleTransition(
                        scale: _logoScale,
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: mascotSize,
                          height: mascotSize,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),

                    // MENKO name animation
                    Transform.translate(
                      offset: const Offset(0, -60),
                      child: FadeTransition(
                        opacity: _nameFade,
                        child: SlideTransition(
                          position: _nameSlide,
                          child: Image.asset(
                            'assets/images/nama.png',
                            width: nameWidth,
                            height: nameHeight,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),

                    // Tagline animation
                    Transform.translate(
                      offset: const Offset(0, -48),
                      child: FadeTransition(
                        opacity: _taglineFade,
                        child: Text(
                          'A Bowl Full of Happiness',
                          style: TextStyle(
                            fontSize: isDesktop ? 15 : 13,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Loading animation
                    FadeTransition(
                      opacity: _loadingFade,
                      child: const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
