import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/utils/arabic_count.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_date_picker.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/pickup_person_id_hint.dart';
import '../../../shipment_lifecycle/domain/entities/shipment_draft.dart'
    show sameDistrictDeliveryBranchMessage;
import '../../../shipment_lifecycle/presentation/screens/map_picker_screen.dart';
import '../../../shipment_lifecycle/presentation/widgets/home_delivery_prepaid_toggle.dart';
import '../../../shipment_lifecycle/presentation/widgets/pickup_widgets.dart';

/// Sender edit while the shipment is still with him
/// (`awaiting_pickup`). The backend takes the full create payload
/// and keeps sender branch / weight / price null pre-receipt;
/// parcels are carried over unchanged (shown as a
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

  // Snapshot of the values as opened: the save button stays
  // grey disabled until something actually changes.
  late final _initial = (
    name: _name.text,
    phone: _phone.text,
    altPhone: _altPhone.text,
    person: _person.text,
    address: _address.text,
    note: _note.text,
    branchId: widget.shipment.receiverBranchId,
    date: _date,
    prepaid: widget.shipment.homeDeliveryPrepaidBySender,
  );

  bool get _changed =>
      _name.text != _initial.name ||
      _phone.text != _initial.phone ||
      _altPhone.text != _initial.altPhone ||
      _person.text != _initial.person ||
      _address.text != _initial.address ||
      _note.text != _initial.note ||
      _branchId != _initial.branchId ||
      _prepaid != _initial.prepaid ||
      _date != _initial.date ||
      _pickupLatitude != widget.shipment.pickupLatitude ||
      _pickupLongitude != widget.shipment.pickupLongitude;

  // «فرع التسليم» mandatory (Ahmed, 2026-12-27): a legacy
  // shipment without one cannot be saved until the sender
  // chooses — choosing it is itself the change that enables save.
  /// Parcels as loaded for this edit (the detail fetch fills
  /// them when the list copy carried none). Saving is blocked
  /// while they are unknown: the backend replaces parcels
  /// wholesale on edit, so inventing one would destroy the
  /// real parcel rows.
  List<RemoteParcel> _parcels = const [];
  bool _parcelsLoaded = false;

  bool get _canSave =>
      _parcelsLoaded &&
      _parcels.isNotEmpty &&
      _changed &&
      _branchId != null &&
      !_selectedBranchBlocked &&
      _name.text.trim().isNotEmpty &&
      _phone.text.trim().isNotEmpty;

  /// Registered (saved-address / registration) district, loaded
  /// for shipments whose pickup district is not on the shipment
  /// itself (saved-address pickup, branch dropoff).
  int? _registeredDistrictId;

  /// The pickup district the same-district rule compares
  /// against: the shipment's own pickup district, or — for
  /// saved-address pickup and branch dropoff — the sender's
  /// registered district. An another-address shipment without a
  /// stored district stays unknown (never guessed from the
  /// registration); the server validation is then the last word.
  int? get _effectivePickupDistrictId {
    final s = widget.shipment;
    if (s.pickupDistrictId != null) return s.pickupDistrictId;
    if (s.pickupMethod == 'another_address') return null;
    return _registeredDistrictId;
  }

  bool _branchBlocked(ReferenceBranch branch) =>
      branch.isInDistrict(_effectivePickupDistrictId);

  /// True when the currently held delivery branch is known to
  /// sit in the pickup district (from the branches list, or from
  /// the shipment's own receiver-branch district before it
  /// loads) — saving is blocked until another branch is chosen.
  bool get _selectedBranchBlocked {
    final pickupDistrict = _effectivePickupDistrictId;
    if (pickupDistrict == null || _branchId == null) return false;
    final branch = _branches.where((b) => b.id == _branchId).firstOrNull;
    if (branch != null) return branch.isInDistrict(pickupDistrict);
    return _branchId == widget.shipment.receiverBranchId &&
        widget.shipment.receiverBranchDistrictId == pickupDistrict;
  }

  // The courier's map pin, carried over from the shipment and
  // changeable here; it is re-sent on save so an edit can never
  // erase the location the courier navigates to.
  late double? _pickupLatitude = widget.shipment.pickupLatitude;
  late double? _pickupLongitude = widget.shipment.pickupLongitude;
  late String? _pickupAreaName = widget.shipment.pickupAreaName;
  bool _pickingLocation = false;

  List<ReferenceBranch> _branches = const [];
  int? _branchId;

  /// «أدفع رسوم توصيل المستلم إلى منزله» — starts from the
  /// shipment's stored choice; toggling it is a change that
  /// enables save (grey until edited, then orange).
  late bool _prepaid = widget.shipment.homeDeliveryPrepaidBySender;
  late DateTime _date;
  bool _saving = false;

  /// Branch dropoff has no pickup appointment (and there is no
  /// time slot at all — one period only).
  bool get _isDropOff => widget.shipment.pickupMethod == 'branch_dropoff';

  @override
  void initState() {
    super.initState();
    final s = widget.shipment;
    _branchId = s.receiverBranchId;
    _parcels = s.parcels;
    _parcelsLoaded = s.parcels.isNotEmpty;
    if (!_parcelsLoaded) _loadParcels();
    _date =
        DateTime.tryParse(s.scheduleDate ?? '') ??
        DateTime.now().add(const Duration(days: 1));
    if (_date.isBefore(DateTime.now())) {
      _date = DateTime.now().add(const Duration(days: 1));
    }
    _loadBranches();
  }

  Future<void> _loadParcels() async {
    if (!sl.isRegistered<CustomerApiService>()) return;
    try {
      final detail = await sl<CustomerApiService>().getShipment(
        widget.shipment.id,
      );
      if (mounted && detail.parcels.isNotEmpty) {
        setState(() {
          _parcels = detail.parcels;
          _parcelsLoaded = true;
        });
      }
    } catch (_) {
      // Parcels stay unknown and save stays blocked (see _canSave).
    }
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
    // The registered district decides the same-district rule for
    // saved-address pickup and branch dropoff, whose shipments
    // may carry no pickup district of their own.
    try {
      final saved = await api.getAddress();
      final profile = await api.getProfile();
      if (mounted) {
        setState(
          () => _registeredDistrictId = saved?.districtId ?? profile.districtId,
        );
      }
    } catch (_) {
      // Unknown registered district: the rule then rests on the
      // shipment's own pickup district and the server check.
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

  bool _pickingDate = false;

  Future<void> _pickDate() async {
    if (_pickingDate) return;
    _pickingDate = true;
    try {
      await _pickDateInner();
    } finally {
      _pickingDate = false;
    }
  }

  Future<void> _pickDateInner() async {
    final today = DateTime.now();
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year, today.month, today.day),
      lastDate: today.add(const Duration(days: 60)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickLocation() async {
    if (_pickingLocation) return;
    _pickingLocation = true;
    try {
      final picked = await Navigator.of(context).push<MapPickResult>(
        MaterialPageRoute(
          builder: (_) => MapPickerScreen(
            initialLatitude: _pickupLatitude,
            initialLongitude: _pickupLongitude,
            initialAreaName: _pickupAreaName,
          ),
        ),
      );
      if (picked != null && mounted) {
        setState(() {
          _pickupLatitude = picked.point.latitude;
          _pickupLongitude = picked.point.longitude;
          _pickupAreaName = picked.areaName;
        });
      }
    } finally {
      _pickingLocation = false;
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_form.currentState?.validate() ?? false)) return;
    if (_selectedBranchBlocked) {
      context.showSnackBar(sameDistrictDeliveryBranchMessage);
      return;
    }
    if (!_parcelsLoaded || _parcels.isEmpty) {
      context.showSnackBar(
        'تعذر تحميل طرود الشحنة، حدّث الصفحة وحاول مرة أخرى قبل الحفظ',
      );
      return;
    }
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
        'receiver_branch_id': _branchId,
        'sender_pays_home_delivery': _prepaid,
        'pickup_branch': branchName ?? s.receiverBranchName ?? '',
        'pickup_method': s.pickupMethod ?? 'another_address',
        if (s.pickupCityId != null) 'pickup_city_id': s.pickupCityId,
        if (s.pickupDistrictId != null)
          'pickup_district_id': s.pickupDistrictId,
        if (_person.text.trim().isNotEmpty)
          'pickup_person': _person.text.trim(),
        if (_address.text.trim().isNotEmpty)
          'pickup_address': _address.text.trim(),
        if (_pickupAreaName != null) 'pickup_area_name': _pickupAreaName,
        if (!_isDropOff && _pickupLatitude != null)
          'pickup_latitude': _pickupLatitude,
        if (!_isDropOff && _pickupLongitude != null)
          'pickup_longitude': _pickupLongitude,
        if (!_isDropOff)
          'pickup_date':
              '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}',
        if (_note.text.trim().isNotEmpty) 'pickup_note': _note.text.trim(),
        // Real parcels only, carried over unchanged — never a
        // fabricated row (save is blocked while unknown).
        'parcels': [for (final p in _parcels) p.toUpdateJson()],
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
      appBar: AppHeader(
        title: '${context.l10n.editShipmentTitle} — ${s.displayTrackingNumber}',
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
                  onChanged: (_) => setState(() {}),
                  prefixIcon: Icons.person_outline,
                  validator: AppValidators.fullName,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: context.l10n.phoneLabel,
                  controller: _phone,
                  onChanged: (_) => setState(() {}),
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                  validator: AppValidators.yemeniPhone,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: context.l10n.altPhoneOptional,
                  controller: _altPhone,
                  onChanged: (_) => setState(() {}),
                  prefixIcon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: AppSpacing.lg),
                DropdownButtonFormField<int>(
                  // Keyed so the field rebuilds with the held
                  // branch once the branches (and the registered
                  // district) arrive.
                  key: ValueKey(
                    'edit-delivery-branch-${_branches.length}-'
                    '$_branchId-$_effectivePickupDistrictId',
                  ),
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: '${context.l10n.pickupBranch} *',
                  ),
                  initialValue: _branches.any((b) => b.id == _branchId)
                      ? _branchId
                      : null,
                  // Validates the held id, not the dropdown value:
                  // an existing branch stays valid even while the
                  // branches list is still loading. A branch in
                  // the pickup district itself is refused with
                  // the plain reason (Ahmed, 2026-12-27).
                  validator: (_) {
                    if (_branchId == null) return 'اختر فرع التسليم';
                    if (_selectedBranchBlocked) {
                      return sameDistrictDeliveryBranchMessage;
                    }
                    return null;
                  },
                  hint: Text(
                    s.receiverBranchName ?? context.l10n.choosePlaceholder,
                  ),
                  items: _branches
                      .map(
                        (b) => DropdownMenuItem(
                          value: b.id,
                          enabled: !_branchBlocked(b),
                          child: Text(
                            _branchBlocked(b)
                                ? '${b.name} — في مديرية الإرسال نفسها، '
                                      'لا يمكن اختياره'
                                : b.name,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _branchId = v),
                ),
                if (_selectedBranchBlocked) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    sameDistrictDeliveryBranchMessage,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                HomeDeliveryPrepaidToggle(
                  value: _prepaid,
                  feeAmount: _branches
                      .where((b) => b.id == _branchId)
                      .firstOrNull
                      ?.deliveryPrice,
                  branchChosen: _branchId != null,
                  onChanged: (v) => setState(() => _prepaid = v),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: context.l10n.pickupPerson,
                  controller: _person,
                  onChanged: (_) => setState(() {}),
                  prefixIcon: Icons.person_outline,
                ),
                const SizedBox(height: AppSpacing.sm),
                const PickupPersonIdHint(),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: context.l10n.pickupAddress,
                  controller: _address,
                  onChanged: (_) => setState(() {}),
                  prefixIcon: Icons.location_on_outlined,
                ),
                if (!_isDropOff) ...[
                  const SizedBox(height: AppSpacing.lg),
                  MapPlaceholder(
                    onPickLocation: _pickLocation,
                    latitude: _pickupLatitude,
                    areaName: _pickupAreaName,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    label: context.l10n.pickupDate,
                    controller: TextEditingController(text: _dateLabel),
                    readOnly: true,
                    onTap: _pickDate,
                    suffixIcon: const Icon(Icons.calendar_month_outlined),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  label: context.l10n.addOptional,
                  controller: _note,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  '${context.l10n.trackParcelsCount}: '
                  '${s.parcelsCount == null ? '—' : context.countLabel(s.parcelsCount!, ArabicCount.parcel)} — '
                  '${context.l10n.senderBranch}: '
                  '${s.senderBranchName ?? context.l10n.senderBranchPending} — '
                  '${context.l10n.totalWeight}: '
                  '${Formatters.weightValue(s.effectiveTotalWeight) == null ? context.l10n.weightPending : context.l10n.weightKg(Formatters.weightValue(s.effectiveTotalWeight)!)} — '
                  '${context.l10n.finalPrice}: '
                  '${Formatters.priceValue(s.effectiveTotalPrice) == null ? context.l10n.pricePending : context.l10n.priceRial(Formatters.priceValue(s.effectiveTotalPrice)!)}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxl),
                AppButton(
                  label: context.l10n.saveChangesAction,
                  isLoading: _saving,
                  onPressed: (_saving || !_canSave) ? null : _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
