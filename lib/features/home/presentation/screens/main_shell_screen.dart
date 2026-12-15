import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/app_bottom_nav.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../shipment_history/presentation/screens/shipments_history_screen.dart';
import '../../../shipment_lifecycle/presentation/screens/shipment_wizard_screen.dart';
import '../../../tracking/presentation/screens/shipment_tracking_screen.dart';
import 'home_screen.dart';

/// The app shell: Ahmed's four tabs (الرئيسية / شحناتي / تتبع /
/// حسابي) over one bottom bar. Home is his screen; shipments and
/// tracking are the existing features; account is his profile.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _index = widget.initialIndex;

  /// Tab visit history: system back returns to the previous tab
  /// the user was on instead of leaving the app; only at the
  /// first tab with no history does back exit.
  final List<int> _tabHistory = [];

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
    if (context.read<AuthCubit>().isGuest) {
      context.showSnackBar(context.l10n.guestCreateShipmentBlocked);
      _goTo(3);
      return;
    }
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const ShipmentWizardScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tabHistory.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onSystemBack();
      },
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            HomeScreen(onCreateShipment: _createShipment),
            ShipmentsHistoryScreen(onNavTap: _goTo),
            ShipmentTrackingScreen(onNavTap: _goTo),
            const ProfileScreen(),
          ],
        ),
        bottomNavigationBar: AppBottomNav(currentIndex: _index, onTap: _goTo),
      ),
    );
  }
}
