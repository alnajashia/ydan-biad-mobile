import 'package:flutter/material.dart';
import 'package:mjr_prjct/features/auth/presentation/screens/register/verify_success_screen.dart';
import 'package:mjr_prjct/features/auth/presentation/widgets/build_input.dart';
import 'package:mjr_prjct/features/auth/presentation/widgets/form_button.dart';

class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key});

  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  final TextEditingController _codeController = TextEditingController();
  String? _codeError;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  bool _validate() {
    setState(() {
      _codeError = _codeController.text.trim().isEmpty
          ? 'الرجاء إدخال كود التحقق'
          : null;
    });
    return _codeError == null;
  }

  void _confirmCode() {
    if (!_validate()) return;
    String code = _codeController.text.trim();
    print('Verification Code: $code');

    Navigator.push(
      context,
      MaterialPageRoute(builder: ((context) => VerifySuccessScreen())),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Center(
          child: Container(
            width: double.infinity,
            height: 318,
            margin: const EdgeInsets.symmetric(horizontal: 15),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Theme.of(context).colorScheme.shadow
                      .withValues(alpha: 0.08),
                  blurRadius: 12,
                  spreadRadius: 2,
                  offset: const Offset(0, 2),
                ),
              ],
            ),

            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // عنوان الصفحة
                Text(
                  'التحقق',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),

                const SizedBox(height: 32),
                BuildInput(
                  label: 'أدخل الكود المرسل للرقم',
                  controller: _codeController,
                  errorText: _codeError,
                  onChanged: (_) {
                    if (_codeError != null) {
                      setState(() => _codeError = null);
                    }
                  },
                ),

                const SizedBox(height: 30),
                FormButton(buttonName: 'تأكيد', functionName: _confirmCode),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
