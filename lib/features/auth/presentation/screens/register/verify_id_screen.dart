import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../core/constants/app_enums.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/widgets/app_date_picker.dart';
import '../../cubit/register_cubit.dart';
import '../../widgets/auth_card.dart';
import '../../widgets/build_dropdown.dart';
import '../../widgets/build_image_field.dart';
import '../../widgets/build_input.dart';
import '../../widgets/form_button.dart';
import 'address_screen.dart';

/// Registration step 3 (Ahmed's screen): identity type, number,
/// expiry date and both identity photos — camera or gallery via
/// image_picker (already a dependency; no new packages added).
/// The expiry picker spans 2000–2100: the backend rule is
/// `required + date` with no future-date constraint (verified
/// against `RegisterRequest`), and an expiry date is naturally
/// in the future.
class VerifyIdScreen extends StatefulWidget {
  const VerifyIdScreen({super.key});

  @override
  State<VerifyIdScreen> createState() => _VerifyIdScreenState();
}

class _VerifyIdScreenState extends State<VerifyIdScreen> {
  IdentityType? _idType;
  late final _idNumber = TextEditingController(
    text: context.read<RegisterCubit>().state.data.identityNumber,
  );
  late final _date = TextEditingController(
    text: context.read<RegisterCubit>().state.data.identityExpiryDate ?? '',
  );

  String? _frontName;
  String? _backName;
  File? _frontFile;
  File? _backFile;

  String? _idTypeError;
  String? _idNumberError;
  String? _dateError;
  String? _frontError;
  String? _backError;

  @override
  void initState() {
    super.initState();
    final data = context.read<RegisterCubit>().state.data;
    _idType = data.identityType;
    if (data.identityFrontImagePath != null) {
      _frontFile = File(data.identityFrontImagePath!);
      _frontName = data.identityFrontImagePath!.split('/').last;
    }
    if (data.identityBackImagePath != null) {
      _backFile = File(data.identityBackImagePath!);
      _backName = data.identityBackImagePath!.split('/').last;
    }
  }

  @override
  void dispose() {
    _idNumber.dispose();
    _date.dispose();
    super.dispose();
  }

  bool _picking = false;

  Future<void> _pickDate() async {
    if (_picking) return;
    _picking = true;
    try {
      await _pickDateInner();
    } finally {
      _picking = false;
    }
  }

  Future<void> _pickDateInner() async {
    final picked = await showAppDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: context.l10n.identityExpiryLabel,
    );
    if (picked == null) return;
    setState(() {
      _date.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      _dateError = null;
    });
  }

  Future<void> _pickImage(bool isFront) async {
    if (_picking) return;
    _picking = true;
    try {
      await _pickImageInner(isFront);
    } finally {
      _picking = false;
    }
  }

  Future<void> _pickImageInner(bool isFront) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.photoSourceTitle,
                textAlign: TextAlign.center,
                style: context.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _sourceOption(
                context,
                icon: Icons.camera_alt_outlined,
                label: context.l10n.photoCamera,
                source: ImageSource.camera,
              ),
              const SizedBox(height: AppSpacing.md),
              _sourceOption(
                context,
                icon: Icons.photo_library_outlined,
                label: context.l10n.photoGallery,
                source: ImageSource.gallery,
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    // Compress at pick time: modern phone photos exceed the
    // backend's 5 MB identity limit and used to fail registration
    // with an opaque server error.
    final photo = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (photo == null) return;
    setState(() {
      if (isFront) {
        _frontFile = File(photo.path);
        _frontName = photo.name;
        _frontError = null;
      } else {
        _backFile = File(photo.path);
        _backName = photo.name;
        _backError = null;
      }
    });
  }

  Widget _sourceOption(
    BuildContext context, {
    required IconData icon,
    required String label,
    required ImageSource source,
  }) {
    return Material(
      color: AppColors.primaryTint(context.theme.brightness),
      borderRadius: AppRadius.borderLg,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).pop(source),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.lg,
          ),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 26),
              const SizedBox(width: AppSpacing.md),
              Text(
                label,
                style: context.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _removeImage(bool isFront) => setState(() {
    if (isFront) {
      _frontFile = null;
      _frontName = null;
    } else {
      _backFile = null;
      _backName = null;
    }
  });

  bool _validate() {
    final l10n = context.l10n;
    setState(() {
      _idTypeError = _idType == null ? l10n.identityTypeRequired : null;
      _idNumberError = _idNumber.text.trim().isEmpty
          ? l10n.identityNumberRequired
          : null;
      _dateError = _date.text.trim().isEmpty
          ? l10n.identityExpiryRequired
          : null;
      _frontError = _frontFile == null ? l10n.identityFrontRequired : null;
      _backError = _backFile == null ? l10n.identityBackRequired : null;
    });
    return _idTypeError == null &&
        _idNumberError == null &&
        _dateError == null &&
        _frontError == null &&
        _backError == null;
  }

  bool get _filled =>
      _idType != null &&
      _idNumber.text.trim().isNotEmpty &&
      _date.text.trim().isNotEmpty &&
      _frontFile != null &&
      _backFile != null;

  void _next() {
    if (!_validate()) return;
    final cubit = context.read<RegisterCubit>();
    cubit.update(
      cubit.state.data.copyWith(
        identityType: _idType,
        identityNumber: _idNumber.text.trim(),
        identityExpiryDate: _date.text.trim(),
        identityFrontImagePath: _frontFile!.path,
        identityBackImagePath: _backFile!.path,
      ),
    );
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            BlocProvider.value(value: cubit, child: const AddressScreen()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typeLabels = {
      IdentityType.nationalId: l10n.identityNationalId,
      IdentityType.passport: l10n.identityPassport,
    };
    return AuthCard(
      title: l10n.identityTitle,
      children: [
        BuildDropdown(
          label: l10n.identityTypeLabel,
          hintText: l10n.choosePlaceholder,
          items: typeLabels.values.toList(),
          value: _idType == null ? null : typeLabels[_idType],
          errorText: _idTypeError,
          onChanged: (value) => setState(() {
            _idType = typeLabels.entries
                .where((e) => e.value == value)
                .firstOrNull
                ?.key;
            _idTypeError = null;
          }),
        ),
        const SizedBox(height: AppSpacing.md),
        BuildInput(
          label: l10n.identityNumberLabel,
          controller: _idNumber,
          keyboardType: TextInputType.number,
          errorText: _idNumberError,
          onChanged: (_) => setState(() => _idNumberError = null),
        ),
        const SizedBox(height: AppSpacing.md),
        BuildInput(
          label: l10n.identityExpiryLabel,
          controller: _date,
          readOnly: true,
          onTap: _pickDate,
          suffixIcon: const Icon(
            Icons.calendar_month_outlined,
            color: AppColors.primary,
          ),
          errorText: _dateError,
        ),
        const SizedBox(height: AppSpacing.md),
        BuildImageField(
          label: l10n.identityFrontLabel,
          fileName: _frontName,
          file: _frontFile,
          errorText: _frontError,
          onTap: () => _pickImage(true),
          onRemove: () => _removeImage(true),
        ),
        const SizedBox(height: AppSpacing.md),
        BuildImageField(
          label: l10n.identityBackLabel,
          fileName: _backName,
          file: _backFile,
          errorText: _backError,
          onTap: () => _pickImage(false),
          onRemove: () => _removeImage(false),
        ),
        const SizedBox(height: AppSpacing.xl),
        FormButton(buttonName: l10n.next, functionName: _filled ? _next : null),
      ],
    );
  }
}
