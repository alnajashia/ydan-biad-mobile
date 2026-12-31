import 'package:flutter/material.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/services/customer_api_service.dart';
import '../../../../core/services/reference_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_header.dart';
import '../../../../core/widgets/app_states.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/info_explanation.dart';

/// «توصيل للمنزل» (spec §3.1, ص 42–44): once the shipment is at
/// the destination branch, the customer confirms delivery to the
/// address registered in the app — or changes it.
///
/// Two paths, per `RequestHomeDeliveryRequest`:
/// - saved address → `address_id`;
/// - registered / free-form address → `city_id` + `district_id` +
///   `address_details`.
/// Cancelling is offered while the shipment waits at the
/// destination branch with a home-delivery request pending.
///
/// The fee is PAID, never free (Ahmed, 2026-12-28): «رسوم
/// التوصيل إلى المنزل» is shown clearly BEFORE the request —
/// the chosen district's delivery price, else the city's — as
/// its own amount, separate from the shipment price; the
/// recipient pays only this fee on delivery.
class HomeDeliveryScreen extends StatefulWidget {
  const HomeDeliveryScreen({super.key, required this.shipment});

  final RemoteShipment shipment;

  @override
  State<HomeDeliveryScreen> createState() => _HomeDeliveryScreenState();
}

enum _AddressChoice { registered, saved, fresh }

class _HomeDeliveryScreenState extends State<HomeDeliveryScreen> {
  CustomerProfile? _profile;
  SavedAddress? _saved;
  List<ReferenceCity> _cities = const [];
  bool _loading = true;
  String? _error;
  bool _submitting = false;
  bool _cancelling = false;

  _AddressChoice _choice = _AddressChoice.registered;
  ReferenceCity? _city;
  ReferenceDistrict? _district;
  final _addressDetails = TextEditingController();

  bool get _isAwaiting =>
      widget.shipment.status == 'at_destination_branch' &&
      widget.shipment.homeDeliveryRequestedAt != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _addressDetails.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    if (!sl.isRegistered<CustomerApiService>()) {
      setState(() {
        _loading = false;
        _error = context.l10n.loadErrorRetry;
      });
      return;
    }
    final api = sl<CustomerApiService>();
    try {
      final results = await Future.wait([
        api.getProfile(),
        api.getAddress(),
        api.getCities(forceRefresh: true),
      ]);
      if (!mounted) return;
      final profile = results[0] as CustomerProfile;
      final saved = results[1] as SavedAddress?;
      final cities = results[2] as List<ReferenceCity>;
      setState(() {
        _profile = profile;
        _saved = saved;
        _cities = cities;
        _loading = false;
        // The one saved address is the customer's address: when
        // it exists it wins over the registration copy on the
        // profile, which no longer reflects an edited address.
        if (saved != null) {
          _choice = _AddressChoice.saved;
        } else if (!profile.hasRegisteredAddress) {
          _choice = _AddressChoice.fresh;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = context.l10n.loadErrorRetry;
      });
    }
  }

  (int?, int?, String?) _resolveRegisteredAddress() {
    final profile = _profile;
    if (profile == null || !profile.hasRegisteredAddress) {
      return (null, null, null);
    }
    // IDs only: the backend stores no city/district name strings
    // on the customer profile anymore, so there is no name or
    // code fallback — a profile without IDs is unresolved and
    // the user picks the address manually (see _confirm).
    return (profile.cityId, profile.districtId, profile.currentAddress?.trim());
  }

  /// The fee for the currently chosen address, before any
  /// request is sent. Null = no district/city price set (or no
  /// address chosen yet) — shown as such, never «مجاني»/0. Once
  /// requested, the server-charged amount on the shipment wins.
  double? get _feeAmount {
    final charged = widget.shipment.deliveryFee;
    if (widget.shipment.homeDeliveryRequestedAt != null && charged != null) {
      return charged;
    }
    switch (_choice) {
      case _AddressChoice.registered:
        final (cityId, districtId, _) = _resolveRegisteredAddress();
        return homeDeliveryFeeFor(
          _cities,
          cityId: cityId,
          districtId: districtId,
        );
      case _AddressChoice.saved:
        return homeDeliveryFeeFor(
          _cities,
          cityId: _saved?.cityId,
          districtId: _saved?.districtId,
        );
      case _AddressChoice.fresh:
        return homeDeliveryFeeFor(
          _cities,
          cityId: _city?.id,
          districtId: _district?.id,
        );
    }
  }

