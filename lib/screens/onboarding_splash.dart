import 'package:flutter/material.dart';
import 'onboarding_manager.dart';

class OnboardingSplash extends StatelessWidget {
  final String userType; // "vendor" or "customer"
  const OnboardingSplash({super.key, required this.userType});

  @override
  Widget build(BuildContext context) {
    final hints = userType == "vendor"
        ? [
            "✅ Set your availability status",
            "✅ maintain your whatsapp business catalogue",
            "📍 Check-in to share your location",
            "🛒 Accept customer orders instantly on whatsapp",
          ]
        : [
            "🔎 Find nearby local vendors easily",
            "📏 See distance & availability",
            "💬 Order directly via WhatsApp",
          ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lightbulb, size: 90, color: Colors.orange),
              const SizedBox(height: 20),
              Text(
                userType == "vendor" ? "Welcome Vendor!" : "Welcome Customer!",
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              ...hints.map(
                (hint) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(hint, style: const TextStyle(fontSize: 16)),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () async {
                  await OnboardingManager.setOnboardingSeen();
                  Navigator.of(context).pop(); // ✅ return to home
                },
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: Colors.orange,
                ),
                child: const Text("Got it!"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
