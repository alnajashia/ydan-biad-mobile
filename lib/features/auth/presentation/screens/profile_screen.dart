// lib/features/profile/presentation/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:mjr_prjct/features/auth/presentation/widgets/setting_row.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  // Future<void> _logout(BuildContext context) async {
  //   await AuthApi().logout(); // Deletes only the token
  //   if (!context.mounted) return;
  //   Navigator.pushReplacement(
  //     context,
  //     MaterialPageRoute(builder: (_) => const LoginScreen()),
  //   );
  // }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textStyles = theme.textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top bar: back arrow on the right, title in the middle
                // Row(
                //   children: [
                //     IconButton(
                //       icon: const Icon(Icons.chevron_left, size: 30),
                //       onPressed: () {
                //         Navigator.push(
                //           context,
                //           MaterialPageRoute(builder: (context) => HomeScreen()),
                //         );
                //       },
                //     ),
                //     Expanded(
                //       child: Text(
                //         'الملف الشخصي',
                //         textAlign: TextAlign.center,
                //         style: textStyles.headlineSmall,
                //       ),
                //     ),
                //     const SizedBox(width: 48),
                //   ],
                // ),
                Center(
                  child: Text(
                    'الملف الشخصي',
                    textAlign: TextAlign.center,
                    style: textStyles.headlineSmall,
                  ),
                ),
                const SizedBox(height: 16),

                // Avatar
                CircleAvatar(
                  radius: 48,
                  backgroundColor: Color(0xFFFFE8D6),
                  child: Text(
                    'م',
                    style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                      color: colors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                const Text(
                  'محمد ابن عبدالله',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),

                const Text(
                  '781628009',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 24),

                const Text(
                  'إعدادات الحساب',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                SettingsRow(
                  title: 'المعلومات الشخصية',
                  onTap: () {
                    // TODO: go to Personal Info screen
                  },
                ),
                const SizedBox(height: 12),

                SettingsRow(
                  title: 'العناوين المحفوظة',
                  onTap: () {
                    // TODO: go to Saved Addresses screen
                  },
                ),
                const SizedBox(height: 24),

                ElevatedButton(
                  // onPressed: () => _logout(context),
                  onPressed: () {},
                  child: const Text(
                    'تسجيل الخروج',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
