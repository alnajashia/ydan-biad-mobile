import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../cubit/register_cubit.dart';
import '../../widgets/auth_card.dart';
import '../../widgets/build_input.dart';
import '../../widgets/form_button.dart';
import 'verify_success_screen.dart';

/// Registration step 2 (Ahmed's screen): the phone verification
/// code. NOTE: the backend has no OTP endpoint yet, so — exactly
/// like the rest of his design — the code is accepted locally
/// for now; when the backend grows an OTP endpoint this screen
/// is the only place that changes.
class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key});

  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  final _code = TextEditingController();
  String? _codeError;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _confirmCode() {
    if (_code.text.trim().isEmpty) {
      setState(() => _codeError = context.l10n.codeRequired);
      return;
    }
    final cubit = context.read<RegisterCubit>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: const VerifySuccessScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AuthCard(
      title: l10n.verifyTitle,
      children: [
        BuildInput(
          label: l10n.verifyCodeLabel,
          controller: _code,
          keyboardType: TextInputType.number,
          errorText: _codeError,
          onChanged: (_) {
            if (_codeError != null) setState(() => _codeError = null);
          },
        ),
        const SizedBox(height: AppSpacing.xl),
        FormButton(buttonName: l10n.confirm, functionName: _confirmCode),
      ],
    );
  }
}
