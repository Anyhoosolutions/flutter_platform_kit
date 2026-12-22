/// How long a quota window lasts. Windows are UTC calendar days or months.
enum QuotaPeriod {
  daily,
  monthly;

  /// Throws [ArgumentError] for anything but `daily` or `monthly`, including a
  /// missing value, so a mistyped `quotaConfig` document fails loudly instead
  /// of silently counting per month.
  static QuotaPeriod fromName(Object? value) {
    return switch (value) {
      'daily' => QuotaPeriod.daily,
      'monthly' => QuotaPeriod.monthly,
      _ => throw ArgumentError.value(
        value,
        'period',
        'must be "daily" or "monthly"',
      ),
    };
  }

  /// `YYYY-MM-DD` for [daily], `YYYY-MM` for [monthly], in UTC.
  String keyFor(DateTime now) {
    final value = now.toUtc();
    final month = value.month.toString().padLeft(2, '0');
    final yearMonth = '${value.year}-$month';
    return switch (this) {
      QuotaPeriod.daily => '$yearMonth-${value.day.toString().padLeft(2, '0')}',
      QuotaPeriod.monthly => yearMonth,
    };
  }
}

class QuotaConfig {
  const QuotaConfig({
    required this.type,
    required this.globalLimit,
    required this.defaultUserLimit,
    this.period = QuotaPeriod.monthly,
    this.enabled = true,
  });

  final String type;

  /// Max units for all users together in one [period].
  final int globalLimit;

  /// Max units per user in one [period], unless the user document has `limitOverride`.
  final int defaultUserLimit;
  final QuotaPeriod period;
  final bool enabled;

  Map<String, Object?> toJson() => {
    'type': type,
    'globalLimit': globalLimit,
    'defaultUserLimit': defaultUserLimit,
    'period': period.name,
    'enabled': enabled,
  };

  /// Also reads the older `monthlyLimitGlobal` / `defaultUserMonthlyLimit` keys
  /// so config documents seeded before [period] existed keep working.
  factory QuotaConfig.fromJson(String type, Map<String, dynamic> json) {
    int readInt(String key, String legacyKey) =>
        ((json[key] ?? json[legacyKey]) as num?)?.toInt() ?? 0;

    return QuotaConfig(
      type: type,
      globalLimit: readInt('globalLimit', 'monthlyLimitGlobal'),
      defaultUserLimit: readInt('defaultUserLimit', 'defaultUserMonthlyLimit'),
      period: QuotaPeriod.fromName(json['period']),
      enabled: json['enabled'] as bool? ?? true,
    );
  }
}

enum QuotaDenialReason { disabled, userLimit, globalLimit }

class QuotaException implements Exception {
  QuotaException(this.reason, this.message);

  final QuotaDenialReason reason;
  final String message;

  @override
  String toString() => message;
}

class QuotaConsumption {
  const QuotaConsumption({
    required this.type,
    required this.period,
    required this.userCount,
    required this.userLimit,
    required this.globalCount,
    required this.globalLimit,
  });

  final String type;

  /// The period key, for example `2026-11` or `2026-11-13`.
  final String period;
  final int userCount;
  final int userLimit;
  final int globalCount;
  final int globalLimit;
}
