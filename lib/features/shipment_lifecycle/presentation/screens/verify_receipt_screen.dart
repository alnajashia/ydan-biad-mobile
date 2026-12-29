import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/otp_code_field.dart';
import '../../domain/entities/shipment_outcome.dart';
import 'shipment_received_screen.dart';

/// «تأكيد الاستلام» — يتحقق من رمز الاستلام عبر
/// `POST /api/customer/shipments/{id}/verify-receipt`, with the
/// shared square-box code entry. Shipment codes never expire
/// by time (valid until used once), so there is no countdown
/// or resend here.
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
  final _code = TextEditingController();
  bool _submitting = false;
  String? _codeError;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_submitting) return;
    if (_code.text.trim().length != 6) {
      setState(() => _codeError = context.l10n.verifyCodeShort);
      return;
    }
    setState(() {
      _submitting = true;
      _codeError = null;
    });
    try {
      var resultOutcome = widget.outcome;
      final shipmentId = widget.outcome.shipmentId;
      if (shipmentId != null && sl.isRegistered<CustomerApiService>()) {
        resultOutcome = await sl<CustomerApiService>().verifyReceipt(
          shipmentId: shipmentId,
          code: _code.text.trim(),
        );
      }
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ShipmentReceivedScreen(outcome: resultOutcome),
        ),
      );
    } catch (_) {
      if (mounted) {
        context.showSnackBar('رمز التحقق غير صحيح أو منتهي الصلاحية.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeader(title: context.l10n.verifyReceiptTitle),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.xxxl,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OtpHeader(
                title: context.l10n.verifyCodeLabel,
                message: context.l10n.otpEnterShipmentCode,
              ),
              const SizedBox(height: AppSpacing.xxxl),
              OtpCodeField(
                controller: _code,
                length: 6,
                autofocus: true,
                enabled: !_submitting,
                errorText: _codeError,
                onChanged: (_) => setState(() => _codeError = null),
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppButton(
                label: context.l10n.confirm,
                height: 56,
                onPressed: (_submitting || _code.text.trim().length != 6)
                    ? null
                    : _confirm,
                isLoading: _submitting,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
