import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';

/// Sender edit while the shipment is still with him
/// (`awaiting_pickup`). The backend takes the full create payload
/// and reprices; parcels are carried over unchanged (shown as a
/// summary), everything else is editable here. Pops `true` after
/// a successful save so the details view refreshes.
class EditShipmentScreen extends StatefulWidget {
  const EditShipmentScreen({super.key, required this.shipment});

  final RemoteShipment shipment;

  @override
  State<EditShipmentScreen> createState() => _EditShipmentScreenState();
}

class _EditShipmentScreenState extends State<EditShipmentScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.shipment.recipientName);
  late final _phone = TextEditingController(
    text: widget.shipment.recipientPhone,
  );
  late final _altPhone = TextEditingController(
    text: widget.shipment.recipientAltPhone ?? '',
  );
  late final _person = TextEditingController(
    text: widget.shipment.pickupPerson ?? '',
  );
  late final _address = TextEditingController(
    text: widget.shipment.pickupAddress ?? '',
  );
  late final _note = TextEditingController(text: widget.shipment.notes ?? '');

  List<ReferenceBranch> _branches = const [];
  int? _branchId;
  late DateTime _date;
  late String _slot;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = widget.shipment;
    _branchId = s.receiverBranchId;
    _date =
        DateTime.tryParse(s.scheduleDate ?? '') ??
        DateTime.now().add(const Duration(days: 1));
    if (_date.isBefore(DateTime.now())) {
      _date = DateTime.now().add(const Duration(days: 1));
    }
    _slot = switch (s.scheduleSlot) {
      'morning' || 'afternoon' || 'evening' => s.scheduleSlot!,
      _ => 'morning',
    };
    _loadBranches();
  }

  Future<void> _loadBranches() async {
    if (!sl.isRegistered<CustomerApiService>()) return;
    final api = sl<CustomerApiService>();
    try {
      final branches = await api.getBranches();
      if (mounted) setState(() => _branches = branches);
    } catch (_) {
      final cached = await api.getCachedBranches();
      if (mounted) setState(() => _branches = cached);
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _altPhone, _person, _address, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  String get _dateLabel => DateFormat.yMMMMEEEEd(
    Localizations.localeOf(context).languageCode,
  ).format(_date);

  Future<void> _pickDate() async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: today.add(const Duration(days: 60)),
      builder: (context, child) =>
          MediaQuery.withClampedTextScaling(maxScaleFactor: 1.0, child: child!),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (!sl.isRegistered<CustomerApiService>()) return;
    final s = widget.shipment;
    final branchName = _branches
        .where((b) => b.id == _branchId)
        .map((b) => b.name)
        .firstOrNull;
    setState(() => _saving = true);
    try {
      await sl<CustomerApiService>().updateShipment(s.id, {
        'recipient_name': _name.text.trim(),
        'recipient_phone':
            AppValidators.normalizeYemeniPhone(_phone.text) ??
            _phone.text.trim(),
        if (_altPhone.text.trim().isNotEmpty)
          'recipient_alt_phone':
              AppValidators.normalizeYemeniPhone(_altPhone.text) ??
              _altPhone.text.trim(),
        if (_branchId != null) 'receiver_branch_id': _branchId,
        'pickup_branch': branchName ?? s.pickupBranchName ?? '',
        'pickup_method': s.pickupMethod ?? 'another_address',
        if (_person.text.trim().isNotEmpty)
          'pickup_person': _person.text.trim(),
        if (_address.text.trim().isNotEmpty)
          'pickup_address': _address.text.trim(),
        if (s.pickupAreaName != null) 'pickup_area_name': s.pickupAreaName,
        'pickup_date':
            '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
        'pickup_slot': _slot,
        if (_note.text.trim().isNotEmpty) 'pickup_note': _note.text.trim(),
        'parcels': s.parcels.isEmpty
            ? [
                {
                  'type': 'other',
                  'description': '',
                  'item_count': s.parcelsCount,
                  'weight': s.totalWeight > 0 ? s.totalWeight : 1.0,
                  'is_fragile': false,
                  'has_chemicals': false,
                },
              ]
            : [for (final p in s.parcels) p.toUpdateJson()],
      });
      if (!mounted) return;
      context.showSnackBar(context.l10n.shipmentUpdatedMsg);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) context.showSnackBar(mapExceptionToFailure(e).message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = widget.shipment;
    return Scaffold(
      appBar: AppBar(
        title: Text('${context.l10n.editShipmentTitle} — ${s.trackingNumber}'),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTextField(
                  label: context.l10n.revRecipient,
                  controller: _name,
                  prefixIcon: Icons.person_outline,
                  validator: AppValidators.fullName,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: context.l10n.phoneLabel,
                  controller: _phone,
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: AppValidators.yemeniPhone,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: context.l10n.altPhoneOptional,
                  controller: _altPhone,
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: AppSpacing.lg),
                DropdownButtonFormField<int>(
                  decoration: InputDecoration(
                    labelText: context.l10n.pickupBranch,
                  ),
                  initialValue: _branches.any((b) => b.id == _branchId)
                      ? _branchId
                      : null,
                  hint: Text(
                    s.receiverBranchName ?? context.l10n.choosePlaceholder,
                  ),
                  items: _branches
                      .map(
                        (b) =>
                            DropdownMenuItem(value: b.id, child: Text(b.name)),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _branchId = v),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: context.l10n.pickupPerson,
                  controller: _person,
                  prefixIcon: Icons.person_outline,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: context.l10n.pickupAddress,
                  controller: _address,
                  prefixIcon: Icons.location_on_outlined,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: context.l10n.pickupDate,
                  controller: TextEditingController(text: _dateLabel),
                  readOnly: true,
                  onTap: _pickDate,
                  suffixIcon: const Icon(Icons.calendar_month_outlined),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  context.l10n.pickupSlot,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.md,
                  children: [
                    for (final slot in const [
                      ('morning', 'صباحاً'),
                      ('afternoon', 'ظهراً'),
                      ('evening', 'مساءً'),
                    ])
                      ChoiceChip(
                        label: Text(slot.$2),
                        selected: _slot == slot.$1,
                        onSelected: (_) => setState(() => _slot = slot.$1),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: context.l10n.addOptional,
                  controller: _note,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  '${context.l10n.trackParcelsCount}: '
                  '${context.l10n.parcelsCountLabel(s.parcelsCount)} — '
                  '${context.l10n.totalWeight}: '
                  '${context.l10n.weightKg('${s.totalWeight}')}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppButton(
                  label: context.l10n.saveChangesAction,
                  isLoading: _saving,
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
