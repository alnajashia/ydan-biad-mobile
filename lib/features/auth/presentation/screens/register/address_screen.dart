// lib/features/auth/presentation/address_screen.dart
import 'package:flutter/material.dart';
import 'package:mjr_prjct/features/auth/presentation/screens/register/register_waiting_screen.dart';
import 'package:mjr_prjct/features/auth/presentation/widgets/form_button.dart';

import '../../widgets/build_dropdown.dart';
import '../../widgets/build_input.dart';

class AddressScreen extends StatefulWidget {
  const AddressScreen({super.key});

  @override
  State<AddressScreen> createState() => _AddressScreenState();
}

class _AddressScreenState extends State<AddressScreen> {
  String? _city;
  String? _district;
  final _addressController = TextEditingController();

  String? _cityError;
  String? _districtError;
  String? _addressError;

  // Example lists — change them to your real cities and districts.
  // The district list changes when the city changes.
  final Map<String, List<String>> _districtsByCity = {
    'صنعاء': ['بني الحارث', 'السبعين', 'معين', 'آزال'],
    'تعز': ['القاهرة', 'المظفر', 'صالة', 'التعزية'],
    'عدن': ['المنصورة', 'الشيخ عثمان', 'خور مكسر', 'كريتر'],
    'الحديدة': ['الحوك', 'الميناء', 'الحالي'],
    'إب': ['الظهار', 'المشنة', 'جبلة'],
  };

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  bool _validate() {
    setState(() {
      _cityError = _city == null ? 'اختر المدينة' : null;
      _districtError = _district == null ? 'اختر المديرية' : null;
      _addressError = _addressController.text.trim().isEmpty
          ? 'عنوان الاقامة الحالي مطلوب'
          : null;
    });
    return _cityError == null &&
        _districtError == null &&
        _addressError == null;
  }

  void _createAccount() {
    if (!_validate()) return;
    // TODO: send to API / go to next screen
    print('City: $_city');
    print('District: $_district');
    print('Address: ${_addressController.text}');

    Navigator.push(
      context,
      MaterialPageRoute(builder: ((context) => RegisterWaitingScreen())),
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
                    Text(
                      'العنوان',
                      textAlign: TextAlign.center,
                      style: textStyles.headlineSmall,
                    ),
                    const SizedBox(height: 24),

                    BuildDropdown(
                      label: 'المدينة',
                      hintText: 'اختر...',
                      items: _districtsByCity.keys.toList(),
                      value: _city,
                      errorText: _cityError,
                      onChanged: (value) {
                        setState(() {
                          _city = value;
                          _district = null; // Reset district for new city
                          _cityError = null;
                          _districtError = null;
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    BuildDropdown(
                      label: 'المديرية',
                      hintText: 'اختر مدينة أولًا',
                      items: _city == null ? [] : _districtsByCity[_city]!,
                      value: _district,
                      errorText: _districtError,
                      onChanged: (value) {
                        setState(() {
                          _district = value;
                          _districtError = null;
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    BuildInput(
                      label: 'عنوان الاقامة الحالي',
                      controller: _addressController,
                      errorText: _addressError,
                      onChanged: (_) {
                        if (_addressError != null) {
                          setState(() => _addressError = null);
                        }
                      },
                    ),
                    const SizedBox(height: 32),

                    FormButton(
                      buttonName: 'إنشاء الحساب',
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
