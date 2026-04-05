import 'dart:math';
import 'package:flutter/material.dart';

class LoadingOverlay extends StatefulWidget {
  final String message;

  const LoadingOverlay({super.key, this.message = 'Loading...'});

  @override
  State<LoadingOverlay> createState() => _LoadingOverlayState();
}

class _LoadingOverlayState extends State<LoadingOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.7),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Animated orbit system
            SizedBox(
              width: 200,
              height: 200,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Earth with background image (stationary)
                  ClipOval(
                    child: Image.asset(
                      'assets/images/earth.jpg',
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                    ),
                  ),

                  // Orbiting plane and package
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      final angle = _controller.value * 2 * pi;
                      final radius = 70.0;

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
                                width: 20,
                                height: 20,
                              ),
                              const SizedBox(width: 3),
                              // Connecting line (towing rope)
                              Container(
                                width: 15,
                                height: 2,
                                color: Colors.blue.withOpacity(0.5),
                              ),
                              const SizedBox(width: 3),
                              // Plane (in front)
                              Image.asset(
                                'assets/images/plane.png',
                                width: 25,
                                height: 25,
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

            const SizedBox(height: 30),

            // Loading message
            Text(
              widget.message,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Helper methods for showing/hiding the loading overlay
class LoadingHelper {
  static void show(BuildContext context, {String message = 'Loading...'}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => LoadingOverlay(message: message),
    );
  }

  static void hide(BuildContext context) {
    Navigator.of(context, rootNavigator: true).pop();
  }
}
