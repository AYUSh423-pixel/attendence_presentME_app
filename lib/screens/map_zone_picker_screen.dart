import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/campus_zone.dart';

class MapZonePickResult {
  const MapZonePickResult({
    required this.lat,
    required this.lng,
    required this.radiusMeters,
    required this.isExclusion,
  });

  final double lat;
  final double lng;
  final double radiusMeters;
  final bool isExclusion;
}

class MapZonePickerScreen extends StatefulWidget {
  const MapZonePickerScreen({
    super.key,
    this.initialLat,
    this.initialLng,
    this.initialRadius = 150.0,
    this.initialIsExclusion = false,
    this.existingZones = const [],
  });

  final double? initialLat;
  final double? initialLng;
  final double initialRadius;
  final bool initialIsExclusion;
  final List<CampusZone> existingZones;

  @override
  State<MapZonePickerScreen> createState() => _MapZonePickerScreenState();
}

class _MapZonePickerScreenState extends State<MapZonePickerScreen> {
  final _mapCtrl = MapController();
  late LatLng _pin;
  late double _radius;
  late bool _isExclusion;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _pin = LatLng(
      widget.initialLat ?? 28.5450,
      widget.initialLng ?? 77.1926,
    );
    _radius = widget.initialRadius.clamp(30.0, 300.0);
    _isExclusion = widget.initialIsExclusion;
    if (widget.initialLat == null) {
      _jumpToMyLocation(silent: true);
    }
  }

  Future<void> _jumpToMyLocation({bool silent = false}) async {
    setState(() => _locating = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && !silent) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        if (!silent && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission denied.')),
          );
        }
        return;
      }
      final pos = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      if (pos.isMocked) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mocked GPS detected — disable mock location.'),
          ),
        );
        return;
      }
      final next = LatLng(pos.latitude, pos.longitude);
      setState(() => _pin = next);
      _mapCtrl.move(next, 17.0);
    } catch (_) {
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeColor = _isExclusion ? Colors.red : Colors.green;
    final circles = <CircleMarker>[
      for (final z in widget.existingZones)
        CircleMarker(
          point: LatLng(z.lat, z.lng),
          radius: z.radiusMeters,
          useRadiusInMeter: true,
          color: (z.isExclusion ? Colors.red : Colors.teal).withValues(
            alpha: 0.12,
          ),
          borderColor: z.isExclusion ? Colors.red : Colors.teal,
          borderStrokeWidth: 1.5,
        ),
      CircleMarker(
        point: _pin,
        radius: _radius,
        useRadiusInMeter: true,
        color: activeColor.withValues(alpha: 0.25),
        borderColor: activeColor,
        borderStrokeWidth: 2.5,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Map Zone Picker'),
        actions: [
          IconButton(
            onPressed: _locating ? null : () => _jumpToMyLocation(),
            icon: const Icon(Icons.my_location),
            tooltip: 'My GPS',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapCtrl,
                  options: MapOptions(
                    initialCenter: _pin,
                    initialZoom: 17.0,
                    onTap: (_, point) => setState(() => _pin = point),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.presentme.presentme',
                    ),
                    CircleLayer(circles: circles),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _pin,
                          width: 40,
                          height: 40,
                          child: Icon(
                            Icons.location_pin,
                            color: activeColor,
                            size: 40,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Text(
                        'Tap anywhere on the map to place the pin. '
                        'Green = Campus/Block • Red = Exclusion (Canteen)',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Exclusion Zone (Canteen / Hostel)'),
                  subtitle: const Text(
                    'Blocks auto-attendance when inside this circle',
                  ),
                  value: _isExclusion,
                  onChanged: (v) => setState(() => _isExclusion = v),
                ),
                Row(
                  children: [
                    Text('Radius: ${_radius.round()} m'),
                    Expanded(
                      child: Slider(
                        value: _radius,
                        min: 30,
                        max: 300,
                        divisions: 27,
                        label: '${_radius.round()} m',
                        onChanged: (v) => setState(() => _radius = v),
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop(
                        MapZonePickResult(
                          lat: _pin.latitude,
                          lng: _pin.longitude,
                          radiusMeters: _radius,
                          isExclusion: _isExclusion,
                        ),
                      );
                    },
                    icon: const Icon(Icons.check),
                    label: const Text('Use This Map Pin'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
