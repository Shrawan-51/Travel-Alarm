import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/alarm_model.dart';
import '../providers/alarm_provider.dart';
import '../services/geo_search_service.dart';
import '../services/location_service.dart';
import '../widgets/alarm_active_card.dart';
import '../widgets/radius_selector.dart';
import '../widgets/search_result_tile.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  List<SearchResult> _searchResults = [];
  SearchResult? _selectedDestination;
  double _radiusKm = 5.0;
  bool _isSearching = false;
  bool _permissionsGranted = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _checkPermissions();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _checkPermissions() async {
    final enabled = await LocationService.isLocationServiceEnabled();
    final granted = await LocationService.requestPermissions();
    if (mounted) {
      setState(() => _permissionsGranted = enabled && granted);
    }
  }

  Future<void> _search(String query) async {
    if (query.length < 2) {
      setState(() => _searchResults = []);
      return;
    }
    setState(() => _isSearching = true);
    final results = await GeoSearchService.search(query);
    if (mounted) {
      setState(() {
        _searchResults = results;
        _isSearching = false;
      });
    }
  }

  void _selectDestination(SearchResult result) {
    setState(() {
      _selectedDestination = result;
      _searchResults = [];
      _searchController.text = result.shortName;
    });
    context.read<AlarmProvider>().addRecentDestination(result);
    FocusScope.of(context).unfocus();
  }

  Future<void> _startAlarm() async {
    if (_selectedDestination == null) return;
    final provider = context.read<AlarmProvider>();

    if (!_permissionsGranted) {
      final granted = await provider.requestAllPermissions();
      if (!granted) {
        _showSnack('Location permission is required to use Travel Alarm.');
        return;
      }
      setState(() => _permissionsGranted = true);
    }

    await provider.startTracking(
      AlarmModel(
        id: '',
        name: _selectedDestination!.shortName,
        latitude: _selectedDestination!.latitude,
        longitude: _selectedDestination!.longitude,
        radiusKm: _radiusKm,
      ),
    );
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: const Color(0xFF1E1E2E)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AlarmProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 24),
              if (provider.isTracking || provider.alarmTriggered) ...[
                AlarmActiveCard(
                  provider: provider,
                  pulseAnimation: _pulseAnimation,
                ),
              ] else ...[
                _buildSearchSection(provider),
                const SizedBox(height: 20),
                if (_selectedDestination != null) ...[
                  _buildSelectedDestinationCard(),
                  const SizedBox(height: 20),
                  RadiusSelector(
                    value: _radiusKm,
                    onChanged: (v) => setState(() => _radiusKm = v),
                  ),
                  const SizedBox(height: 28),
                  _buildStartButton(provider),
                ],
                if (!_permissionsGranted) ...[
                  const SizedBox(height: 16),
                  _buildPermissionBanner(),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6C63FF), Color(0xFF3ECFCF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.alarm_on_rounded, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Travel Alarm',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              'Never miss your stop',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withAlpha(128),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchSection(AlarmProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Where are you headed?',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Colors.white.withAlpha(200),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A2E),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: const Color(0xFF6C63FF).withAlpha(77),
              width: 1,
            ),
          ),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white),
            onChanged: (v) => _search(v),
            decoration: InputDecoration(
              hintText: 'Search city or station...',
              hintStyle: TextStyle(color: Colors.white.withAlpha(77)),
              prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF6C63FF)),
              suffixIcon: _isSearching
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF6C63FF),
                        ),
                      ),
                    )
                  : _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, color: Colors.white54),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchResults = [];
                              _selectedDestination = null;
                            });
                          },
                        )
                      : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
        if (_searchResults.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A2E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF6C63FF).withAlpha(51),
                width: 1,
              ),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _searchResults.length,
              separatorBuilder: (_, _) => Divider(
                color: Colors.white.withAlpha(20),
                height: 1,
              ),
              itemBuilder: (ctx, i) {
                return SearchResultTile(
                  result: _searchResults[i],
                  onTap: () => _selectDestination(_searchResults[i]),
                );
              },
            ),
          ),
        ] else if (_searchController.text.isEmpty &&
            provider.recentDestinations.isNotEmpty &&
            _selectedDestination == null) ...[
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Searches',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withAlpha(150),
                  ),
                ),
                TextButton(
                  onPressed: () => provider.clearRecentDestinations(),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(40, 20),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Clear',
                    style: TextStyle(
                      fontSize: 12,
                      color: const Color(0xFF6C63FF).withAlpha(200),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A2E),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: const Color(0xFF6C63FF).withAlpha(51),
                width: 1,
              ),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: provider.recentDestinations.length,
              separatorBuilder: (_, _) => Divider(
                color: Colors.white.withAlpha(20),
                height: 1,
              ),
              itemBuilder: (ctx, i) {
                return SearchResultTile(
                  result: provider.recentDestinations[i],
                  onTap: () => _selectDestination(provider.recentDestinations[i]),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSelectedDestinationCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF6C63FF).withAlpha(40),
            const Color(0xFF3ECFCF).withAlpha(20),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF6C63FF).withAlpha(100),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF6C63FF).withAlpha(51),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.location_on_rounded,
              color: Color(0xFF6C63FF),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedDestination!.shortName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${_selectedDestination!.latitude.toStringAsFixed(4)}, '
                  '${_selectedDestination!.longitude.toStringAsFixed(4)}',
                  style: TextStyle(
                    color: Colors.white.withAlpha(128),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.white54, size: 20),
            onPressed: () => setState(() {
              _selectedDestination = null;
              _searchController.clear();
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildStartButton(AlarmProvider provider) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF6C63FF), Color(0xFF3ECFCF)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6C63FF).withAlpha(102),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          onPressed: _startAlarm,
          icon: const Icon(Icons.alarm_add_rounded, size: 22),
          label: const Text(
            'Set Alarm & Start Tracking',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange.withAlpha(25),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.withAlpha(100), width: 1),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Location permission is needed for tracking. Tap "Set Alarm" to grant.',
              style: TextStyle(color: Colors.orange.shade200, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}