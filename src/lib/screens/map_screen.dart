import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:free_map/free_map.dart';
import 'package:geolocator/geolocator.dart';

class OutageLocation {
  final String address;

  const OutageLocation({required this.address});
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final String _mapTilerKey = (dotenv.env['MAPTILER_KEY'] ?? '').trim();
  final MapController _map = MapController();
  LatLng? _selectedLocation;
  String? _selectedAddress;
  String? _addressError;
  bool _isResolvingAddress = false;
  bool _locating = false;
  int _addressRequestId = 0;

  Future<void> _resolveAddress(LatLng location) async {
    final requestId = ++_addressRequestId;
    setState(() {
      _selectedLocation = location;
      _selectedAddress = null;
      _addressError = null;
      _isResolvingAddress = true;
    });

    try {
      final result = await FmService().getAddress(
        lat: location.latitude,
        lng: location.longitude,
      );
      if (!mounted || requestId != _addressRequestId) return;

      final address = result?.address.trim();
      setState(() {
        _isResolvingAddress = false;
        if (address == null || address.isEmpty) {
          _addressError = 'No address found. Tap another point to try again.';
        } else {
          _selectedAddress = address;
        }
      });
    } catch (error) {
      if (!mounted || requestId != _addressRequestId) return;
      setState(() {
        _isResolvingAddress = false;
        _addressError =
            'Could not find this address. Please try another point.';
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Address lookup failed: $error')));
    }
  }

  Future<void> _locateMe() async {
    setState(() => _locating = true);
    try {
      final position = await _getCurrentPosition();
      if (position == null || !mounted) return;
      final location = LatLng(position.latitude, position.longitude);
      _map.move(location, 16);
      _showMessage('Map centered on your location.');
      _resolveAddress(location);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<Position?> _getCurrentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      _showMessage('Turn on location services to use this feature.');
      return null;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      _showMessage('Allow location access in your device settings.');
      return null;
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      _showMessage('Location permission is required.');
      return null;
    }
    try {
      return await Geolocator.getCurrentPosition();
    } on LocationServiceDisabledException {
      _showMessage('Turn on location services to use this feature.');
      return null;
    } on PermissionDeniedException {
      _showMessage('Location permission is required.');
      return null;
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _confirmLocation() {
    final address = _selectedAddress;
    if (address == null || address.isEmpty) return;

    Navigator.of(context).pop(OutageLocation(address: address));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Choose outage location')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tap the map to place the outage pin',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Pan and zoom to find the affected area, then tap to select it.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      FlutterMap(
                        mapController: _map,
                        key: const Key('map'),
                        options: MapOptions(
                          initialCenter: const LatLng(1.46829, 110.42905),
                          initialZoom: 15.0,
                          minZoom: 10.0,
                          maxZoom: 20.0,
                          onTap: (_, location) {
                            _resolveAddress(location);
                          },
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://api.maptiler.com/maps/openstreetmap/{z}/{x}/{y}.jpg'
                                '?key=$_mapTilerKey',
                            userAgentPackageName:
                                "my.unimas.outagewatch_sarawak",
                          ),
                          if (_selectedLocation case final location?)
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: location,
                                  width: 48,
                                  height: 48,
                                  alignment: Alignment.topCenter,
                                  child: Icon(
                                    Icons.location_pin,
                                    color: colors.primary,
                                    size: 44,
                                    semanticLabel: 'Selected location',
                                  ),
                                ),
                              ],
                            ),
                          SimpleAttributionLayer.singleLink(
                            text: 'MapTiler | OpenStreetMap contributors',
                            showFlutterMapPrefix: true,
                          ),
                        ],
                      ),
                      if (_locating)
                        const Positioned.fill(
                          child: ColoredBox(
                            color: Color(0x33000000),
                            child: Center(
                              child: CircularProgressIndicator(
                                semanticsLabel: 'Finding your location',
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        left: 12,
                        right: 74,
                        bottom: 12,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors.surface.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                if (_isResolvingAddress)
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                else
                                  Icon(
                                    _addressError == null
                                        ? Icons.location_on_outlined
                                        : Icons.error_outline,
                                    color: _addressError == null
                                        ? colors.primary
                                        : colors.error,
                                    size: 20,
                                  ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _isResolvingAddress
                                        ? 'Finding address…'
                                        : _addressError ?? _selectedAddress ?? 'Tap the map to select a location',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        right: 12,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ElevatedButton.icon(
                              onPressed: () => _map.move(
                                _map.camera.center,
                                _map.camera.zoom + 1.0,
                              ),
                              icon: const Icon(Icons.add),
                              label: const Text('Zoom in'),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => _map.move(
                                _map.camera.center,
                                _map.camera.zoom - 1.0,
                              ),
                              icon: const Icon(Icons.remove),
                              label: const Text('Zoom out'),
                            ),
                            ElevatedButton.icon(
                              onPressed: _locating ? null : _locateMe,
                              icon: const Icon(Icons.my_location),
                              label: const Text('Locate me'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _selectedAddress == null || _isResolvingAddress
                    ? null
                    : _confirmLocation,
                icon: const Icon(Icons.check),
                label: const Text('Use this location'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
