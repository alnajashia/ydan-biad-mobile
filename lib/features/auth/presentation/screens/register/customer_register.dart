// lib/features/auth/presentation/register_screen.dart
import 'package:flutter/material.dart';
import 'package:mjr_prjct/core/core.dart';
import 'package:mjr_prjct/core/theme/app_spacing.dart';
import 'package:mjr_prjct/features/auth/presentation/screens/register/verify_screen.dart';
import 'package:mjr_prjct/features/auth/presentation/widgets/form_button.dart';

import '../../widgets/build_input.dart';
import '../../widgets/gender_option.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _gender; // 'ذكر' or 'أنثى'
  bool _agreeTerms = false;
  bool _showPassword = false;
  // Error message for each input, shown above it
  String? _nameError;
  String? _phoneError;
  String? _passwordError;
  String? _genderError;
  String? _termsError;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _validate() {
    setState(() {
      _nameError = _nameController.text.trim().isEmpty ? 'الاسم مطلوب' : null;
      _phoneError = _phoneController.text.trim().isEmpty ? 'الرقم مطلوب' : null;
      _passwordError = _passwordController.text.isEmpty
          ? 'كلمة المرور مطلوبة'
          : null;
      _genderError = _gender == null ? 'اختر الجنس' : null;
      _termsError = !_agreeTerms ? 'يجب الموافقة على الشروط' : null;
    });

    return _nameError == null &&
        _phoneError == null &&
        _passwordError == null &&
        _genderError == null &&
        _termsError == null;
  }

  void _createAccount() {
    if (!_validate()) return; // Stop here if anything is missing

    // TODO: call your AuthApi().register() here
    // with name, phone, password, and gender.
    print('Name: ${_nameController.text}');
    print('Phone: ${_phoneController.text}');
    print('Gender: $_gender');

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const VerifyScreen()),
    );
  }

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
                  borderRadius: AppRadius.borderMd,
                  border: Border.all(color: colors.outline),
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
                    Text(
                      'إنشاء حساب',
                      textAlign: TextAlign.center,
                      style: textStyles.headlineSmall,
                    ),
                    const SizedBox(height: 20),

                    BuildInput(
                      label: 'الاسم',
                      controller: _nameController,
                      errorText: _nameError,
                      onChanged: (_) {
                        if (_nameError != null) {
                          setState(() => _nameError = null);
                        }
                      },
                    ),
                    const SizedBox(height: 4),

                    BuildInput(
                      label: 'الرقم',
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      errorText: _phoneError,
                      onChanged: (_) {
                        if (_phoneError != null) {
                          setState(() => _phoneError = null);
                        }
                      },
                    ),
                    const SizedBox(height: 4),

                    BuildInput(
                      label: 'كلمة المرور',
                      controller: _passwordController,
                      obscureText: !_showPassword,
                      errorText: _passwordError,
                      onChanged: (_) {
                        if (_passwordError != null) {
                          setState(() => _passwordError = null);
                        }
                      },
                      suffixIcon: IconButton(
                        icon: Icon(
                          _showPassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() {
                            _showPassword = !_showPassword;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        GenderOption(
                          label: 'ذكر',
                          isSelected: _gender == 'ذكر',
                          onTap: () {
                            setState(() {
                              _gender = 'ذكر';
                              _genderError = null;
                            });
                          },
                        ),
                        const SizedBox(width: 32),
                        GenderOption(
                          label: 'أنثى',
                          isSelected: _gender == 'أنثى',
                          onTap: () {
                            setState(() {
                              _gender = 'أنثى';
                              _genderError = null;
                            });
                          },
                        ),
                      ],
                    ),
                    if (_genderError != null)
                      Text(
                        _genderError!,
                        textAlign: TextAlign.start,
                        style: TextStyle(color: colors.error, fontSize: 12),
                      ),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _agreeTerms,
                          activeColor: const Color(0xFFFF6B00),
                          onChanged: (value) {
                            setState(() {
                              _agreeTerms = value ?? false;
                              _termsError = null;
                            });
                          },
                        ),
                        RichText(
                          text: TextSpan(
                            style: textStyles.bodyLarge,
                            children: [
                              TextSpan(text: 'الموافقة على '),
                              TextSpan(
                                text: 'الشروط',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (_termsError != null)
                      Text(
                        _termsError!,
                        textAlign: TextAlign.start,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 12,
                        ),
                      ),

                    const SizedBox(height: 16),
                    FormButton(
                      buttonName: 'التالي',
                      functionName: _createAccount,
                    ),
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
