import '../config/app_config.dart';

/// A plan shown on the paywall.
class Plan {
  const Plan({
    required this.id,
    required this.name,
    required this.price,
    required this.note,
  });
  final String id;
  final String name;
  final String price;
  final String note;
}

/// The seam for in-app purchases (RevenueCat later).
///
/// While [paywallEnabled] is false the app uses [FreePurchaseService]:
/// everything is unlocked and no store code runs.
abstract class PurchaseService {
  bool get isPro;
  Future<List<Plan>> plans();
  Future<bool> buy(String planId);
  Future<bool> restore();
}

class FreePurchaseService implements PurchaseService {
  const FreePurchaseService();

  @override
  bool get isPro => !paywallEnabled;

  @override
  Future<List<Plan>> plans() async => const [];

  @override
  Future<bool> buy(String planId) async => false;

  @override
  Future<bool> restore() async => false;
}
