import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth/login_screen.dart';
import 'dashboard/main_navigation.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();

    // Animation controller for continuous rotation
    _controller = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat();

    _navigateToLogin();
  }

  void _navigateToLogin() {
    Timer(const Duration(seconds: 5), () {
      if (mounted) {
        // Check if user is already logged in
        User? currentUser = FirebaseAuth.instance.currentUser;

        if (currentUser != null) {
          // User is logged in, go to main navigation
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const MainNavigation()),
          );
        } else {
          // User is not logged in, go to login screen
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0a1128), Color(0xFF001f54), Color(0xFF034078)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animated orbit system
              SizedBox(
                width: 300,
                height: 300,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Earth with background image (stationary)
                    ClipOval(
                      child: Image.asset(
                        'assets/images/earth.jpg',
                        width: 120,
                        height: 120,
                        fit: BoxFit.cover,
                      ),
                    ),

                    // Orbiting plane and package
                    AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) {
                        final angle = _controller.value * 2 * pi;
                        final radius = 110.0;

                        // Calculate position on orbit
                        final x = radius * cos(angle);
                        final y = radius * sin(angle);

                        return Transform.translate(
                          offset: Offset(x, y),
                          child: Transform.rotate(
                            angle: angle + pi / 2,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Package (behind plane)
                                Image.asset(
                                  'assets/images/package.png',
                                  width: 30,
                                  height: 30,
                                ),
                                const SizedBox(width: 4),
                                // Connecting line (towing rope)
                                Container(
                                  width: 20,
                                  height: 2,
                                  color: Colors.blue.withOpacity(0.5),
                                ),
                                const SizedBox(width: 4),
                                // Plane (in front)
                                Image.asset(
                                  'assets/images/plane.png',
                                  width: 40,
                                  height: 40,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // App Name
              const Text(
                'ShipEase',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Smart International Shipping',
                style: TextStyle(fontSize: 16, color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
