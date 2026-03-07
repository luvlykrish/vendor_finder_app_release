import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'vendor_login_screen.dart';
import '../models/user_type.dart';
import 'package:animated_text_kit/animated_text_kit.dart';

class UserTypeSelectionPage extends StatelessWidget {
  const UserTypeSelectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFFFF9E5), // ✅ Light yellow background
      body: Column(
        children: [
          // Top background with pattern
          SizedBox(
            height: 200,
            width: double.infinity,
            child: Opacity(
              opacity: 0.15,
              child: Image.asset(
                'assets/images/Lomoven-Cart.png',
                fit: BoxFit.cover,
              ),
            ),
          ),

          // White rounded container
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Color(0xFFFFF9E5), // ✅ keep yellow background inside
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ✅ Logo in white/yellow area
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Image.asset(
                        'assets/images/logo_lomoven2.png',
                        width: 140,
                        height: 60,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  AnimatedTextKit(
                    animatedTexts: [
                      TypewriterAnimatedText(
                        'Your market, just a message away!',
                        textStyle: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.normal,
                        ),
                        speed: const Duration(milliseconds: 80),
                      ),
                    ],
                    totalRepeatCount: 1,
                    pause: const Duration(milliseconds: 500),
                  ),
                  const SizedBox(height: 20),

                  // ✅ Title & Subtitle Centered
                  Center(
                    child: Column(
                      children: [
                        Text(
                          'Choose Your Role',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            color: const Color(0xFF2D3748),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Select how you want to use Lomoven',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),

                  // ✅ Centered Role selection cards
                  Expanded(
                    child: Column(
                      children: [
                        _buildCenteredCard(
                          context,
                          userType: UserType.customer,
                          title: 'Customer',
                          subtitle: 'Find mobile vendors & services',
                          icon: Icons.person_outline,
                          color: const Color(0xFF4299E1),
                        ),
                        const SizedBox(height: 15),
                        _buildCenteredCard(
                          context,
                          userType: UserType.vendor,
                          title: 'Vendor',
                          subtitle: 'Manage your mobile business',
                          icon: Icons.store,
                          color: const Color(0xFF48BB78),
                        ),
                        if (!kReleaseMode) ...[
                          const SizedBox(height: 15),
                          _buildCenteredCard(
                            context,
                            userType: UserType.admin,
                            title: 'Admin',
                            subtitle: 'Platform administration',
                            icon: Icons.admin_panel_settings,
                            color: const Color(0xFFED8936),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ✅ Centered card with fixed width
  Widget _buildCenteredCard(
    BuildContext context, {
    required UserType userType,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Center(
      child: GestureDetector(
        onTap: () => _navigateToLogin(context, userType),
        child: Container(
          width: 320, // ✅ fixed width for centering
          height: 80,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: color.withOpacity(0.15), width: 2),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.15),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(15),
                    bottomLeft: Radius.circular(15),
                  ),
                ),
                child: Icon(icon, color: color, size: 35),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF2D3748),
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 15),
                child: Icon(Icons.arrow_forward_ios, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToLogin(BuildContext context, UserType userType) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VendorLoginScreen(userType: userType),
      ),
    );
  }
}
