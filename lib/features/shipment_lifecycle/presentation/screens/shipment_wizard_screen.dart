import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/services/reference_models.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_date_picker.dart';
import '../../../../core/widgets/app_lottie.dart';
import '../../../../core/widgets/step_progress_indicator.dart';
import '../../domain/entities/shipment_draft.dart';
import '../../data/type_strip_store.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../cubit/shipment_wizard_cubit.dart';
import '../pickup_date_rules.dart';
import '../cubit/shipment_wizard_state.dart';
import '../steps/pickup_step.dart';
import '../steps/recipient_lookup_step.dart';
import '../steps/recipient_step.dart';
import '../steps/review_step.dart';
import '../steps/shipment_details_step.dart';
import 'map_picker_screen.dart';
import 'prices_screen.dart';
import '../widgets/wizard_chrome.dart';

/// «طلب شحنة جديدة» — the shipment lifecycle wizard built from the
/// approved designs: 0 رقم المستلم (بحث/تخطي) → 1 بيانات المستلم،
/// 2 تفاصيل الشحنة، 3 الاستلام والموعد، 4 المراجعة.
///
/// Reference data (branches, parcel types, available dates) comes
/// from the live API; the pickup code is shown prominently after
/// confirmation (read back from the creation notification, the
/// only place the backend exposes it).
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

class _WizardViewState extends State<_WizardView> with WidgetsBindingObserver {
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
  List<String> _typeStrip = List.of(ParcelType.mainTypeCodes);

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _altPhone = TextEditingController();
  final _pickupPerson = TextEditingController();
  final _address = TextEditingController();
  final _note = TextEditingController();
  final _date = TextEditingController();

  // Recipient lookup (step 0a): search first, then the manual form.
  bool _lookupDone = false;
  bool _searchingRecipient = false;
  bool _recipientNotFound = false;

  // Live reference data.
  List<ReferenceBranch> _branches = const [];
  bool _branchesLoading = true;
  String? _branchesError;
  List<ParcelTypeRef> _catalogTypes = const [];
  bool _catalogLoading = true;
  String? _catalogError;

  // Available pickup dates for the chosen branch.
  List<AvailableDate> _availableDates = const [];
  bool _datesLoading = false;
  String? _datesError;

  /// The customer's registered address (saved-address pickup).
  String? _registeredAddress;
  SavedAddress? _savedAddress;
  String? _profileAddress;

  // Live city/district catalog (another-address dropdowns).
  List<ReferenceCity> _cities = const [];
  bool _citiesLoading = true;
  String? _citiesError;

