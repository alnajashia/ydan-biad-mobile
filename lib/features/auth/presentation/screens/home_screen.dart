// lib/features/home/presentation/home_screen.dart
import 'package:flutter/material.dart';
import 'package:mjr_prjct/features/auth/presentation/screens/profile_screen.dart';
import 'package:mjr_prjct/features/auth/presentation/widgets/shipment_card.dart';
import 'package:mjr_prjct/features/auth/presentation/widgets/stat_card.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F7F7),
        body: _selectedIndex == 0
            ? _buildHome()
            : _selectedIndex == 3
            ? ProfileScreen()
            : Center(
                child: Text(
                  _selectedIndex == 1
                      ? 'شحناتي — قريباً'
                      : _selectedIndex == 2
                      ? 'تتبع — قريباً'
                      : 'حسابي — قريباً',
                  style: const TextStyle(fontSize: 18),
                ),
              ),
        bottomNavigationBar: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: _selectedIndex,
          selectedItemColor: colors.primary,
          unselectedItemColor: Colors.grey,
          onTap: (index) {
            setState(() => _selectedIndex = index);
          },
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
            BottomNavigationBarItem(
              icon: Icon(Icons.inventory_2_outlined),
              label: 'شحناتي',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.gps_fixed), label: 'تتبع'),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              label: 'حسابي',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHome() {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textStyles = theme.textTheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top: name on the right, info icon on the left
            Row(
              children: [
                Text('حسن العباسي', style: textStyles.headlineSmall),
                const Spacer(),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.primary),
                  ),
                  child: Center(child: Text("أ")),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Hero card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1E6),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'شحناتك بأمان وسرعة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'أرسل واستلم بسهولة بين جميع المحافظات',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        // TODO: go to Create Shipment screen
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'إنشاء شحنة جديدة',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Stats: 3 - 1 - 5
            const Row(
              children: [
                Expanded(
                  child: StatCard(count: '3', label: 'قيد الشحن'),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: StatCard(count: '1', label: 'في الفرع'),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: StatCard(count: '5', label: 'تم التسليم'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Prices banner
            InkWell(
              onTap: () {
                // TODO: go to Shipping Prices screen
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE8D6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(PhosphorIcons.moneyWavy(), color: colors.primary),
                        const SizedBox(height: 4),
                        Text(
                          'اسعار الشحن',
                          style: TextStyle(
                            color: colors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    Icon(Icons.chevron_right, color: colors.primary, size: 28),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              'أحدث الشحنات',
              textAlign: TextAlign.right,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            const ShipmentCard(
              id: '1028',
              route: 'صنعاء ← تعز',
              status: 'في الطريق',
            ),
            const SizedBox(height: 12),

            const ShipmentCard(
              id: '1025',
              route: 'عدن ← صنعاء',
              status: 'تم التسليم',
            ),
          ],
        ),
      ),
    );
  }
}
