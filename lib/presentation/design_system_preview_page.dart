import 'package:flutter/material.dart';

import '../core/theme/app_spacing.dart';
import '../core/utils/app_validators.dart';
import '../core/widgets/app_button.dart';
import '../core/widgets/app_text_field.dart';
import '../core/widgets/step_progress_indicator.dart';

/// A living preview of the design system, reproducing the approved
/// «طلب شحنة جديدة» screen with the real core widgets and theme.
/// Feature screens replace this page as they are built.
class DesignSystemPreviewPage extends StatefulWidget {
  const DesignSystemPreviewPage({super.key});

  @override
  State<DesignSystemPreviewPage> createState() =>
      _DesignSystemPreviewPageState();
}

class _DesignSystemPreviewPageState extends State<DesignSystemPreviewPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController(text: 'محمد عبدالله عبدالمطلب');
  final _phoneController = TextEditingController();
  final _altPhoneController = TextEditingController();
  String _branch = 'فرع تعز - المدينة';
  int _step = 0;

  static const _steps = [
    'بيانات المستلم',
    'تفاصيل الشحنة',
    'الاستلام والموعد',
    'المراجعة',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _altPhoneController.dispose();
    super.dispose();
  }

  void _next() {
    if (_formKey.currentState?.validate() ?? false) {
      if (_step < _steps.length - 1) setState(() => _step++);
    }
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('طلب شحنة جديدة'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _back,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            AppSpacing.xxl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              StepProgressIndicator(steps: _steps, currentStep: _step),
              const SizedBox(height: AppSpacing.xxl),
              Card(
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.person_outline, size: 26),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'بيانات المستلم',
                              style: theme.textTheme.titleLarge,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        AppTextField(
                          label: 'الاسم الكامل',
                          controller: _nameController,
                          validator: AppValidators.fullName,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppTextField(
                          label: 'رقم الهاتف',
                          controller: _phoneController,
                          hint: '7XX XXX XXX',
                          keyboardType: TextInputType.phone,
                          prefixIcon: Icons.phone_in_talk_outlined,
                          validator: AppValidators.yemeniPhone,
                          textInputAction: TextInputAction.next,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        AppTextField(
                          label: 'رقم آخر',
                          controller: _altPhoneController,
                          hint: '7XX XXX XXX',
                          keyboardType: TextInputType.phone,
                          prefixIcon: Icons.phone_in_talk_outlined,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? null
                              : AppValidators.yemeniPhone(v),
                          textInputAction: TextInputAction.done,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text('فرع الاستلام', style: theme.textTheme.titleSmall),
                        const SizedBox(height: AppSpacing.sm),
                        DropdownButtonFormField<String>(
                          initialValue: _branch,
                          items: const [
                            DropdownMenuItem(
                              value: 'فرع تعز - المدينة',
                              child: Text('فرع تعز - المدينة'),
                            ),
                            DropdownMenuItem(
                              value: 'فرع صنعاء - حدة',
                              child: Text('فرع صنعاء - حدة'),
                            ),
                            DropdownMenuItem(
                              value: 'فرع عدن - المنصورة',
                              child: Text('فرع عدن - المنصورة'),
                            ),
                          ],
                          onChanged: (v) =>
                              setState(() => _branch = v ?? _branch),
                        ),
                        const SizedBox(height: AppSpacing.xxxl),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton(
                                label: 'التالي',
                                onPressed: _next,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(
                              child: AppButton.secondary(
                                label: 'رجوع',
                                onPressed: _step == 0 ? null : _back,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
