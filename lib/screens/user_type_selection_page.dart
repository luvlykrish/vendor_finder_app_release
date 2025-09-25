import 'package:flutter/material.dart';
import 'vendor_login_screen.dart'; // Import your login page
import '../models/user_type.dart';

class UserTypeSelectionPage extends StatelessWidget {
  const UserTypeSelectionPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Column(
        children: [
          // Top area with pattern and enlarged logo at top-left
          SizedBox(
            height: 200,
            width: double.infinity,
            child: Stack(
              children: [
                // Transaction pattern background
                Positioned.fill(
                  child: Opacity(
                    opacity: 0.15,
                    child: Image.asset(
                      'assets/images/transaction_pattern.jpg',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                // Logo at top-left
                Positioned(
                  top: 16,
                  left: 16,
                  child: Image.asset(
                    'assets/images/logo_lomoven2.png',
                    width: 156, // adjust as needed
                    height: 66, // adjust as needed
                  ),
                ),
              ],
            ),
          ),

          // Remove “Admin Login” label entirely

          // Selection panel
          Expanded(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  Text(
                    'Choose Your Role',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: const Color(0xFF2D3748),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Select how you want to use Lomoven',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 40),
                  Expanded(
                    child: Column(
                      children: [
                        _buildUserTypeCard(
                          context,
                          userType: UserType.customer,
                          title: 'Customer',
                          subtitle: 'Find mobile vendors & services',
                          icon: Icons.person_outline,
                          color: const Color(0xFF4299E1),
                        ),
                        const SizedBox(height: 15),
                        _buildUserTypeCard(
                          context,
                          userType: UserType.vendor,
                          title: 'Vendor',
                          subtitle: 'Manage your mobile business',
                          icon: Icons.store,
                          color: const Color(0xFF48BB78),
                        ),
                        const SizedBox(height: 15),
                        _buildUserTypeCard(
                          context,
                          userType: UserType.admin,
                          title: 'Admin',
                          subtitle: 'Platform administration',
                          icon: Icons.admin_panel_settings,
                          color: const Color(0xFFED8936),
                        ),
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

  // Reusable helper methods:
  Widget _buildUserTypeCard(
    BuildContext context, {
    required UserType userType,
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return GestureDetector(
      onTap: () => _navigateToLogin(context, userType),
      child: Container(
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
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
    );
  }

  void _navigateToLogin(BuildContext context, UserType userType) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            VendorLoginScreen(userType: userType), // Pass the user type
      ),
    );
  }
}
