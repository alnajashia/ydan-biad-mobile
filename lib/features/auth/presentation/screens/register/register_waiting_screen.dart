import 'package:flutter/material.dart';

class RegisterWaitingScreen extends StatelessWidget {
  const RegisterWaitingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textStyles = theme.textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: Center(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: colors.shadow.withValues(alpha: 0.08),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 100),
                    Text(
                      'حسابك قيد المراجعة',
                      textAlign: TextAlign.center,
                      style: textStyles.headlineSmall,
                    ),
                    Text(
                      'وسيتم تأكيده من قبل مدير',
                      textAlign: TextAlign.center,
                      style: textStyles.headlineSmall,
                    ),
                    Text(
                      'النظام',
                      textAlign: TextAlign.center,
                      style: textStyles.headlineSmall,
                    ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
