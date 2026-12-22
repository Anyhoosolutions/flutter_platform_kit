import 'dart:convert';

import 'package:anyhoo_address_search_models/anyhoo_address_search_models.dart';
import 'package:anyhoo_quota_functions/anyhoo_quota_functions.dart';
import 'package:firebase_functions/logger.dart';
import 'package:shelf/shelf.dart';

/// The quota type charged per search.
const geocodingQuotaType = 'geocoding';

/// Defaults used when seeding `quotaConfig/geocoding` for the first time.
///
/// Geoapify's free tier allows 3,000 requests per day.
const geocodingDefaultConfig = QuotaConfig(
  type: geocodingQuotaType,
  globalLimit: 3000,
  defaultUserLimit: 100,
  period: QuotaPeriod.daily,
);

typedef AddressSearch = Future<List<GeocodingResult>> Function(String query);

/// Charges one unit of the `geocoding` quota for [uid]. Throws [QuotaException] when denied.
typedef ConsumeGeocodingQuota = Future<void> Function(String uid);

/// Charges the `geocoding` quota, then runs the search.
///
/// Quota is charged before the provider call because every Geoapify request
/// counts against its limit, including ones that find nothing.
class AddressSearchService {
  AddressSearchService({required this.consumeQuota, required this.search});

  final ConsumeGeocodingQuota consumeQuota;
  final AddressSearch search;

  Future<List<GeocodingResult>> run({
    required String uid,
    required String query,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(query, 'query', 'is required');
    }
    await consumeQuota(uid);
    return search(trimmed);
  }
}

/// [ConsumeGeocodingQuota] backed by [QuotaService], seeding [geocodingDefaultConfig].
ConsumeGeocodingQuota quotaServiceConsumer(QuotaService quotaService) {
  return (uid) async {
    final consumption = await quotaService.consume(
      type: geocodingQuotaType,
      uid: uid,
      seedIfMissing: geocodingDefaultConfig,
    );
    logger.info('searchAddresses: quota consumed', {
      'uid': uid,
      'period': consumption.period,
      'userCount': consumption.userCount,
      'userLimit': consumption.userLimit,
      'globalCount': consumption.globalCount,
      'globalLimit': consumption.globalLimit,
    });
  };
}

/// HTTP handler for `searchAddresses`.
///
/// Request: `POST {"query": "..."}` with `Authorization: Bearer <Firebase ID token>`.
/// Response: `200 {"results": [{displayName, latitude, longitude}]}`, or
/// `{"error", "reason"?}` with 400, 401, 405, 429 (user limit / disabled),
/// 503 (global limit) or 502 (provider failure).
Future<Response> handleSearchAddresses(
  Request request, {
  required Future<String?> Function(Request request) authenticate,
  required AddressSearchService service,
}) async {
  if (request.method != 'POST') {
    return Response(405);
  }

  final uid = await authenticate(request);
  if (uid == null) {
    return _json(401, {'error': 'Sign in required to search addresses'});
  }

  final String? query;
  try {
    final body = jsonDecode(await request.readAsString());
    query = body is Map ? body['query'] as String? : null;
  } catch (_) {
    return _json(400, {'error': 'Expected a JSON body with a query field'});
  }
  if (query == null || query.trim().isEmpty) {
    return _json(400, {'error': 'query is required'});
  }

  try {
    final results = await service.run(uid: uid, query: query);
    return _json(200, AddressSearchResponse(results: results).toJson());
  } on QuotaException catch (e) {
    logger.warn('searchAddresses: quota denied', {
      'uid': uid,
      'reason': e.reason.name,
      'message': e.message,
    });
    final status = e.reason == QuotaDenialReason.globalLimit ? 503 : 429;
    return _json(status, {'error': e.message, 'reason': e.reason.name});
  } catch (e, stackTrace) {
    logger.error('searchAddresses: failed', {
      'uid': uid,
      'error': e.toString(),
      'stackTrace': stackTrace.toString(),
    });
    return _json(502, {'error': 'Address search failed'});
  }
}

Response _json(int status, Map<String, Object?> body) {
  return Response(
    status,
    body: jsonEncode(body),
    headers: {'content-type': 'application/json'},
  );
}
