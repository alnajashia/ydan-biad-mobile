import 'package:get_it/get_it.dart';

import 'data/pinned_tracking_store.dart';

/// Tracking feature registrations (called from `main`). The pin store
/// is a singleton so the tracking tab and the shipment history always
/// share one pinned set.
void registerTrackingDependencies(GetIt sl) {
  sl.registerLazySingleton<PinnedTrackingStore>(() => PinnedTrackingStore());
}
