import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../presentation/design_system_preview_page.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../shipment_history/presentation/screens/shipments_history_screen.dart';
import '../../../tracking/presentation/screens/shipment_tracking_screen.dart';
import '../../../shipment_lifecycle/presentation/screens/shipment_delivered_screen.dart';
import '../../../shipment_lifecycle/presentation/screens/shipment_wizard_screen.dart';
import '../../../shipment_lifecycle/presentation/screens/verify_receipt_screen.dart';
import '../cubit/register_cubit.dart';
import '../cubit/register_state.dart';
import '../widgets/gender_selector.dart';
import '../widgets/terms_row.dart';

/// «إنشاء حساب» — built exactly from the approved design on top of
/// the core theme: one white card, three fields, gender checkboxes,
/// terms consent, and the solid orange submit button.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit(BuildContext context) {
    final formValid = _formKey.currentState?.validate() ?? false;
    final cubit = context.read<RegisterCubit>();
    final data = cubit.validateSelections(
      fullName: _nameController.text.trim(),
      normalizedPhone:
          AppValidators.normalizeYemeniPhone(_phoneController.text) ?? '',
      password: _passwordController.text,
    );
    if (!formValid || data == null) return;
    // The form is fully valid. Submission to POST /register happens
    // once the identity step (type, number, images, expiry) joins
    // this flow — the backend requires those fields too.
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('البيانات صحيحة وجاهزة للإرسال')),
      );
  }

  void _showTerms(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('الشروط والأحكام'),
        content: const Text(
          'نص الشروط والأحكام يُعرض هنا كما تعتمده إدارة التطبيق.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocProvider(
      create: (_) => RegisterCubit(),
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.page),
              child: Card(
                shape: const RoundedRectangleBorder(
                  borderRadius: AppRadius.borderXxl,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xxl,
                    vertical: AppSpacing.xxxl,
                  ),
                  child: BlocBuilder<RegisterCubit, RegisterState>(
                    builder: (context, state) {
                      final cubit = context.read<RegisterCubit>();
                      return Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              decoration: const BoxDecoration(
                                color: AppColors.primaryLight,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.person_add_alt_1,
                                color: AppColors.primary,
                                size: 28,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              'إنشاء حساب',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineMedium,
                            ),
                            const SizedBox(height: AppSpacing.xxxl),
                            AppTextField(
                              label: 'الاسم',
                              controller: _nameController,
                              validator: AppValidators.fullName,
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppTextField(
                              label: 'الرقم',
                              controller: _phoneController,
                              hint: '7XX XXX XXX',
                              keyboardType: TextInputType.phone,
                              validator: AppValidators.yemeniPhone,
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            AppTextField(
                              label: 'كلمة المرور',
                              controller: _passwordController,
                              obscureText: state.obscurePassword,
                              validator: AppValidators.password,
                              textInputAction: TextInputAction.done,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  state.obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                                onPressed: cubit.togglePasswordVisibility,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            GenderSelector(
                              selected: state.gender,
                              onChanged: cubit.selectGender,
                              errorText: state.genderError,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            TermsRow(
                              accepted: state.termsAccepted,
                              onChanged: cubit.setTermsAccepted,
                              errorText: state.termsError,
                              onTermsTap: () => _showTerms(context),
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                            AppButton(
                              label: 'إنشاء حساب',
                              isLoading: state.isSubmitting,
                              onPressed: () => _submit(context),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const DesignSystemPreviewPage(),
                                ),
                              ),
                              child: const Text('معاينة نظام التصميم'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const ShipmentWizardScreen(),
                                ),
                              ),
                              child: const Text('طلب شحنة جديدة'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const VerifyReceiptScreen(),
                                ),
                              ),
                              child: const Text('تأكيد الاستلام'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const ShipmentDeliveredScreen(),
                                ),
                              ),
                              child: const Text('تسليم الشحنة'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const NotificationsScreen(),
                                ),
                              ),
                              child: const Text('الإشعارات'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const ShipmentsHistoryScreen(),
                                ),
                              ),
                              child: const Text('سجل الشحنات'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const ShipmentTrackingScreen(),
                                ),
                              ),
                              child: const Text('تتبع الشحنة'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
