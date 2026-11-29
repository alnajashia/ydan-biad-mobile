import 'package:get_it/get_it.dart';

import 'presentation/cubit/shipment_wizard_cubit.dart';

/// Registers the shipment lifecycle feature's dependencies.
/// The wizard cubit is also created directly by its screen, so this
/// registration serves other entry points (deep links, home tiles).
void registerShipmentLifecycleDependencies(GetIt sl) {
  sl.registerFactory(() => ShipmentWizardCubit());
}
