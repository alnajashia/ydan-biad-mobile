import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_button.dart';

/// Full-screen map picker (OpenStreetMap via flutter_map — no API
/// key needed). Tap the map (or drag the pin) to choose the pickup
/// location; confirming pops with the selected [LatLng], whose
/// latitude/longitude the wizard stores on the ShipmentDraft.
class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({
    super.key,
    this.initialLatitude,
    this.initialLongitude,
  });

  final double? initialLatitude;
  final double? initialLongitude;

  /// Taiz — the default branch's city — used until the user picks.
  static const defaultCenter = LatLng(13.5782, 44.0216);

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  late LatLng _selected;

  @override
  void initState() {
    super.initState();
    _selected =
        (widget.initialLatitude != null && widget.initialLongitude != null)
        ? LatLng(widget.initialLatitude!, widget.initialLongitude!)
        : MapPickerScreen.defaultCenter;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('تحديد الموقع على الخريطة')),
      body: Stack(
        children: [
          // Maps are LTR surfaces: inside the app's RTL directionality
          // flutter_map offsets its tile layer and leaves part of the
          // screen white, so the map is pinned to LTR here.
          Directionality(
            textDirection: TextDirection.ltr,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: _selected,
                initialZoom: 14,
                onTap: (tapPosition, point) =>
                    setState(() => _selected = point),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'ydan_biad',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _selected,
                      width: 44,
                      height: 44,
                      child: const Icon(
                        Icons.location_on,
                        color: AppColors.primary,
                        size: 44,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          PositionedDirectional(
            start: AppSpacing.page,
            end: AppSpacing.page,
            bottom: AppSpacing.page,
            child: Card(
              child: Padding(
                padding: AppSpacing.cardPadding,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'خط العرض: ${_selected.latitude.toStringAsFixed(6)}',
                      style: theme.textTheme.bodyLarge,
                    ),
                    Text(
                      'خط الطول: ${_selected.longitude.toStringAsFixed(6)}',
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: 'تأكيد الموقع',
                      icon: Icons.check,
                      onPressed: () => Navigator.of(context).pop(_selected),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
