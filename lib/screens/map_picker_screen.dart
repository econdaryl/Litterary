import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class MapPickerScreen extends StatefulWidget {
  final LatLng initialCenter;

  const MapPickerScreen({super.key, required this.initialCenter});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  LatLng? _selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick Location'),
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (_selected != null)
            TextButton.icon(
              icon: const Icon(Icons.check_rounded),
              label: const Text('Confirm'),
              onPressed: () => Navigator.pop(context, _selected),
            ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: widget.initialCenter,
              initialZoom: 15.0,
              onTap: (_, latLng) => setState(() => _selected = latLng),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.location_counter',
              ),
              if (_selected != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _selected!,
                      width: 52,
                      height: 52,
                      alignment: Alignment.topCenter,
                      child: Icon(
                        Icons.location_pin,
                        color: colors.primary,
                        size: 52,
                        shadows: const [
                          Shadow(blurRadius: 8, color: Colors.black26),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),

          // Tap-hint overlay (shown when nothing selected)
          if (_selected == null)
            Positioned(
              top: 16,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Text(
                    'Tap anywhere to place a pin',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ),
              ),
            ),

          // Bottom coordinates card
          if (_selected != null)
            Positioned(
              bottom: 24,
              left: 16,
              right: 16,
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Icon(Icons.location_on_rounded,
                          color: colors.primary, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${_selected!.latitude.toStringAsFixed(6)},  '
                          '${_selected!.longitude.toStringAsFixed(6)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontFeatures: const [],
                          ),
                        ),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, _selected),
                        child: const Text('Use'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
