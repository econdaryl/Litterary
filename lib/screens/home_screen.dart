import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:quick_actions/quick_actions.dart';
import '../models/entry.dart';
import '../services/database_service.dart';
import '../services/location_service.dart';
import 'map_picker_screen.dart';
import 'stats_screen.dart';
import 'map_view_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _db = DatabaseService();
  final _locationService = LocationService();

  int _count = 0;
  bool _loading = false;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 130),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 0.90).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _loadCount();

    const QuickActions().initialize((shortcutType) {
      if (shortcutType == 'record_location' && mounted) {
        _recordCurrentLocation();
      }
    });
    QuickActions().setShortcutItems([
      const ShortcutItem(
        type: 'record_location',
        localizedTitle: 'Record Location',
      ),
    ]);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadCount() async {
    final count = await _db.getCount();
    if (mounted) setState(() => _count = count);
  }

  // ── Main button:  ──────────────────────────────────────

  Future<void> _recordCurrentLocation() async {
    setState(() => _loading = true);
    try {
      final position = await _locationService.getCurrentLocation();
      if (position == null) {
        _showError('Could not get location. Check that location services and permissions are enabled.');
        return;
      }
      await _saveEntry(position.latitude, position.longitude, DateTime.now());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Pick on map button: always asks for time first ────────────────────────

  Future<void> _pickLocationOnMap() async {
    final customTime = await _pickDateTime();
    if (customTime == null || !mounted) return;

    Position? current;
    try {
      current = await _locationService.getCurrentLocation();
    } catch (_) {}

    if (!mounted) return;
    final picked = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialCenter: current != null
              ? LatLng(current.latitude, current.longitude)
              : const LatLng(49.2827, -123.1207),
        ),
      ),
    );
    if (picked != null) {
      await _saveEntry(picked.latitude, picked.longitude, customTime);
    }
  }

  // ── Shared helpers ────────────────────────────────────────────────────────

  Future<void> _saveEntry(double lat, double lng, DateTime timestamp) async {
    HapticFeedback.mediumImpact();
    await _pulseController.forward();
    await _pulseController.reverse();

    await _db.insertEntry(Entry(
      latitude: lat,
      longitude: lng,
      timestamp: timestamp,
    ));

    if (mounted) {
      setState(() => _count++);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '📍 ${lat.toStringAsFixed(5)},  ${lng.toStringAsFixed(5)}',
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  /// Returns true = use now, false = backdate, null = cancelled.
  Future<bool?> _showTimeDialog() async {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('When was this?'),
        content: const Text(
          'Use your current time and location, or backdate and pick a spot on the map.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Cancel'),
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.history_rounded, size: 18),
            label: const Text('Backdate'),
            onPressed: () => Navigator.pop(ctx, false),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.my_location_rounded, size: 18),
            label: const Text('Now'),
            onPressed: () => Navigator.pop(ctx, true),
          ),
        ],
      ),
    );
  }

  Future<DateTime?> _pickDateTime() async {
    final now = DateTime.now();

    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2020),
      lastDate: now,
    );
    if (date == null || !mounted) return null;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now),
    );
    if (time == null) return null;

    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── UI ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('Location Counter'),
        centerTitle: false,
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.map_outlined),
            tooltip: 'View map',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MapViewScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart_rounded),
            tooltip: 'Stats & export',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const StatsScreen()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'TOTAL COUNT',
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
                letterSpacing: 2.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$_count',
              style: TextStyle(
                fontSize: 100,
                fontWeight: FontWeight.w800,
                color: colors.primary,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 52),

            ScaleTransition(
              scale: _pulseAnimation,
              child: GestureDetector(
                onTap: _loading ? null : _recordCurrentLocation,
                child: Container(
                  width: 210,
                  height: 210,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _loading
                        ? colors.primaryContainer.withOpacity(0.5)
                        : colors.primaryContainer,
                    boxShadow: [
                      BoxShadow(
                        color: colors.primary.withOpacity(0.25),
                        blurRadius: 32,
                        spreadRadius: 6,
                      ),
                    ],
                  ),
                  child: _loading
                      ? Center(
                          child: CircularProgressIndicator(
                            color: colors.primary,
                            strokeWidth: 3,
                          ),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_location_alt_rounded,
                              size: 72,
                              color: colors.onPrimaryContainer,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'TAP TO RECORD',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: colors.onPrimaryContainer,
                                letterSpacing: 1.8,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),

            const SizedBox(height: 32),

            OutlinedButton.icon(
              onPressed: _loading ? null : _pickLocationOnMap,
              icon: const Icon(Icons.pin_drop_outlined, size: 18),
              label: const Text('Pick location on map'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
