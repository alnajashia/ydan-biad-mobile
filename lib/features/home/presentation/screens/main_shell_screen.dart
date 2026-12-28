import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../shipment_history/presentation/screens/shipments_history_screen.dart';
import '../../../shipment_lifecycle/presentation/screens/shipment_wizard_screen.dart';
import '../../../tracking/presentation/screens/shipment_tracking_screen.dart';
import 'home_screen.dart';

/// The app shell: Ahmed's four tabs (الرئيسية / شحناتي / تتبع /
/// حسابي) over one bottom bar.
///
/// Pending activation: the same normal shell (tabs +
/// notifications bell) with a pending banner, and every tab's
/// content/actions disabled except notifications, the
/// account-edit request and the saved «المنزل» address (those
/// live on the account tab). Resuming the app re-reads the
/// profile, so activation unlocks without signing in again.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen>
    with WidgetsBindingObserver {
  late int _index = widget.initialIndex;

  final _historyKey = GlobalKey<ShipmentsHistoryScreenState>();
  final _trackingKey = GlobalKey<ShipmentTrackingScreenState>();

  /// Tab visit history: system back returns to the previous tab
  /// the user was on instead of leaving the app; only at the
  /// first tab with no history does back exit.
  final List<int> _tabHistory = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // The admin may have activated the account while the app
      // was away: refresh unlocks the shell in place.
      context.read<AuthCubit>().refreshProfile();
    }
  }

  void _goTo(int index) {
    if (index == _index) return;
    setState(() {
      _tabHistory.add(_index);
      _index = index;
    });
  }

  void _onSystemBack() {
    if (_tabHistory.isEmpty) return;
    setState(() => _index = _tabHistory.removeLast());
  }

  void _createShipment() {
    if (context.read<AuthCubit>().isPendingActivation) return;
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ShipmentWizardScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, authState) {
        final pending =
            authState is AuthAuthenticated &&
            authState.user.isPendingActivation;
        return PopScope(
          canPop: _tabHistory.isEmpty,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _onSystemBack();
          },
          child: Scaffold(
            body: Column(
              children: [
                if (pending) const _PendingActivationBanner(),
                Expanded(
                  child: IndexedStack(
                    index: _index,
                    children: [
                      HomeScreen(onCreateShipment: _createShipment),
                      _disabledWhenPending(
                        pending,
                        ShipmentsHistoryScreen(
                          key: _historyKey,
                          onNavTap: _goTo,
                        ),
                      ),
                      _disabledWhenPending(
                        pending,
                        ShipmentTrackingScreen(
                          key: _trackingKey,
                          onNavTap: _goTo,
                        ),
                      ),
                      const ProfileScreen(),
                    ],
                  ),
                ),
              ],
            ),
            bottomNavigationBar: AppBottomNav(
              currentIndex: _index,
              onTap: _goTo,
              // Separate circular action beside the pill bar:
              // Home creates a shipment, Shipments/Tracking
              // focus their search, Account has none. Pending
              // activation disables it (greyed, untappable).
              actionIcon: switch (_index) {
                0 => Icons.add_rounded,
                1 || 2 => Icons.search,
                _ => null,
              },
              actionTooltip: switch (_index) {
                0 => context.l10n.homeCreateShipment,
                1 => context.l10n.histSearch,
                2 => context.l10n.trackingSearchHint,
                _ => null,
              },
              actionEnabled: !pending,
              onAction: switch (_index) {
                0 => _createShipment,
                1 => () => _historyKey.currentState?.focusSearch(),
                2 => () => _trackingKey.currentState?.focusSearch(),
                _ => null,
              },
            ),
          ),
        );
      },
    );
  }

  /// A tab whose whole content is inert while pending: visible
  /// (the normal shell) but greyed and untappable.
  Widget _disabledWhenPending(bool pending, Widget child) {
    if (!pending) return child;
    return AbsorbPointer(child: Opacity(opacity: 0.45, child: child));
  }
}

class _PendingActivationBanner extends StatelessWidget {
  const _PendingActivationBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      bottom: false,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.page,
          AppSpacing.md,
          AppSpacing.page,
          0,
        ),
        padding: AppSpacing.cardPadding,
        decoration: BoxDecoration(
          color: AppColors.warningLight,
          borderRadius: AppRadius.borderLg,
          border: Border.all(color: AppColors.warning),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.hourglass_top_outlined, color: AppColors.warning),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.pendingActivationTitle,
                    style: context.textTheme.titleMedium?.copyWith(
                      color: AppColors.warning,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.pendingActivationBody,
                    style: context.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
