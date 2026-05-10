import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../models/country.dart';
import '../services/api_exception.dart';
import '../services/country_api_service.dart';

class DetailScreen extends StatefulWidget {
  final String alpha3Code;

  const DetailScreen({super.key, required this.alpha3Code});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  final CountryApiService _apiService = CountryApiService();
  late Future<Country> _countryFuture;

  @override
  void initState() {
    super.initState();
    _loadCountry();
  }

  void _loadCountry() {
    setState(() {
      _countryFuture = _apiService.fetchByCode(widget.alpha3Code);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<Country>(
        future: _countryFuture,
        builder: (context, snapshot) {
          // ── Loading ────────────────────────────────────────────────────
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          // ── Error ──────────────────────────────────────────────────────
          if (snapshot.hasError) {
            return Scaffold(
              appBar: AppBar(title: const Text('Error')),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.wifi_off, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage(snapshot.error),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: _loadCountry,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          // ── No data ────────────────────────────────────────────────────
          if (!snapshot.hasData) {
            return Scaffold(
              appBar: AppBar(),
              body: const Center(child: Text('No country data available.')),
            );
          }

          // ── Data ───────────────────────────────────────────────────────
          final country = snapshot.data!;
          return _CountryDetail(country: country);
        },
      ),
    );
  }

  String _errorMessage(Object? error) {
    if (error is SocketException) {
      return 'No internet connection. Please check your network and try again.';
    } else if (error is TimeoutException) {
      return 'Request timed out. Please try again.';
    } else if (error is ApiException) {
      return 'Server error ${error.statusCode}: ${error.message}';
    } else if (error is FormatException) {
      return 'Unexpected data format received.';
    }
    return 'An unexpected error occurred: ${error.toString()}';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Country detail body
// ─────────────────────────────────────────────────────────────────────────────

class _CountryDetail extends StatelessWidget {
  final Country country;
  const _CountryDetail({required this.country});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 220,
          pinned: true,
          flexibleSpace: FlexibleSpaceBar(
            title: Text(
              country.commonName,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                shadows: [Shadow(blurRadius: 4, color: Colors.black54)],
              ),
            ),
            background: Stack(
              fit: StackFit.expand,
              children: [
                if (country.flagPng.isNotEmpty)
                  Image.network(
                    country.flagPng,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: colorScheme.primaryContainer,
                      alignment: Alignment.center,
                      child: Text(
                        country.flagEmoji,
                        style: const TextStyle(fontSize: 80),
                      ),
                    ),
                  )
                else
                  Container(
                    color: colorScheme.primaryContainer,
                    alignment: Alignment.center,
                    child: Text(
                      country.flagEmoji,
                      style: const TextStyle(fontSize: 80),
                    ),
                  ),
                // Gradient overlay for readability
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Colors.black54],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Text(
                country.officialName,
                style: textTheme.bodyMedium?.copyWith(color: Colors.grey),
              ),
              const SizedBox(height: 24),
              _InfoSection(
                title: 'Geography',
                rows: [
                  _InfoRow(label: 'Region', value: country.region),
                  _InfoRow(label: 'Subregion', value: country.subregion),
                  _InfoRow(
                    label: 'Area',
                    value:
                        '${country.area.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')} km²',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _InfoSection(
                title: 'People',
                rows: [
                  _InfoRow(label: 'Capital', value: country.capital),
                  _InfoRow(
                    label: 'Population',
                    value: _formatNumber(country.population),
                  ),
                  _InfoRow(
                    label: 'Languages',
                    value: country.languages.isEmpty
                        ? 'N/A'
                        : country.languages.join(', '),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _InfoSection(
                title: 'Economy',
                rows: [
                  _InfoRow(
                    label: 'Currencies',
                    value: country.currencies.isEmpty
                        ? 'N/A'
                        : country.currencies.join(', '),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _InfoSection(
                title: 'Time',
                rows: [
                  _InfoRow(
                    label: 'Timezones',
                    value: country.timezones.isEmpty
                        ? 'N/A'
                        : country.timezones.join(', '),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _InfoSection(
                title: 'Codes',
                rows: [
                  _InfoRow(label: 'ISO Alpha-3', value: country.alpha3Code),
                ],
              ),
              const SizedBox(height: 32),
            ]),
          ),
        ),
      ],
    );
  }

  String _formatNumber(int number) {
    return number
        .toString()
        .replaceAllMapped(
          RegExp(r'(\d)(?=(\d{3})+$)'),
          (m) => '${m[1]},',
        );
  }
}

class _InfoSection extends StatelessWidget {
  final String title;
  final List<_InfoRow> rows;

  const _InfoSection({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
            ),
            const Divider(),
            ...rows,
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