  /// The typed pickup address, kept while the registered address
  /// temporarily fills the field.
  String _typedAddress = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final draft = context.read<ShipmentWizardCubit>().state.draft;
    _name.text = draft.recipientName;
    _pickupPerson.text = draft.pickupPerson;
    final cubit = context.read<ShipmentWizardCubit>();
    if (draft.pickupDate == null) {
      cubit.updateDraft(
        draft.copyWith(pickupDate: DateTime.now().add(const Duration(days: 1))),
      );
    }
    _loadTypeStrip();
    _loadBranches();
    _loadCatalog();
    _loadCities();
    _loadProfile();
  }

  bool _dateLabelSet = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_dateLabelSet) {
      _dateLabelSet = true;
      final draft = _cubit.state.draft;
      _date.text = _formatDate(
        draft.pickupDate ?? DateTime.now().add(const Duration(days: 1)),
      );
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

  CustomerApiService? get _api =>
      sl.isRegistered<CustomerApiService>() ? sl<CustomerApiService>() : null;

  bool _branchesInFlight = false;

  Future<void> _loadBranches({bool silent = false, bool force = false}) async {
    if (_branchesInFlight) return;
    _branchesInFlight = true;
    try {
      await _loadBranchesInner(silent: silent, force: force);
    } finally {
      _branchesInFlight = false;
    }
  }

  Future<void> _loadBranchesInner({
    bool silent = false,
    bool force = false,
  }) async {
    if (!silent && mounted) setState(() => _branchesLoading = true);
    final api = _api;
    if (api == null) {
      if (!silent) {
        setState(() {
          _branchesLoading = false;
          _branchesError = context.l10n.branchesLoadError;
        });
      }
      return;
    }
    try {
      final branches = await api.getBranches(forceRefresh: force);
      if (!mounted) return;
      setState(() {
        _branches = branches;
        _branchesLoading = false;
        _branchesError = null;
      });
      _syncBranchId();
    } catch (_) {
      // A silent refresh keeps the branches already on screen;
      // the offline cache is only for a first, empty load.
      if (!mounted || silent) return;
      final cached = await api.getCachedBranches();
      if (!mounted) return;
      setState(() {
        _branches = cached;
        _branchesLoading = false;
        if (cached.isEmpty) _branchesError = context.l10n.branchesLoadError;
      });
      _syncBranchId();
    }
  }

  /// Resolves the draft's branch name to its live id (and loads
  /// its available dates) once the branches arrive.
  void _syncBranchId() {
    final draft = _cubit.state.draft;
    final match = _branches
        .where((b) => b.name == draft.pickupBranch)
        .firstOrNull;
    if (match != null && draft.pickupBranchId != match.id) {
      _cubit.updateDraft(draft.copyWith(pickupBranchId: match.id));
      _loadAvailableDates(match.id);
    }
  }

  bool _catalogInFlight = false;

  Future<void> _loadCatalog({bool silent = false, bool force = false}) async {
    if (_catalogInFlight) return;
    _catalogInFlight = true;
    try {
      await _loadCatalogInner(silent: silent, force: force);
    } finally {
      _catalogInFlight = false;
    }
  }

  Future<void> _loadCatalogInner({
    bool silent = false,
    bool force = false,
  }) async {
    if (!silent && mounted) setState(() => _catalogLoading = true);
    final api = _api;
    if (api == null) {
      if (!silent) {
        setState(() {
          _catalogLoading = false;
          _catalogError = context.l10n.parcelTypesLoadError;
        });
      }
      return;
    }
    try {
      final types = await api.getParcelTypes(forceRefresh: force);
      if (!mounted) return;
      setState(() {
        _catalogTypes = types;
        _catalogLoading = false;
        _catalogError = null;
      });
    } catch (_) {
      if (!mounted || silent) return;
      final cached = await api.getCachedParcelTypes();
      if (!mounted) return;
      setState(() {
        _catalogTypes = cached;
        _catalogLoading = false;
        if (cached.isEmpty) {
          _catalogError = context.l10n.parcelTypesLoadError;
        }
      });
    }
  }

  /// Step (re)entered or app resumed: one cache-busting forced
  /// refresh of that step's reference data (no polling — the
  /// service de-duplicates and TTL-caches ordinary reads), so a
  /// branch/city the admin just added or a parcel type just
  /// approved appears without leaving create-shipment.
  void _onStepEntered(int step) {
    if (!mounted || _cubit.state.step != step) return;
    if (step == 1) {
      _loadCatalog(silent: true, force: true);
    } else if (step == 0 || step == 2) {
      _loadBranches(silent: true, force: true);
      _loadCities(silent: true, force: true);
      // The parcel step is next: warm its catalog too, so an
      // approved custom type is already there on entry.
      _loadCatalog(silent: true, force: true);
    }
  }

  bool _citiesInFlight = false;

  Future<void> _loadCities({bool silent = false, bool force = false}) async {
    if (_citiesInFlight) return;
    _citiesInFlight = true;
    try {
      await _loadCitiesInner(silent: silent, force: force);
    } finally {
      _citiesInFlight = false;
    }
  }

  Future<void> _loadCitiesInner({
    bool silent = false,
    bool force = false,
  }) async {
    if (!silent && mounted) setState(() => _citiesLoading = true);
    final api = _api;
    if (api == null) {
      if (!silent) {
        setState(() {
          _citiesLoading = false;
          _citiesError = context.l10n.citiesLoadError;
        });
      }
      return;
    }
    try {
      final cities = await api.getCities(forceRefresh: force);
      if (!mounted) return;
      setState(() {
        _cities = cities;
        _citiesLoading = false;
        _citiesError = null;
      });
    } catch (_) {
      if (!mounted || silent) return;
      final cached = await api.getCachedCities();
      if (!mounted) return;
      setState(() {
        _cities = cached;
        _citiesLoading = false;
        if (cached.isEmpty) _citiesError = context.l10n.citiesLoadError;
      });
    }
    _syncRegisteredCityName();
    _refreshRegisteredAddress();
  }

  Future<void> _loadProfile() async {
    final api = _api;
    if (api == null) return;
    try {
      final profile = await api.getProfile();
      // The customer has ONE saved address; when it exists it is
      // the registered address the wizard offers for pickup, so
      // editing «العنوان» is reflected here. Profile is fallback.
      SavedAddress? saved;
      try {
        saved = await api.getAddress();
      } catch (_) {
        saved = null;
      }
      if (!mounted) return;
      _savedAddress = saved;
      _profileAddress = profile.currentAddress;
      setState(() => _registeredAddress = _fullRegisteredAddress());
      // The registered city/district price saved-address pickup
      // and branch dropoff (source city) and locate the pickup
      // for the assignment queue.
      final draftNow = _cubit.state.draft;
      _cubit.updateDraft(
        draftNow.copyWith(
          registeredCityId: saved?.cityId ?? profile.cityId,
          registeredDistrictId: saved?.districtId ?? profile.districtId,
          // Saved-address pickup carries the home map point to
          // the courier, exactly like «عنوان آخر» — seed it
          // unless the customer already picked a point here.
          pickupLatitude: draftNow.pickupLatitude ?? saved?.latitude,
          pickupLongitude: draftNow.pickupLongitude ?? saved?.longitude,
        ),
      );
      _syncRegisteredCityName();
    } catch (_) {
      // The registered address is only a convenience for the
      // saved-address pickup method; the wizard works without it.
    }
  }

  /// Resolves the registered city name from the catalog once both
  /// the profile and the cities have arrived (either order).
  /// Full saved address for «استخدام عنواني المسجل»: city -
  /// district - neighbourhood/street line, recomputed once the
  /// city catalog arrives (profile and cities load in parallel).
  String? _fullRegisteredAddress() {
    final saved = _savedAddress;
    if (saved != null) {
      final full = saved.fullAddress(_cities);
      if (full.isNotEmpty) return full;
    }
    return _profileAddress;
  }

  void _refreshRegisteredAddress() {
    final full = _fullRegisteredAddress();
    if (full == null || full == _registeredAddress) return;
    setState(() => _registeredAddress = full);
    if (_cubit.state.draft.pickupMethod == PickupMethod.savedAddress) {
      _address.text = full;
    }
  }

  void _syncRegisteredCityName() {
    final draft = _cubit.state.draft;
    if (draft.registeredCityId == null || _cities.isEmpty) return;
    final match = _cities
        .where((c) => c.id == draft.registeredCityId)
        .firstOrNull;
    if (match != null && draft.registeredCityName != match.nameAr) {
      _cubit.updateDraft(draft.copyWith(registeredCityName: match.nameAr));
    }
  }

  Future<void> _loadAvailableDates(int branchId) async {
    if (_datesLoading) return;
    final api = _api;
    if (api == null) return;
    setState(() {
      _datesLoading = true;
      _datesError = null;
    });
    try {
      final dates = await api.getAvailableDates(branchId);
      if (!mounted) return;
      setState(() {
        _availableDates = dates;
        _datesLoading = false;
      });
      _snapDateToAvailable();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _availableDates = const [];
        _datesLoading = false;
        _datesError = context.l10n.availableDatesError;
      });
    }
  }

  /// Keeps the chosen pickup date on an open day: when the
  /// available dates arrive and the current date is not among
  /// them, move it to the first open date.
  void _snapDateToAvailable() {
    if (_availableDates.isEmpty) return;
    final draft = _cubit.state.draft;
    final current = draft.pickupDate;
    final isOpen =
        current != null &&
        _availableDates.any((d) => d.asDateTime == _dayOnly(current));
    if (isOpen) return;
    final first = _availableDates.first.asDateTime;
    _cubit.updateDraft(draft.copyWith(pickupDate: first));
    _date.text = _formatDate(first);
  }

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back in the app while on the parcel step: an admin-approved
    // type must appear without leaving the wizard.
    if (state == AppLifecycleState.resumed) {
      _onStepEntered(_cubit.state.step);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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

  String? get _senderName {
    final auth = context.read<AuthCubit>().state;
    return auth is AuthAuthenticated ? auth.user.fullName : null;
  }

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

  /// Ahmed's date rules on submit: not past, not a holiday, not a
  /// branch non-working day (the available-dates list excludes
  /// the last two server-side).
  bool _validatePickupDate() {
    // Branch dropoff has no appointment to validate.
    if (!_cubit.state.draft.pickupMethod.isHomePickup) return true;
    final problem = pickupDateProblem(
      _cubit.state.draft.pickupDate,
      _availableDates,
    );
    if (problem == null) return true;
    context.showSnackBar(
      problem == PickupDateProblem.past
          ? context.l10n.pickupDatePast
          : context.l10n.pickupDateInvalid,
    );
    return false;
  }

  void _next() {
    final step = _cubit.state.step;
    if (step == 0 && !(_step1Form.currentState?.validate() ?? false)) return;
    if (step == 2) {
      if (!(_step3Form.currentState?.validate() ?? false)) return;
      if (!_validatePickupDate()) return;
    }
    _syncTextFields();
    _cubit.next();
    _onStepEntered(_cubit.state.step);
  }

  /// Tapping a step header jumps there: backwards always,
  /// forwards only through valid earlier steps.
  void _goToStep(int target) {
    final current = _cubit.state.step;
    if (target == current) return;
    if (target < current) {
      _syncTextFields();
      _cubit.goTo(target);
      _onStepEntered(target);
      return;
    }
    if (current == 0 && !_lookupDone) {
      context.showSnackBar(context.l10n.recipientLookupHint);
      return;
    }
    if (current == 0 && !(_step1Form.currentState?.validate() ?? false)) {
      return;
    }
    if (current == 2) {
      if (!(_step3Form.currentState?.validate() ?? false)) return;
      if (!_validatePickupDate()) return;
    }
    _syncTextFields();
    _cubit.goTo(target);
    _onStepEntered(target);
  }

  void _back() {
    _syncTextFields();
    if (_cubit.state.step == 0) {
      if (_lookupDone) {
        setState(() => _lookupDone = false);
      } else {
        Navigator.of(context).pop();
      }
    } else {
      _cubit.back();
      _onStepEntered(_cubit.state.step);
    }
  }

  Future<void> _searchRecipient() async {
    if (_searchingRecipient) return;
    final api = _api;
    final phone = _phone.text.trim();
    if (phone.isEmpty || api == null) return;
    setState(() {
      _searchingRecipient = true;
      _recipientNotFound = false;
    });
    try {
      final found = await api.searchRecipient(phone);
      if (!mounted) return;
      setState(() => _searchingRecipient = false);
      if (found == null) {
        setState(() {
          _recipientNotFound = true;
          _lookupDone = true;
        });
        return;
      }
      final autofill = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(dialogContext.l10n.recipientAutofillTitle),
          content: Text(
            '${dialogContext.l10n.recipientAutofillBody}\n'
            '${found.name} — ${found.phone}'
            '${found.city != null ? '\n${found.city}' : ''}'
            '${found.district != null ? ' — ${found.district}' : ''}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(dialogContext.l10n.recipientAutofillNo),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(dialogContext.l10n.recipientAutofillYes),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (autofill == true) {
        setState(() {
          _name.text = found.name;
          _phone.text = found.phone;
          _recipientNotFound = false;
          _lookupDone = true;
        });
      } else {
        setState(() {
          _recipientNotFound = false;
          _lookupDone = true;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _searchingRecipient = false);
      context.showSnackBar(context.l10n.loadErrorRetry);
    }
  }

  void _skipLookup() {
    setState(() {
      _recipientNotFound = false;
      _lookupDone = true;
    });
  }

  bool _requestingType = false;

  Future<bool> _requestParcelType(String name, String? description) async {
    if (_requestingType) return false;
    final api = _api;
    if (api == null) return false;
    _requestingType = true;
    try {
      await api.requestParcelType(
        requestedName: name,
        description: description,
      );
      return true;
    } catch (_) {
      return false;
    } finally {
      _requestingType = false;
    }
  }

  bool _submitting = false;

  Future<void> _confirm() async {
    if (_submitting) return;
    // «فرع التسليم» mandatory (Ahmed, 2026-12-27): step 1's
    // validator already blocks, this is the last gate so a
    // shipment can never be submitted without a destination.
    if (_cubit.state.draft.pickupBranchId == null) {
      context.showSnackBar('اختر فرع التسليم');
      _cubit.goTo(0);
      return;
    }
    // Same-district rule (Ahmed, 2026-12-27): the delivery
    // branch may not sit in the pickup district. The branch was
    // chosen in step 1 before the pickup district was known, so
    // this final gate is what catches the conflict — it sends
    // the customer back to the recipient step to choose another
    // branch. The branches list is consulted too, in case the
    // draft was filled before branch districts were known.
    final draftNow = _cubit.state.draft;
    final chosenBranch = _branches
        .where((b) => b.id == draftNow.pickupBranchId)
        .firstOrNull;
    if (draftNow.deliveryBranchInPickupDistrict ||
        (chosenBranch?.isInDistrict(draftNow.effectivePickupDistrictId) ??
            false)) {
      context.showSnackBar(sameDistrictDeliveryBranchMessage);
      _cubit.goTo(0);
      return;
    }
    if (!_validatePickupDate()) return;
    _syncTextFields();
    setState(() => _submitting = true);
    String? trackingNumber;
    String? pickupCode;
    String? failureMessage;
    try {
      final api = _api;
      if (api != null) {
        final created = await api.createShipment(_cubit.state.draft);
        trackingNumber = created.trackingNumber;
        // The pickup OTP lives in the creation notification only.
        pickupCode = await api.fetchPickupCode(trackingNumber);
      }
      _cubit.confirm();
      if (!mounted) return;
      // Stop the confirm button's loading state before the
      // success dialog opens — it must not keep spinning behind
      // the dialog until «حسناً» is tapped (Ahmed, 2026-12-16).
      setState(() => _submitting = false);
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const AppLottie(
            asset: AppLottieAssets.successConfirmation,
            size: 96,
            repeat: false,
          ),
          title: Text(dialogContext.l10n.wizConfirmed),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                trackingNumber != null
                    ? '${dialogContext.l10n.wizConfirmedBody}\nرقم التتبع: $trackingNumber'
                    : dialogContext.l10n.wizConfirmedBody,
              ),
              if (pickupCode != null) ...[
                const SizedBox(height: AppSpacing.lg),
                Text(
                  dialogContext.l10n.pickupOtpTitle,
                  textAlign: TextAlign.center,
                  style: dialogContext.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                SelectableText(
                  pickupCode,
                  textAlign: TextAlign.center,
                  style: dialogContext.textTheme.displaySmall?.copyWith(
                    color: AppColors.primary,
                    letterSpacing: 6,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  dialogContext.l10n.pickupOtpHint,
                  textAlign: TextAlign.center,
                  style: dialogContext.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: pickupCode!));
                    if (dialogContext.mounted) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        SnackBar(content: Text(dialogContext.l10n.codeCopied)),
                      );
                    }
                  },
                  icon: const Icon(Icons.copy_outlined),
                  label: Text(dialogContext.l10n.copyCode),
                ),
              ] else if (trackingNumber != null) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  dialogContext.l10n.pickupOtpNotAvailable,
                  textAlign: TextAlign.center,
                  style: dialogContext.textTheme.bodyMedium,
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(dialogContext.l10n.ok),
            ),
          ],
        ),
      );
      if (mounted) {
        _cubit.reset();
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      final failure = mapExceptionToFailure(e);
      failureMessage = failure.message;
      // A server refusal on the delivery branch (e.g. the
      // same-district rule, when the client could not know the
      // branch district) is shown plainly in the dialog below,
      // then the customer is taken back to the recipient step
      // to choose another branch.
      final branchRefused =
          failure.fieldErrors.containsKey('receiver_branch_id') ||
          failure.message == sameDistrictDeliveryBranchMessage;
      if (mounted) {
        setState(() => _submitting = false);
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(dialogContext.l10n.wizTitle),
            content: Text(
              failureMessage ?? dialogContext.l10n.createShipmentFailed,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(dialogContext.l10n.ok),
              ),
            ],
          ),
        );
        if (branchRefused && mounted) _cubit.goTo(0);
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
    // Compare the effective type *code*: a catalog type and an
    // enum type both live in the strip as codes, and switching
    // from one custom type to another must update the tiles even
    // though the enum stays `other` in both cases.
    final prevCode = previous.typeCode ?? previous.type.name;
    final nextCode = parcel.typeCode ?? parcel.type.name;
    if (nextCode != prevCode) {
      // A type picked from «أخرى» REPLACES the first tile — the
      // row stays three tiles + «أخرى», never more — and the new
      // set is remembered: the next parcel the user creates,
      // however long from now, starts with these same tiles.
      final tiles = ParcelType.applyChoiceToTiles(parcel.tileTypes, nextCode);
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
    final now = DateTime.now();
    final today = _dayOnly(now);
    final current = _cubit.state.draft.pickupDate ?? today;
    final availableDays = _availableDates
        .map((d) => _dayOnly(d.asDateTime))
        .toSet();
    final initial = availableDays.isEmpty
        ? current
        : availableDays.contains(_dayOnly(current))
        ? current
        : availableDays.reduce((a, b) => a.isBefore(b) ? a : b);
    // showDatePicker asserts initialDate >= firstDate.
    final safeInitial = initial.isBefore(today) ? today : initial;
    final picked = await showAppDatePicker(
      context: context,
      initialDate: safeInitial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
      selectableDayPredicate: availableDays.isEmpty
          ? null
          : (day) => availableDays.contains(_dayOnly(day)),
    );
    if (picked != null) {
      _cubit.updateDraft(_cubit.state.draft.copyWith(pickupDate: picked));
      _date.text = _formatDate(picked);
    }
  }

  void _showPrices() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const PricesScreen()));
  }

  Future<void> _pickLocation() async {
    if (_picking) return;
    _picking = true;
    try {
      await _pickLocationInner();
    } finally {
      _picking = false;
    }
  }

  Future<void> _pickLocationInner() async {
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
    // The map suggests the pickup city/district: pre-fill the
    // dropdowns only when the geocoder's names match our catalog.
    // The user's dropdown choice stays authoritative.
    var next = _cubit.state.draft.copyWith(
      pickupLatitude: picked.point.latitude,
      pickupLongitude: picked.point.longitude,
      pickupAreaName: picked.areaName,
    );
    final suggestedCity = matchCatalogCity(_cities, picked.cityName);
    if (suggestedCity != null) {
      next = next.copyWith(
        pickupCityId: suggestedCity.id,
        pickupCityName: suggestedCity.nameAr,
        clearPickupDistrict: true,
      );
      final suggestedDistrict = matchCatalogDistrict(
        suggestedCity,
        picked.districtName,
      );
      if (suggestedDistrict != null) {
        next = next.copyWith(
          pickupDistrictId: suggestedDistrict.id,
          pickupDistrictName: suggestedDistrict.nameAr,
        );
      }
    }
    _cubit.updateDraft(next);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.wizSavedLocation)));
  }

  void _onBranchChanged(ReferenceBranch branch) {
    _cubit.updateDraft(
      _cubit.state.draft.copyWith(
        pickupBranch: branch.name,
        pickupBranchId: branch.id,
        receiverBranchDistrictId: branch.districtId,
        clearReceiverBranchDistrict: branch.districtId == null,
      ),
    );
    _loadAvailableDates(branch.id);
  }

  void _onDraftChanged(ShipmentDraft draft) {
    final previous = _cubit.state.draft;
    _cubit.updateDraft(draft);
    // Switching to the registered address fills the address field
    // from the profile; switching away restores the typed address.
    if (draft.pickupMethod == PickupMethod.savedAddress &&
        previous.pickupMethod != PickupMethod.savedAddress) {
      _typedAddress = _address.text;
      if (_registeredAddress != null) {
        _address.text = _registeredAddress!;
      }
      // The pin must be the registered address's, not a stale
      // point picked earlier for «عنوان آخر».
      final saved = _savedAddress;
      if (saved?.latitude != null && saved?.longitude != null) {
        _cubit.updateDraft(
          _cubit.state.draft.copyWith(
            pickupLatitude: saved!.latitude,
            pickupLongitude: saved.longitude,
            clearPickupAreaName: true,
          ),
        );
      }
    } else if (draft.pickupMethod != PickupMethod.savedAddress &&
        previous.pickupMethod == PickupMethod.savedAddress) {
      _address.text = _typedAddress;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // System back walks the wizard backwards (previous step, then
    // the recipient lookup) and only leaves from the first screen.
    return BlocBuilder<ShipmentWizardCubit, ShipmentWizardState>(
      builder: (context, navState) {
        final atStart = navState.step == 0 && !_lookupDone;
        return PopScope(
          canPop: atStart,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _back();
          },
          child: Scaffold(
            body: SafeArea(
              child: BlocBuilder<ShipmentWizardCubit, ShipmentWizardState>(
                builder: (context, state) {
                  final draft = state.draft;
                  final isLookupPhase = state.step == 0 && !_lookupDone;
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
                          onStepTap: _goToStep,
                        ),
                        const SizedBox(height: AppSpacing.xxl),
                        Card(
                          child: Padding(
                            padding: AppSpacing.cardPadding,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                switch (state.step) {
                                  0 when isLookupPhase => RecipientLookupStep(
                                    phoneController: _phone,
                                    searching: _searchingRecipient,
                                    notFound: _recipientNotFound,
                                    onSearch: _searchRecipient,
                                    onSkip: _skipLookup,
                                  ),
                                  0 => Form(
                                    key: _step1Form,
                                    child: RecipientStep(
                                      draft: draft,
                                      nameController: _name,
                                      phoneController: _phone,
                                      altPhoneController: _altPhone,
                                      onBranchChanged: _onBranchChanged,
                                      onPrepaidChanged: (v) =>
                                          _cubit.updateDraft(
                                            draft.copyWith(
                                              homeDeliveryPrepaidBySender: v,
                                            ),
                                          ),
                                      branches: _branches,
                                      branchesLoading: _branchesLoading,
                                      branchesError: _branchesError,
                                      onRetryBranches: _loadBranches,
                                    ),
                                  ),
                                  1 => ShipmentDetailsStep(
                                    parcels: draft.parcels,
                                    onAddParcel: _addParcel,
                                    onParcelChanged: _updateParcel,
                                    onRemoveParcel: _removeParcel,
                                    onShowPrices: _showPrices,
                                    catalogTypes: _catalogTypes,
                                    catalogLoading: _catalogLoading,
                                    catalogError: _catalogError,
                                    onRetryCatalog: _loadCatalog,
                                    onRequestType: _requestParcelType,
                                  ),
                                  2 => Form(
                                    key: _step3Form,
                                    child: PickupStep(
                                      draft: draft,
                                      personController: _pickupPerson,
                                      addressController: _address,
                                      noteController: _note,
                                      dateController: _date,
                                      onDraftChanged: _onDraftChanged,
                                      onPickDate: _pickDate,
                                      onPickLocation: _pickLocation,
                                      availableDates: _availableDates,
                                      datesLoading: _datesLoading,
                                      datesError: _datesError,
                                      onRetryDates: draft.pickupBranchId == null
                                          ? null
                                          : () => _loadAvailableDates(
                                              draft.pickupBranchId!,
                                            ),
                                      cities: _cities,
                                      citiesLoading: _citiesLoading,
                                      citiesError: _citiesError,
                                      onRetryCities: _loadCities,
                                      registeredAddress: _registeredAddress,
                                      senderName: _senderName,
                                      onIamPickupPerson: () {
                                        final name = _senderName;
                                        if (name != null) {
                                          setState(
                                            () => _pickupPerson.text = name,
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                  _ => ReviewStep(
                                    draft: draft,
                                    dateLabel: _formatDate(
                                      draft.pickupDate ??
                                          DateTime.now().add(
                                            const Duration(days: 1),
                                          ),
                                    ),
                                    destinationCityName: _branches
                                        .where(
                                          (b) => b.id == draft.pickupBranchId,
                                        )
                                        .map((b) => b.cityName)
                                        .firstOrNull,
                                  ),
                                },
                                if (!isLookupPhase) ...[
                                  const SizedBox(height: AppSpacing.xxl),
                                  WizardNavButtons(
                                    nextLabel: state.isReviewStep
                                        ? context.l10n.wizConfirm
                                        : context.l10n.next,
                                    onNext: state.isReviewStep
                                        ? _confirm
                                        : _next,
                                    onBack: _back,
                                    isLoading: _submitting,
                                  ),
                                ],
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
          ),
        );
      },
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
