import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mjr_prjct/features/auth/presentation/screens/register/address_screen.dart';
import 'package:mjr_prjct/features/auth/presentation/widgets/form_button.dart';

import '../../widgets/build_dropdown.dart';
import '../../widgets/build_image_field.dart';
import '../../widgets/build_input.dart';

class VerifyIdScreen extends StatefulWidget {
  const VerifyIdScreen({super.key});

  @override
  State<VerifyIdScreen> createState() => _VerifyIdScreenState();
}

class _VerifyIdScreenState extends State<VerifyIdScreen> {
  String? _idType;
  final _idNumberController = TextEditingController();
  final _dateController = TextEditingController();

  String? _frontImage;
  String? _backImage;
  File? _frontImageFile;
  File? _backImageFile;

  String? _idTypeError;
  String? _idNumberError;
  String? _dateError;
  String? _frontError;
  String? _backError;

  @override
  void dispose() {
    _idNumberController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  // 1. Date picker: tap the date field, choose a date.
  // The field is readOnly, so the keyboard never opens.
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _dateController.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      _dateError = null;
    });
  }

  // 2. Camera only: no gallery, only ImageSource.camera.
  Future<void> _pickImage(bool isFront) async {
    final photo = await ImagePicker().pickImage(source: ImageSource.camera);
    if (photo == null) return; // User closed the camera
    setState(() {
      if (isFront) {
        _frontImageFile = File(photo.path);
        _frontImage = photo.name;
        _frontError = null;
      } else {
        _backImageFile = File(photo.path);
        _backImage = photo.name;
        _backError = null;
      }
    });
  }

  bool _validate() {
    setState(() {
      _idTypeError = _idType == null ? 'اختر نوع الهوية' : null;
      _idNumberError = _idNumberController.text.trim().isEmpty
          ? 'رقم الهوية مطلوب'
          : null;
      _dateError = _dateController.text.trim().isEmpty
          ? 'تاريخ الانشاء مطلوب'
          : null;
      _frontError = _frontImage == null ? 'صورة البطاقة الأمامية مطلوبة' : null;
      _backError = _backImage == null ? 'صورة البطاقة الخلفية مطلوبة' : null;
    });
    return _idTypeError == null &&
        _idNumberError == null &&
        _dateError == null &&
        _frontError == null &&
        _backError == null;
  }

  void _next() {
    if (!_validate()) return;
    print('ID type: $_idType');
    print('ID number: ${_idNumberController.text}');
    print('Date: ${_dateController.text}');
    print('Front: ${_frontImageFile?.path}');
    print('Back: ${_backImageFile?.path}');

    Navigator.push(context, MaterialPageRoute(builder: (_) => AddressScreen()));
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
                      'التحقق من الهوية',
                      textAlign: TextAlign.center,
                      style: textStyles.headlineSmall,
                    ),

                    const SizedBox(height: 24),
                    BuildDropdown(
                      label: 'نوع الهوية',
                      items: const ['بطاقة شخصية', 'جواز سفر'],
                      value: _idType,
                      errorText: _idTypeError,
                      onChanged: (value) {
                        setState(() {
                          _idType = value;
                          _idTypeError = null;
                        });
                      },
                    ),

                    const SizedBox(height: 16),
                    BuildInput(
                      label: 'رقم الهوية',
                      controller: _idNumberController,
                      keyboardType: TextInputType.number,
                      errorText: _idNumberError,
                      onChanged: (_) {
                        if (_idNumberError != null) {
                          setState(() => _idNumberError = null);
                        }
                      },
                    ),

                    const SizedBox(height: 16),
                    BuildInput(
                      label: 'تاريخ الإنتهاء',
                      controller: _dateController,
                      readOnly: true,
                      onTap: _pickDate,
                      suffixIcon: const Icon(Icons.calendar_today),
                      errorText: _dateError,
                    ),

                    const SizedBox(height: 16),
                    BuildImageField(
                      label: 'صورة البطاقة الأمامية',
                      fileName: _frontImage,
                      errorText: _frontError,
                      onTap: () => _pickImage(true),
                    ),

                    const SizedBox(height: 16),
                    BuildImageField(
                      label: 'صورة البطاقة الخلفية',
                      fileName: _backImage,
                      errorText: _backError,
                      onTap: () => _pickImage(false),
                    ),

                    const SizedBox(height: 24),
                    FormButton(buttonName: 'التالي', functionName: _next),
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
