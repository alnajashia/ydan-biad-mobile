import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/shipment_outcome.dart';
import 'shipment_received_screen.dart';

/// «تأكيد الاستلام» — the courier enters the verification code that
/// came from the customer; a valid code opens the received-success
/// screen. (No verification endpoint exists in the backend yet, so
/// any well-formed code is accepted locally.)
class VerifyReceiptScreen extends StatefulWidget {
  const VerifyReceiptScreen({
    super.key,
    this.outcome = const ShipmentOutcome(),
  });

  final ShipmentOutcome outcome;

  @override
  State<VerifyReceiptScreen> createState() => _VerifyReceiptScreenState();
}

class _VerifyReceiptScreenState extends State<VerifyReceiptScreen> {
  final _formKey = GlobalKey<FormState>();
  final _code = TextEditingController();

  /// The code is hidden by default; the eye toggles visibility.
  bool _obscure = true;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _confirm() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ShipmentReceivedScreen(outcome: widget.outcome),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.verifyReceiptTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xxxl,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l10n.verifyCodeLabel,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xxxl),
                AppTextField(
                  label: context.l10n.verifyEnterCode,
                  controller: _code,
                  hint: '••••••',
                  keyboardType: TextInputType.number,
                  obscureText: _obscure,
                  prefixIcon: Icons.lock_outline,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                    tooltip: _obscure
                        ? context.l10n.showCode
                        : context.l10n.hideCode,
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: (v) {
                    final required = AppValidators.required(
                      v,
                      field: context.l10n.verifyCodeLabel,
                    );
                    if (required != null) return required;
                    if (v!.trim().length < 4) {
                      return context.l10n.verifyCodeShort;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppButton(label: context.l10n.confirm, onPressed: _confirm),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
