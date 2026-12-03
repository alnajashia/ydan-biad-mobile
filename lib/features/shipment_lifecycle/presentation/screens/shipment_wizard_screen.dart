import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/step_progress_indicator.dart';
import '../../domain/entities/parcel.dart';
import '../../data/type_strip_store.dart';
import '../cubit/shipment_wizard_cubit.dart';
import '../cubit/shipment_wizard_state.dart';
import '../steps/pickup_step.dart';
import '../steps/recipient_step.dart';
import '../steps/review_step.dart';
import '../steps/shipment_details_step.dart';
import 'map_picker_screen.dart';
import '../widgets/wizard_chrome.dart';

/// «طلب شحنة جديدة» — the shipment lifecycle wizard built from the
/// approved designs: 1 بيانات المستلم، 2 تفاصيل الشحنة،
/// 3 الاستلام والموعد، 4 المراجعة.
class ShipmentWizardScreen extends StatelessWidget {
  const ShipmentWizardScreen({super.key, this.initialStep = 0});

  final int initialStep;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ShipmentWizardCubit(initialStep: initialStep),
      child: const _WizardView(),
    );
  }
}

class _WizardView extends StatefulWidget {
  const _WizardView();

  @override
  State<_WizardView> createState() => _WizardViewState();
}

class _WizardViewState extends State<_WizardView> {
  List<String> get _stepLabels => [
    context.l10n.wizStep1,
    context.l10n.wizStep2,
    context.l10n.wizStep3,
    context.l10n.wizStep4,
  ];
  List<String> get _stepSubtitles => [
    context.l10n.wizSub1,
    context.l10n.wizSub2,
    context.l10n.wizSub3,
    context.l10n.wizSub4,
  ];
  static const _stepNumbers = [1, 2, 3, 4];

  final _step1Form = GlobalKey<FormState>();
  final _step3Form = GlobalKey<FormState>();

  /// The remembered parcel-type strip (persisted across
  /// sessions): a new parcel's tiles are its last three types.
  final _typeStripStore = TypeStripStore();
  List<ParcelType> _typeStrip = List.of(ParcelType.mainTypes);

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _altPhone = TextEditingController();
  final _pickupPerson = TextEditingController();
  final _address = TextEditingController();
  final _note = TextEditingController();
  final _date = TextEditingController();

  @override
  void initState() {
    super.initState();
    final draft = context.read<ShipmentWizardCubit>().state.draft;
    _name.text = draft.recipientName;
    _pickupPerson.text = draft.pickupPerson;
    final cubit = context.read<ShipmentWizardCubit>();
    if (draft.pickupDate == null) {
      cubit.updateDraft(draft.copyWith(pickupDate: DateTime(2026, 8, 11)));
    }
    _loadTypeStrip();
  }

