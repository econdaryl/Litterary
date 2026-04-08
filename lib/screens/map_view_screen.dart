import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import '../models/entry.dart';
import '../services/database_service.dart';

class MapViewScreen extends StatefulWidget {
  const MapViewScreen({super.key});

  @override
  State<MapViewScreen> createState() => _MapViewScreenState();
}

class _MapViewScreenState extends State<MapViewScreen> {
  final _db = DatabaseService();
  final _mapController = MapController();

  List<Entry> _entries = [];
  bool _heatMode = false;
  bool _loading = true;

  // Filter: null = all time, otherwise show last N days
  int? _filterDays;
  static const _dayOptions = [null, 1, 7, 14, 30, 90];

  // Edit mode
  Entry? _editingEntry;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await _db.getAllEntries();
    setState(() {
      _entries = all;
      _loading = false;
    });
  }

  List<Entry> get _filtered {
    if (_filterDays == null) return _entries;
    final cutoff = DateTime.now().subtract(Duration(days: _filterDays!));
    return _entries.where((e) => e.timestamp.isAfter(cutoff)).toList();
  }

  LatLng get _center {
    final entries = _filtered.isEmpty ? _entries : _filtered;
    if (entries.isEmpty) return const LatLng(49.2827, -123.1207);
    final avgLat = entries.map((e) => e.latitude).reduce((a, b) => a + b) / entries.length;
    final avgLng = entries.map((e) => e.longitude).reduce((a, b) => a + b) / entries.length;
    return LatLng(avgLat, avgLng);
  }

  // ── Edit an entry's location ─────────────────────────────────────────────

  void _startEditing(Entry entry) {
    setState(() => _editingEntry = entry);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Tap anywhere on the map to move this pin'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Cancel',
          onPressed: () => setState(() => _editingEntry = null),
        ),
      ),
    );
  }

  Future<void> _moveEntry(LatLng newLocation) async {
    if (_editingEntry == null) return;

    final updated = Entry(
      id: _editingEntry!.id,
      latitude: newLocation.latitude,
      longitude: newLocation.longitude,
      timestamp: _editingEntry!.timestamp,
      note: _editingEntry!.note,
    );

    await _db.updateEntry(updated);
    await _load();

    setState(() => _editingEntry = null);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Pin moved ✓'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  // ── Filter bottom sheet ──────────────────────────────────────────────────

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text('Show entries from',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _dayOptions.map((days) {
                  final label = days == null
                      ? 'All time'
                      : days == 1
                          ? 'Last 24h'
                          : 'Last $days days';
                  final selected = _filterDays == days;
                  return FilterChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) {
                      setSheetState(() {});
                      setState(() => _filterDays = days);
                      Navigator.pop(ctx);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Entry detail sheet ───────────────────────────────────────────────────

  void _showEntrySheet(BuildContext context, Entry entry) {
    final local = entry.timestamp.toLocal();
    final isEditing = _editingEntry?.id == entry.id;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Entry #${entry.id}',
                    style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                if (isEditing)
                  TextButton.icon(
                    icon: const Icon(Icons.cancel_outlined, size: 18),
                    label: const Text('Cancel move'),
                    onPressed: () {
                      setState(() => _editingEntry = null);
                      Navigator.pop(context);
                    },
                  )
                else
                  TextButton.icon(
                    icon: const Icon(Icons.open_with_rounded, size: 18),
                    label: const Text('Move pin'),
                    onPressed: () {
                      Navigator.pop(context);
                      _startEditing(entry);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _InfoRow(Icons.calendar_today_outlined,
                DateFormat('EEEE, MMMM d, yyyy').format(local)),
            _InfoRow(Icons.access_time_rounded,
                DateFormat('HH:mm:ss').format(local)),
            _InfoRow(
                Icons.location_on_outlined,
                '${entry.latitude.toStringAsFixed(6)}, '
                    '${entry.longitude.toStringAsFixed(6)}'),
            if (entry.note != null && entry.note!.isNotEmpty)
              _InfoRow(Icons.notes_rounded, entry.note!),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final visible = _filtered;
    final isEditing = _editingEntry != null;

    return Scaffold(
      appBar: AppBar(
        title: Text('Map  ·  ${visible.length} entries'
            '${_filterDays != null ? ' (last $_filterDays d)' : ''}'),
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        actions: [
          // Filter button — badge shows when a filter is active
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.filter_list_rounded),
                tooltip: 'Filter by date',
                onPressed: _showFilterSheet,
              ),
              if (_filterDays != null)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: Icon(_heatMode
                ? Icons.location_on_outlined
                : Icons.blur_on_rounded),
            tooltip: _heatMode ? 'Switch to pins' : 'Switch to heat view',
            onPressed: () => setState(() => _heatMode = !_heatMode),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _entries.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.map_outlined,
                          size: 64, color: colors.onSurfaceVariant),
                      const SizedBox(height: 16),
                      Text('No entries yet',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(color: colors.onSurfaceVariant)),
                    ],
                  ),
                )
              : Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: _center,
                        initialZoom: 13.0,
                        onTap: isEditing
                            ? (_, latLng) => _moveEntry(latLng)
                            : null,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName: 'com.example.location_counter',
                        ),
                        if (_heatMode)
                          CircleLayer(
                            circles: visible
                                .map((e) => CircleMarker(
                                      point: LatLng(e.latitude, e.longitude),
                                      radius: 40,
                                      useRadiusInMeter: true,
                                      color: colors.primary.withOpacity(0.20),
                                      borderColor:
                                          colors.primary.withOpacity(0.45),
                                      borderStrokeWidth: 1.5,
                                    ))
                                .toList(),
                          )
                        else
                          MarkerLayer(
                            markers: visible
                                .map((e) {
                                  final isMoving = _editingEntry?.id == e.id;
                                  return Marker(
                                    point: LatLng(e.latitude, e.longitude),
                                    width: 40,
                                    height: 40,
                                    alignment: Alignment.topCenter,
                                    child: GestureDetector(
                                      onTap: isEditing
                                          ? null // taps go to map onTap during edit
                                          : () => _showEntrySheet(context, e),
                                      child: Icon(
                                        Icons.location_pin,
                                        color: isMoving
                                            ? colors.error
                                            : colors.primary,
                                        size: 40,
                                        shadows: const [
                                          Shadow(
                                              blurRadius: 4,
                                              color: Colors.black26),
                                        ],
                                      ),
                                    ),
                                  );
                                })
                                .toList(),
                          ),

                        // Ghost pin that follows where the editing pin will land
                        if (isEditing)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: LatLng(
                                  _editingEntry!.latitude,
                                  _editingEntry!.longitude,
                                ),
                                width: 48,
                                height: 48,
                                alignment: Alignment.topCenter,
                                child: Icon(
                                  Icons.location_pin,
                                  color: colors.error,
                                  size: 48,
                                  shadows: const [
                                    Shadow(blurRadius: 8, color: Colors.black38),
                                  ],
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),

                    // Editing mode banner
                    if (isEditing)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          color: colors.errorContainer,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          child: Row(
                            children: [
                              Icon(Icons.open_with_rounded,
                                  color: colors.onErrorContainer, size: 18),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Tap anywhere to move pin #${_editingEntry!.id}',
                                  style: TextStyle(
                                      color: colors.onErrorContainer,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _editingEntry = null),
                                child: Text('Cancel',
                                    style: TextStyle(
                                        color: colors.onErrorContainer)),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Bottom hint
                    if (!isEditing)
                      Positioned(
                        bottom: 16,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.55),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _heatMode
                                  ? '🔥 Heat view — overlapping areas show density'
                                  : '📍 Tap a pin for details · long press to move',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 12),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _InfoRow(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: colors.primary),
          const SizedBox(width: 12),
          Expanded(
              child: Text(text,
                  style: Theme.of(context).textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
