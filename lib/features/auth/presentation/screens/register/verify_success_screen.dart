import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_lottie.dart';
import '../../cubit/register_cubit.dart';
import '../../widgets/form_button.dart';
import 'verify_id_screen.dart';

/// Registration step 2b (Ahmed's screen): the phone number was
/// confirmed; «التالي» continues to identity verification.
class VerifySuccessScreen extends StatelessWidget {
  const VerifySuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Center(
                child: AppLottie(
                  asset: AppLottieAssets.successConfirmation,
                  size: 170,
                  repeat: false,
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text(
                l10n.verifySuccessTitle,
                textAlign: TextAlign.center,
                style: context.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xxl),
              FormButton(
                buttonName: l10n.next,
                functionName: () {
                  final cubit = context.read<RegisterCubit>();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => BlocProvider.value(
                        value: cubit,
                        child: const VerifyIdScreen(),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