  bool _dateLabelSet = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_dateLabelSet) {
      _dateLabelSet = true;
      final draft = context.read<ShipmentWizardCubit>().state.draft;
      _date.text = _formatDate(draft.pickupDate ?? DateTime(2026, 8, 11));
    }
  }

  Future<void> _loadTypeStrip() async {
    final strip = await _typeStripStore.load();
    if (!mounted) return;
    setState(() => _typeStrip = strip);
    // A pristine first parcel also starts from the remembered
    // strip — the last type chosen may be from a much earlier order.
    final draft = _cubit.state.draft;
    if (draft.parcels.length == 1 &&
        draft.parcels.single.type == ParcelType.documents &&
        draft.parcels.single.description.isEmpty) {
      _cubit.updateDraft(
        draft.copyWith(
          parcels: [
            draft.parcels.single.copyWith(
              tileTypes: ParcelType.tilesForNewParcel(strip),
            ),
          ],
        ),
      );
    }
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _phone,
      _altPhone,
      _pickupPerson,
      _address,
      _note,
      _date,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String _formatDate(DateTime d) => DateFormat.yMMMMEEEEd(
    Localizations.localeOf(context).languageCode,
  ).format(d);

  ShipmentWizardCubit get _cubit => context.read<ShipmentWizardCubit>();

  void _syncTextFields() {
    final d = _cubit.state.draft;
    _cubit.updateDraft(
      d.copyWith(
        recipientName: _name.text.trim(),
        recipientPhone: _phone.text.trim(),
        recipientAltPhone: _altPhone.text.trim(),
        pickupPerson: _pickupPerson.text.trim(),
        pickupAddress: _address.text.trim(),
        pickupNote: _note.text.trim(),
      ),
    );
  }

  void _next() {
    final step = _cubit.state.step;
    if (step == 0 && !(_step1Form.currentState?.validate() ?? false)) return;
    if (step == 2 && !(_step3Form.currentState?.validate() ?? false)) return;
    _syncTextFields();
    _cubit.next();
  }

  void _back() {
    _syncTextFields();
    if (_cubit.state.step == 0) {
      Navigator.of(context).pop();
    } else {
      _cubit.back();
    }
  }

  bool _submitting = false;

  Future<void> _confirm() async {
    if (_submitting) return;
    _syncTextFields();
    setState(() => _submitting = true);
    String? trackingNumber;
    try {
      if (sl.isRegistered<CustomerApiService>()) {
        final created = await sl<CustomerApiService>().createShipment(
          _cubit.state.draft,
        );
        trackingNumber = created.trackingNumber;
      }
      _cubit.confirm();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          icon: const Icon(Icons.check_circle_outline, size: 40),
          title: Text(context.l10n.wizConfirmed),
          content: Text(
            trackingNumber != null
                ? '${context.l10n.wizConfirmedBody}\nرقم التتبع: $trackingNumber'
                : context.l10n.wizConfirmedBody,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.l10n.ok),
            ),
          ],
        ),
      );
      if (mounted) {
        _cubit.reset();
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        context.showSnackBar('تعذر إرسال الطلب للخادم، تأكد من الاتصال وحاول مجدداً.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _addParcel() {
    final parcels = _cubit.state.draft.parcels;
    final nextId =
        parcels.fold<int>(0, (max, p) => p.id > max ? p.id : max) + 1;
    _cubit.updateDraft(
      _cubit.state.draft.copyWith(
        parcels: [
          ...parcels,
          Parcel(
            id: nextId,
            tileTypes: ParcelType.tilesForNewParcel(_typeStrip),
          ),
        ],
      ),
    );
  }

  void _updateParcel(int index, Parcel parcel) {
    final parcels = [..._cubit.state.draft.parcels];
    final previous = parcels[index];
    if (parcel.type != previous.type) {
      // A type picked from «أخرى» REPLACES the first tile — the
      // row stays three tiles + «أخرى», never more — and the new
      // set is remembered: the next parcel the user creates,
      // however long from now, starts with these same tiles.
      final tiles = ParcelType.applyChoiceToTiles(
        parcel.tileTypes,
        parcel.type,
      );
      parcel = parcel.copyWith(tileTypes: tiles);
      _typeStrip = tiles;
      _typeStripStore.save(_typeStrip);
    }
    parcels[index] = parcel;
    _cubit.updateDraft(_cubit.state.draft.copyWith(parcels: parcels));
  }

  void _removeParcel(int index) {
    final parcels = [..._cubit.state.draft.parcels]..removeAt(index);
    if (parcels.isEmpty) return;
    _cubit.updateDraft(_cubit.state.draft.copyWith(parcels: parcels));
  }

  Future<void> _pickDate() async {
    final current = _cubit.state.draft.pickupDate ?? DateTime(2026, 8, 11);
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2025),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      _cubit.updateDraft(_cubit.state.draft.copyWith(pickupDate: picked));
      _date.text = _formatDate(picked);
    }
  }

  void _showPrices() {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(context.l10n.wizPricesTitle),
        content: Text(context.l10n.pricesDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.l10n.ok),
          ),
        ],
      ),
    );
  }

  Future<void> _pickLocation() async {
    final draft = _cubit.state.draft;
    final picked = await Navigator.of(context).push<MapPickResult>(
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialLatitude: draft.pickupLatitude,
          initialLongitude: draft.pickupLongitude,
          initialAreaName: draft.pickupAreaName,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    _cubit.updateDraft(
      _cubit.state.draft.copyWith(
        pickupLatitude: picked.point.latitude,
        pickupLongitude: picked.point.longitude,
        pickupAreaName: picked.areaName,
      ),
    );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.wizSavedLocation)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<ShipmentWizardCubit, ShipmentWizardState>(
          builder: (context, state) {
            final draft = state.draft;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.sm,
                AppSpacing.page,
                AppSpacing.xxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: _back,
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.wizTitle,
                              style: theme.textTheme.headlineSmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              _stepSubtitles[state.step],
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const _HeaderArt(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  StepProgressIndicator(
                    steps: _stepLabels,
                    numbers: _stepNumbers,
                    currentStep: state.step,
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  Card(
                    child: Padding(
                      padding: AppSpacing.cardPadding,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          switch (state.step) {
                            0 => Form(
                              key: _step1Form,
                              child: RecipientStep(
                                draft: draft,
                                nameController: _name,
                                phoneController: _phone,
                                altPhoneController: _altPhone,
                                onBranchChanged: (b) => _cubit.updateDraft(
                                  draft.copyWith(pickupBranch: b),
                                ),
                              ),
                            ),
                            1 => ShipmentDetailsStep(
                              parcels: draft.parcels,
                              onAddParcel: _addParcel,
                              onParcelChanged: _updateParcel,
                              onRemoveParcel: _removeParcel,
                              onShowPrices: _showPrices,
                            ),
                            2 => Form(
                              key: _step3Form,
                              child: PickupStep(
                                draft: draft,
                                personController: _pickupPerson,
                                addressController: _address,
                                noteController: _note,
                                dateController: _date,
                                onDraftChanged: _cubit.updateDraft,
                                onPickDate: _pickDate,
                                onPickLocation: _pickLocation,
                              ),
                            ),
                            _ => ReviewStep(
                              draft: draft,
                              dateLabel: _formatDate(
                                draft.pickupDate ?? DateTime(2026, 8, 11),
                              ),
                            ),
                          },
                          const SizedBox(height: AppSpacing.xxl),
                          WizardNavButtons(
                            nextLabel: state.isReviewStep
                                ? context.l10n.wizConfirm
                                : context.l10n.next,
                            onNext: state.isReviewStep ? _confirm : _next,
                            onBack: _back,
                            isLoading: _submitting,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Decorative header element from the reference design: the parcel
/// + location-pin illustration, shipped as an SVG asset
/// (`assets/images/parcel_header.svg`) and rendered with flutter_svg.
class _HeaderArt extends StatelessWidget {
  const _HeaderArt();

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/images/parcel_header.svg',
      width: 76,
      height: 61,
    );
  }
}
