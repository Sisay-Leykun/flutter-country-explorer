import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../models/country.dart';
import '../services/api_exception.dart';
import '../services/country_api_service.dart';
import '../services/country_cache.dart';
import 'search_screen.dart';
import 'detail_screen.dart';

/// Number of countries shown per page (pagination bonus requirement).
const int _kPageSize = 20;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final CountryApiService _apiService = CountryApiService();
  final CountryCache _cache = CountryCache.instance;
  final ScrollController _scrollController = ScrollController();

  // ── State ──────────────────────────────────────────────────────────────────
  List<Country> _allCountries = [];
  List<Country> _displayedCountries = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isServedFromCache = false;
  String? _errorMessage;

  // ── Lifecycle ──────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadCountries();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // ── Data loading ───────────────────────────────────────────────────────────

  Future<void> _loadCountries({bool forceRefresh = false}) async {
    if (forceRefresh) _cache.invalidate();

    // Cache hit: show instantly then silently refresh in background
    final cached = _cache.countries;
    if (cached != null && !forceRefresh) {
      if (!mounted) return;
      setState(() {
        _allCountries = cached;
        _displayedCountries = cached.take(_kPageSize).toList();
        _isServedFromCache = true;
        _isLoading = false;
        _errorMessage = null;
      });
      _refreshInBackground();
      return;
    }

    // Cache miss: full loading state
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _isServedFromCache = false;
    });

    await _fetchAndStore();
  }

  Future<void> _fetchAndStore() async {
    try {
      final countries = await _apiService.fetchAllCountries();
      final sorted = countries..sort((a, b) => a.commonName.compareTo(b.commonName));
      _cache.store(sorted);
      if (!mounted) return;
      setState(() {
        _allCountries = sorted;
        _displayedCountries = sorted.take(_kPageSize).toList();
        _isLoading = false;
        _isServedFromCache = false;
        _errorMessage = null;
      });
    } on SocketException {
      if (!mounted) return;
      setState(() { _isLoading = false; _errorMessage = 'No internet connection. Please check your network and try again.'; });
    } on TimeoutException {
      if (!mounted) return;
      setState(() { _isLoading = false; _errorMessage = 'Request timed out. Please try again.'; });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() { _isLoading = false; _errorMessage = 'Server error ${e.statusCode}: ${e.message}'; });
    } on FormatException {
      if (!mounted) return;
      setState(() { _isLoading = false; _errorMessage = 'Unexpected data format received.'; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _isLoading = false; _errorMessage = 'An unexpected error occurred: ${e.toString()}'; });
    }
  }

  Future<void> _refreshInBackground() async {
    try {
      final countries = await _apiService.fetchAllCountries();
      final sorted = countries..sort((a, b) => a.commonName.compareTo(b.commonName));
      _cache.store(sorted);
      if (!mounted) return;
      final currentCount = _displayedCountries.length;
      setState(() {
        _allCountries = sorted;
        _displayedCountries = sorted.take(currentCount).toList();
        _isServedFromCache = false;
      });
    } catch (_) {
      // Background refresh failure is silent — cached data remains visible
    }
  }

  // ── Pagination ─────────────────────────────────────────────────────────────

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadNextPage();
    }
  }

  bool get _hasMorePages => _displayedCountries.length < _allCountries.length;

  Future<void> _loadNextPage() async {
    if (_isLoadingMore || !_hasMorePages) return;
    if (!mounted) return;
    setState(() => _isLoadingMore = true);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    final nextEnd = (_displayedCountries.length + _kPageSize).clamp(0, _allCountries.length);
    setState(() {
      _displayedCountries = _allCountries.sublist(0, nextEnd);
      _isLoadingMore = false;
    });
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text('Country Explorer'),
        actions: [
          if (_isServedFromCache)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Chip(
                avatar: const Icon(Icons.cached, size: 16),
                label: const Text('Cached'),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                backgroundColor: colorScheme.secondaryContainer,
                labelStyle: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Search countries',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Force refresh',
            onPressed: () => _loadCountries(forceRefresh: true),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading countries…'),
          ],
        ),
      );
    }

    if (_errorMessage != null && _allCountries.isEmpty) {
      return _ErrorView(
        message: _errorMessage!,
        onRetry: () => _loadCountries(forceRefresh: true),
      );
    }

    if (_allCountries.isEmpty) {
      return const Center(child: Text('No countries found.'));
    }

    return Column(
      children: [
        if (_errorMessage != null)
          MaterialBanner(
            content: Text(_errorMessage!),
            leading: const Icon(Icons.warning_amber),
            actions: [
              TextButton(
                onPressed: () => setState(() => _errorMessage = null),
                child: const Text('Dismiss'),
              ),
              TextButton(
                onPressed: () => _loadCountries(forceRefresh: true),
                child: const Text('Retry'),
              ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Row(
            children: [
              Text(
                'Showing ${_displayedCountries.length} of ${_allCountries.length} countries',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                    ),
              ),
              const Spacer(),
              if (_isServedFromCache)
                Text(
                  'Cache expires in ${_cache.remainingTtl}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            controller: _scrollController,
            padding: const EdgeInsets.only(bottom: 16),
            itemCount: _displayedCountries.length + (_hasMorePages ? 1 : 0),
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              if (index == _displayedCountries.length) {
                return _LoadMoreRow(
                  isLoading: _isLoadingMore,
                  onLoadMore: _loadNextPage,
                );
              }
              return _CountryTile(country: _displayedCountries[index]);
            },
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Country list tile
// ─────────────────────────────────────────────────────────────────────────────

class _CountryTile extends StatelessWidget {
  final Country country;
  const _CountryTile({required this.country});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: country.flagPng.isNotEmpty
          ? ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Image.network(
                country.flagPng,
                width: 48,
                height: 32,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    Text(country.flagEmoji, style: const TextStyle(fontSize: 28)),
              ),
            )
          : Text(country.flagEmoji, style: const TextStyle(fontSize: 28)),
      title: Text(
        country.commonName,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text('${country.region} · ${country.capital}'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DetailScreen(alpha3Code: country.alpha3Code),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Load-more row (pagination footer)
// ─────────────────────────────────────────────────────────────────────────────

class _LoadMoreRow extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onLoadMore;

  const _LoadMoreRow({required this.isLoading, required this.onLoadMore});

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: OutlinedButton.icon(
          onPressed: onLoadMore,
          icon: const Icon(Icons.expand_more),
          label: const Text('Load more'),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Full-screen error view
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
