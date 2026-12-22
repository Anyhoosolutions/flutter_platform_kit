import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:anyhoo_quota_functions/src/quota_types.dart';
import 'package:firebase_functions/logger.dart';

/// Enforces per-user and global quotas (daily or monthly, per config) before billable work.
///
/// **Not atomic.** [consume] reads the counters, checks them and writes them back without a
/// transaction, because [DocumentStore] has none. Requests that arrive at the same moment can all read
/// the same count and all pass, so a limit can be exceeded by about the number of requests in flight.
/// The document layout is the one the transactional version used, so a store with transactions can
/// replace this later without migrating data.
class QuotaService {
  QuotaService({required this.store});

  final DocumentStore store;

  /// UTC period key for [period]: `YYYY-MM-DD` (daily) or `YYYY-MM` (monthly).
  static String periodKey([
    DateTime? now,
    QuotaPeriod period = QuotaPeriod.monthly,
  ]) {
    return period.keyFor(now ?? DateTime.now().toUtc());
  }

  static String configPath(String type) => 'quotaConfig/$type';

  static String globalPath(String type, String period) =>
      'quotaGlobal/${type}_$period';

  static String userPath(String uid, String type, String period) =>
      'quotaUser/${uid}_${type}_$period';

  /// Ensures config exists (seeds defaults once), then checks and increments.
  ///
  /// [amount] is how many units to charge (e.g. one per OCR'd image). Must be >= 1.
  ///
  /// [enforceUserLimit] is false for system callers such as the scheduler: they
  /// still count towards, and are stopped by, the global limit.
  Future<QuotaConsumption> consume({
    required String type,
    required String uid,
    QuotaConfig? seedIfMissing,
    DateTime? now,
    int amount = 1,
    bool enforceUserLimit = true,
  }) async {
    if (amount < 1) {
      throw ArgumentError.value(amount, 'amount', 'must be >= 1');
    }

    final config = await _loadOrSeedConfig(type, seedIfMissing: seedIfMissing);
    final period = periodKey(now, config.period);

    if (!config.enabled) {
      throw QuotaException(
        QuotaDenialReason.disabled,
        'Quota type "$type" is disabled',
      );
    }

    final userDoc = userPath(uid, type, period);
    final globalDoc = globalPath(type, period);

    final userData = await store.getData(userDoc) ?? <String, dynamic>{};
    final globalData = await store.getData(globalDoc) ?? <String, dynamic>{};

    final userLimit =
        (userData['limitOverride'] as num?)?.toInt() ?? config.defaultUserLimit;
    final userCount = (userData['count'] as num?)?.toInt() ?? 0;
    final globalCount = (globalData['count'] as num?)?.toInt() ?? 0;

    if (enforceUserLimit && userCount + amount > userLimit) {
      throw QuotaException(
        QuotaDenialReason.userLimit,
        '${_label(config.period)} user limit reached for $type ($userLimit).',
      );
    }
    if (globalCount + amount > config.globalLimit) {
      throw QuotaException(
        QuotaDenialReason.globalLimit,
        '${_label(config.period)} global limit reached for $type (${config.globalLimit}).',
      );
    }

    final nextUser = userCount + amount;
    final nextGlobal = globalCount + amount;
    final updatedAt = (now ?? DateTime.now().toUtc()).toIso8601String();

    await store.setDocument(userDoc, {
      'uid': uid,
      'type': type,
      'period': period,
      'count': nextUser,
      if (userData['limitOverride'] != null)
        'limitOverride': userData['limitOverride'],
      'updatedAt': updatedAt,
    });
    await store.setDocument(globalDoc, {
      'type': type,
      'period': period,
      'count': nextGlobal,
      'updatedAt': updatedAt,
    });

    return QuotaConsumption(
      type: type,
      period: period,
      userCount: nextUser,
      userLimit: userLimit,
      globalCount: nextGlobal,
      globalLimit: config.globalLimit,
    );
  }

  Future<QuotaConfig> _loadOrSeedConfig(
    String type, {
    QuotaConfig? seedIfMissing,
  }) async {
    final path = configPath(type);
    final data = await store.getData(path);
    if (data != null) {
      return QuotaConfig.fromJson(type, Map<String, dynamic>.from(data));
    }

    final seed = seedIfMissing;
    if (seed == null) {
      throw StateError('quotaConfig/$type is missing');
    }

    logger.warn('quota: seeding default config', {
      'type': type,
      'period': seed.period.name,
      'globalLimit': seed.globalLimit,
      'defaultUserLimit': seed.defaultUserLimit,
    });
    try {
      await store.createDocument(path, {
        ...seed.toJson(),
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      });
      return seed;
    } catch (e) {
      // Another request may have seeded first.
      final raced = await store.getData(path);
      if (raced != null) {
        return QuotaConfig.fromJson(type, Map<String, dynamic>.from(raced));
      }
      rethrow;
    }
  }

  static String _label(QuotaPeriod period) => switch (period) {
    QuotaPeriod.daily => 'Daily',
    QuotaPeriod.monthly => 'Monthly',
  };
}
