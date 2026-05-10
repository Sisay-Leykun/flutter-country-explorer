import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../models/country.dart';
import '../services/api_exception.dart';
import '../services/country_api_service.dart';
import 'detail_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final CountryApiService _apiService = CountryApiService();
  final TextEditingController _controller = TextEditingController();

  // Debounce timer — calls API 400 ms after user stops typing
  Timer? _debounce;

  List<Country> _results = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasSearched = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      if (mounted) {
        setState(() {
          _results = [];
          _errorMessage = null;
          _hasSearched = false;
          _isLoading = false;
        });
      }
      return;
    }

    setState(() => _isLoading = true);

    _debounce = Timer(const Duration(milliseconds: 400), () {
      _performSearch(query.trim());
    });
  }

  Future<void> _performSearch(String query) async {
    try {
      final results = await _apiService.searchByName(query);
      if (!mounted) return;
      setState(() {
        _results = results..sort((a, b) => a.commonName.compareTo(b.commonName));
        _errorMessage = null;
        _isLoading = false;
        _hasSearched = true;
      });
    } on SocketException {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'No internet connection. Please check your network.';
        _isLoading = false;
        _hasSearched = true;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Request timed out. Please try again.';
        _isLoading = false;
        _hasSearched = true;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      // 404 from this API means no countries matched
      setState(() {
        _errorMessage = e.statusCode == 404
            ? null
            : 'Server error ${e.statusCode}: ${e.message}';
        _results = [];
        _isLoading = false;
        _hasSearched = true;
      });
    } on FormatException {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unexpected data format received.';
        _isLoading = false;
        _hasSearched = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'An unexpected error occurred: ${e.toString()}';
        _isLoading = false;
        _hasSearched = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: _onSearchChanged,
          style: const TextStyle(fontSize: 16),
          decoration: const InputDecoration(
            hintText: 'Search countries…',
            border: InputBorder.none,
          ),
        ),
        actions: [
          if (_controller.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _controller.clear();
                _onSearchChanged('');
              },
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _performSearch(_controller.text.trim()),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (!_hasSearched) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.travel_explore, size: 72, color: Colors.grey),
            SizedBox(height: 12),
            Text(
              'Type a country name to search',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    if (_results.isEmpty) {
      return const Center(child: Text('No countries matched your search.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _results.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final country = _results[index];
        return ListTile(
          leading: country.flagPng.isNotEmpty
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Image.network(
                    country.flagPng,
                    width: 48,
                    height: 32,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Text(
                      country.flagEmoji,
                      style: const TextStyle(fontSize: 28),
                    ),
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
      },
    );
  }
}
