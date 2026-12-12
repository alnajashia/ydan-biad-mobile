import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../core/constants/app_enums.dart';
import '../../../../../core/extensions/context_extensions.dart';
import '../../../../../core/theme/app_spacing.dart';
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      // Same as the shipment date picker: the dialog's height is
      // Flutter's fixed size times the phone's text scale, so a
      // large system font strands OK/Cancel far below the calendar.
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.0,
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      _date.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      _dateError = null;
    });
  }

  Future<void> _pickImage(bool isFront) async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.photoSourceTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(context.l10n.photoCamera),
              onTap: () => Navigator.of(context).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(context.l10n.photoGallery),
              onTap: () => Navigator.of(context).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final photo = await ImagePicker().pickImage(source: source);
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
          onChanged: (_) {
            if (_idNumberError != null) {
              setState(() => _idNumberError = null);
            }
          },
        ),
        const SizedBox(height: AppSpacing.md),
        BuildInput(
          label: l10n.identityExpiryLabel,
          controller: _date,
          readOnly: true,
          onTap: _pickDate,
          suffixIcon: const Icon(Icons.calendar_today),
          errorText: _dateError,
        ),
        const SizedBox(height: AppSpacing.md),
        BuildImageField(
          label: l10n.identityFrontLabel,
          fileName: _frontName,
          errorText: _frontError,
          onTap: () => _pickImage(true),
        ),
        const SizedBox(height: AppSpacing.md),
        BuildImageField(
          label: l10n.identityBackLabel,
          fileName: _backName,
          errorText: _backError,
          onTap: () => _pickImage(false),
        ),
        const SizedBox(height: AppSpacing.xl),
        FormButton(buttonName: l10n.next, functionName: _next),
      ],
    );
  }
}