  bool get _feeAddressChosen => switch (_choice) {
    _AddressChoice.registered => _resolveRegisteredAddress().$1 != null,
    _AddressChoice.saved => _saved != null,
    _AddressChoice.fresh => _city != null && _district != null,
  };

  Future<void> _confirm() async {
    if (_submitting || _cancelling || !sl.isRegistered<CustomerApiService>()) {
      return;
    }

    int? addressId;
    int? cityId;
    int? districtId;
    String? addressDetails;

    switch (_choice) {
      case _AddressChoice.registered:
        final (resolvedCity, resolvedDistrict, resolvedDetails) =
            _resolveRegisteredAddress();
        if (resolvedCity == null ||
            resolvedDistrict == null ||
            resolvedDetails == null ||
            resolvedDetails.isEmpty) {
          // If the registered profile lacks structured city/district IDs,
          // switch the user to the manual address form so they can pick them.
          setState(() {
            _choice = _AddressChoice.fresh;
            if (resolvedDetails != null && _addressDetails.text.isEmpty) {
              _addressDetails.text = resolvedDetails;
            }
          });
          context.showSnackBar(context.l10n.cityRequired);
          return;
        }
        cityId = resolvedCity;
        districtId = resolvedDistrict;
        addressDetails = resolvedDetails;
      case _AddressChoice.saved:
        if (_saved == null) {
          context.showSnackBar(context.l10n.savedAddressesEmpty);
          return;
        }
        addressId = _saved!.id;
      case _AddressChoice.fresh:
        if (_city == null ||
            _district == null ||
            _addressDetails.text.trim().isEmpty) {
          context.showSnackBar(context.l10n.addressLineRequired);
          return;
        }
        cityId = _city!.id;
        districtId = _district!.id;
        addressDetails = _addressDetails.text.trim();
    }

    setState(() => _submitting = true);
    try {
      await sl<CustomerApiService>().requestHomeDelivery(
        shipmentId: widget.shipment.id,
        addressId: addressId,
        cityId: cityId,
        districtId: districtId,
        addressDetails: addressDetails,
      );
      if (!mounted) return;
      context.showSnackBar(context.l10n.homeDeliveryRequestedMsg);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      context.showSnackBar(mapExceptionToFailure(e).message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _cancel() async {
    if (_submitting || _cancelling || !sl.isRegistered<CustomerApiService>()) {
      return;
    }
    setState(() => _cancelling = true);
    try {
      await sl<CustomerApiService>().cancelHomeDelivery(widget.shipment.id);
      if (!mounted) return;
      context.showSnackBar(context.l10n.homeDeliveryCancelledMsg);
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      context.showSnackBar(mapExceptionToFailure(e).message);
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = _profile;
    return Scaffold(
      appBar: AppHeader(title: context.l10n.homeDeliveryTitle),
      body: SafeArea(
        child: _loading
            ? const AppLoading()
            : _error != null
            ? AppErrorView(message: _error!, onRetry: _load)
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  AppSpacing.xxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Shipment summary header card
                    Container(
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: AppRadius.borderLg,
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: AppColors.primaryTint(theme.brightness),
                              borderRadius: AppRadius.borderMd,
                            ),
                            child: const Icon(
                              Icons.home_work_outlined,
                              color: AppColors.primary,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.shipment.trackingNumber,
                                  style: theme.textTheme.titleLarge,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    // Registration address only as a fallback
                    // when no saved address exists yet — never
                    // beside the edited saved address.
                    if (_saved == null &&
                        profile?.hasRegisteredAddress == true) ...[
                      _ChoiceTile(
                        title: context.l10n.registeredAddressLabel,
                        subtitle: profile!.addressLabel,
                        selected: _choice == _AddressChoice.registered,
                        onTap: () =>
                            setState(() => _choice = _AddressChoice.registered),
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    // The one saved address — shown, not picked
                    // from a list.
                    _ChoiceTile(
                      title: context.l10n.homeDeliveryUseSaved,
                      subtitle: _saved == null
                          ? context.l10n.savedAddressesEmpty
                          : '${_saved!.label} — ${_saved!.fullAddress(_cities)}',
                      selected: _choice == _AddressChoice.saved,
                      onTap: () =>
                          setState(() => _choice = _AddressChoice.saved),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _ChoiceTile(
                      title: context.l10n.homeDeliveryNoAddress,
                      subtitle: context.l10n.homeDeliveryChangeAddress,
                      selected: _choice == _AddressChoice.fresh,
                      onTap: () =>
                          setState(() => _choice = _AddressChoice.fresh),
                    ),
                    if (_choice == _AddressChoice.fresh) ...[
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String>(
                        elevation: 0,
                        decoration: InputDecoration(
                          labelText: context.l10n.cityLabel,
                        ),
                        initialValue: _city?.displayName,
                        hint: Text(context.l10n.choosePlaceholder),
                        items: _cities
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.displayName,
                                child: Text(c.displayName),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() {
                          _city = _cities
                              .where((c) => c.displayName == v)
                              .firstOrNull;
                          _district = null;
                        }),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String>(
                        elevation: 0,
                        decoration: InputDecoration(
                          labelText: context.l10n.districtLabel,
                        ),
                        initialValue: _district?.displayName,
                        hint: Text(
                          _city == null
                              ? context.l10n.chooseCityFirst
                              : context.l10n.choosePlaceholder,
                        ),
                        items: _city == null
                            ? []
                            : _city!.districts
                                  .map(
                                    (d) => DropdownMenuItem(
                                      value: d.displayName,
                                      child: Text(d.displayName),
                                    ),
                                  )
                                  .toList(),
                        onChanged: (v) => setState(() {
                          _district = _city?.districts
                              .where((d) => d.displayName == v)
                              .firstOrNull;
                        }),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppTextField(
                        label: context.l10n.addressLineLabel,
                        controller: _addressDetails,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    _FeeCard(
                      amount: _feeAmount,
                      addressChosen: _feeAddressChosen,
                      prepaidBySender:
                          widget.shipment.homeDeliveryPrepaidBySender,
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    AppButton(
                      label: context.l10n.homeDeliveryRequest,
                      onPressed: _cancelling ? null : _confirm,
                      isLoading: _submitting,
                    ),
                    if (_isAwaiting) ...[
                      const SizedBox(height: AppSpacing.md),
                      AppButton.secondary(
                        label: context.l10n.homeDeliveryCancel,
                        onPressed: _submitting ? null : _cancel,
                        isLoading: _cancelling,
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: selected
            ? AppColors.primaryTint(theme.brightness)
            : theme.colorScheme.surface,
        borderRadius: AppRadius.borderLg,
        border: Border.all(
          color: selected ? AppColors.primary : theme.dividerColor,
          width: selected ? 1.6 : 1,
        ),
      ),
      child: Material(
        color: AppColors.transparent,
        borderRadius: AppRadius.borderLg,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.borderLg,
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: Row(
              children: [
                RadioGroup<bool>(
                  groupValue: selected,
                  onChanged: (_) => onTap(),
                  child: Radio<bool>(
                    value: true,
                    activeColor: AppColors.primary,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.titleMedium),
                      if (subtitle != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(subtitle!, style: theme.textTheme.bodyMedium),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// «رسوم التوصيل إلى المنزل» — its own clear amount before the
/// request, separate from the shipment price; the recipient
/// pays only this fee. No price set / no address yet is said
/// plainly, never dressed as free or 0.
class _FeeCard extends StatelessWidget {
  const _FeeCard({
    required this.amount,
    required this.addressChosen,
    this.prepaidBySender = false,
  });

  final double? amount;
  final bool addressChosen;

  /// Sender prepaid at creation/edit: the recipient pays 0 —
  /// «مدفوعة من المرسل» — whatever the district/city fee is.
  final bool prepaidBySender;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final value = Formatters.priceValue(amount);
    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: AppColors.primaryTint(theme.brightness),
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: AppColors.primary, width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                color: AppColors.primary,
                size: 24,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  l10n.homeDeliveryFeeLabel,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                prepaidBySender
                    ? '0 ريال'
                    : value == null
                    ? (addressChosen
                          ? l10n.homeDeliveryFeeUnset
                          : l10n.homeDeliveryFeeChooseAddress)
                    : '$value ريال',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              // Info icon on the left of the card (trailing in
              // RTL); the fee explanation lives in its sheet.
              if (!prepaidBySender)
                InfoExplanationButton(
                  title: l10n.homeDeliveryFeeLabel,
                  body: l10n.homeDeliveryFeeNote,
                ),
            ],
          ),
          if (prepaidBySender) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              l10n.homeDeliveryPaidBySender,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
