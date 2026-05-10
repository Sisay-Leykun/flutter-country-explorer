import '../models/country.dart';

/// In-memory cache for country list data with a 5-minute time-to-live (TTL).
///
/// Bonus requirement: cache the last successful API response in memory with a
/// TTL of 5 minutes. On re-launch within TTL, show cached data instantly while
/// refreshing in the background. A visible "Cached" badge is shown when data
/// is served from cache.
class CountryCache {
  CountryCache._();
  static final CountryCache instance = CountryCache._();

  static const Duration _ttl = Duration(minutes: 5);

  List<Country>? _cachedCountries;
  DateTime? _cachedAt;

  /// Returns true when cached data exists and is still within the TTL window.
  bool get isValid {
    if (_cachedCountries == null || _cachedAt == null) return false;
    return DateTime.now().difference(_cachedAt!) < _ttl;
  }

  /// Returns the cached list, or null if the cache is empty or expired.
  List<Country>? get countries => isValid ? _cachedCountries : null;

  /// Stores [countries] in the cache and records the current timestamp.
  void store(List<Country> countries) {
    _cachedCountries = List.unmodifiable(countries);
    _cachedAt = DateTime.now();
  }

  /// Remaining TTL as a human-readable string (e.g. "4m 32s").
  String get remainingTtl {
    if (!isValid) return '0s';
    final remaining = _ttl - DateTime.now().difference(_cachedAt!);
    final minutes = remaining.inMinutes;
    final seconds = remaining.inSeconds % 60;
    if (minutes > 0) return '${minutes}m ${seconds}s';
    return '${seconds}s';
  }

  /// Invalidates the cache immediately (useful for forced refresh).
  void invalidate() {
    _cachedCountries = null;
    _cachedAt = null;
  }
}
