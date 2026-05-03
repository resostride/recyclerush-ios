/// Represents a subscription plan available for purchase.
class SubscriptionPlan {
  final String id;
  final String name;
  final String description;
  final double priceUsd;
  final String duration; // 'monthly' | 'yearly'
  final int trialDays;
  final bool isActive;
  final String? storeProductIdAndroid;
  final String? storeProductIdIos;

  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.description,
    required this.priceUsd,
    required this.duration,
    this.trialDays = 0,
    this.isActive = true,
    this.storeProductIdAndroid,
    this.storeProductIdIos,
  });

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    return SubscriptionPlan(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      priceUsd: (json['price_usd'] as num).toDouble(),
      duration: json['duration'] as String,
      trialDays: json['trial_days'] as int? ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      storeProductIdAndroid: json['store_product_id_android'] as String?,
      storeProductIdIos: json['store_product_id_ios'] as String?,
    );
  }

  /// Formatted price string for UI display.
  String get priceLabel => '\$${priceUsd.toStringAsFixed(2)}';

  /// Human-friendly period label.
  String get periodLabel => duration == 'yearly' ? '/ year' : '/ month';

  /// Whether this plan offers a free trial.
  bool get hasTrial => trialDays > 0;

  /// Trial description for UI.
  String get trialLabel => hasTrial ? '$trialDays-day free trial' : '';

  /// Savings percentage when compared to the equivalent monthly plan.
  /// Only meaningful for yearly plans.
  String? savingsLabel(SubscriptionPlan? monthlyPlan) {
    if (duration != 'yearly' || monthlyPlan == null) return null;
    final monthlyTotal = monthlyPlan.priceUsd * 12;
    if (monthlyTotal <= 0) return null;
    final savings = ((monthlyTotal - priceUsd) / monthlyTotal * 100).round();
    return savings > 0 ? 'Save $savings%' : null;
  }
}
