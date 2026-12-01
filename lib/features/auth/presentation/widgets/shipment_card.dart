import 'package:flutter/material.dart';
import 'package:mjr_prjct/core/theme/app_colors.dart';
import 'package:mjr_prjct/features/auth/presentation/widgets/shipment_status.dart';

class ShipmentCard extends StatelessWidget {
  const ShipmentCard({
    super.key,
    required this.id,
    required this.route,
    required this.status,
  });

  final String id;
  final String route;
  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textStyles = theme.textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'شحنة #$id',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(route, style: const TextStyle(color: Colors.grey)),
            ],
          ),
          const Spacer(),
          ShipmentStatus(status: 'في الطريق'),
        ],
      ),
    );
  }
}
