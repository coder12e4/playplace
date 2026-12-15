import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

const _mapGreen = Color(0xFF328B55);
const _mapDark = Color(0xFF17452D);

class LiveBusMapPage extends StatefulWidget {
  const LiveBusMapPage({super.key, required this.buses, required this.title});

  final List<QueryDocumentSnapshot<Map<String, dynamic>>> buses;
  final String title;

  @override
  State<LiveBusMapPage> createState() => _LiveBusMapPageState();
}

class _LiveBusMapPageState extends State<LiveBusMapPage> {
  final MapController _mapController = MapController();
  bool _hasCenteredOnBus = false;
  final Map<String, Map<String, dynamic>> _locations = {};
  final Map<String, Map<String, dynamic>> _busData = {};
  final List<StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>> _subscriptions = [];
  Timer? _clock;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    for (final bus in widget.buses) {
      _busData[bus.id] = bus.data();
      _subscriptions.add(bus.reference.snapshots().listen((snapshot) {
        if (!mounted) return;
        setState(() {
          if (snapshot.exists) _busData[bus.id] = snapshot.data()!;
          _now = DateTime.now();
        });
      }));
      final subscription = bus.reference
          .collection('locationStatus').doc('live').snapshots().listen((snapshot) {
        if (!mounted) return;
        setState(() {
          if (snapshot.exists) {
            _locations[bus.id] = snapshot.data()!;
            final data = snapshot.data()!;
            if (!_hasCenteredOnBus && data['latitude'] is num && data['longitude'] is num) {
              _hasCenteredOnBus = true;
              final point = LatLng((data['latitude'] as num).toDouble(),
                  (data['longitude'] as num).toDouble());
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _mapController.move(point, 14);
              });
            }
          } else {
            _locations.remove(bus.id);
          }
          _now = DateTime.now();
        });
      }, onError: (Object error) {
        debugPrint('Could not listen to bus location ${bus.id}: $error');
      });
      _subscriptions.add(subscription);
    }
    _clock = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }

  DateTime? _updatedAt(Map<String, dynamic> data) {
    final value = data['lastUpdatedAt'] ?? data['recordedAt'] ?? data['reachedAt'];
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  bool _isFresh(Map<String, dynamic> data) {
    final updated = _updatedAt(data);
    return updated != null && _now.difference(updated).inSeconds <= 45;
  }

  String _timeLabel(Map<String, dynamic>? data) {
    if (data == null) return 'No GPS report yet';
    final updated = _updatedAt(data);
    if (updated == null) return 'Waiting for GPS timestamp';
    final seconds = _now.difference(updated).inSeconds.clamp(0, 999999);
    if (seconds < 60) return 'Updated ${seconds}s ago';
    return 'Updated ${(seconds / 60).floor()}m ago';
  }

  void _showBusDetails(QueryDocumentSnapshot<Map<String, dynamic>> bus,
      Map<String, dynamic> location) {
    final data = _busData[bus.id] ?? bus.data();
    final fresh = _isFresh(location);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${data['busNumber'] ?? 'Bus'} · ${data['registrationNumber'] ?? ''}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _mapDark)),
              const SizedBox(height: 8),
              _detail('Status', fresh ? 'Live' : 'Location stale / offline'),
              _detail('Driver', (location['driverName'] ?? data['driverName'] ?? 'Not assigned').toString()),
              _detail('Route', (location['routeName'] ?? data['routeName'] ?? 'Not available').toString()),
              _detail('Speed', '${((location['speedKmh'] as num?) ?? 0).toStringAsFixed(1)} km/h'),
              _detail('GPS accuracy', location['accuracyMeters'] is num
                  ? '±${(location['accuracyMeters'] as num).toStringAsFixed(0)} m' : 'Not available'),
              _detail('Coordinates', location['latitude'] is num && location['longitude'] is num
                  ? '${(location['latitude'] as num).toStringAsFixed(5)}, ${(location['longitude'] as num).toStringAsFixed(5)}'
                  : 'Not available'),
              _detail('Last update', _timeLabel(location)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [
      SizedBox(width: 116, child: Text(label, style: const TextStyle(color: Colors.black54))),
      Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final liveBuses = widget.buses.where((bus) {
      final location = _locations[bus.id];
      final busData = _busData[bus.id] ?? bus.data();
      return busData['active'] == true &&
          (busData['activeTrip'] is Map) &&
          (busData['activeTrip'] as Map)['status'] == 'active' &&
          location != null && location['latitude'] is num && location['longitude'] is num;
    }).toList();
    final freshCount = liveBuses.where((bus) => _isFresh(_locations[bus.id]!)).length;
    final markers = <Marker>[];
    for (final bus in liveBuses) {
      final location = _locations[bus.id]!;
      final point = LatLng((location['latitude'] as num).toDouble(),
          (location['longitude'] as num).toDouble());
      final fresh = _isFresh(location);
      final busData = _busData[bus.id] ?? bus.data();
      markers.add(Marker(
        point: point,
        width: 66,
        height: 68,
        child: GestureDetector(
          onTap: () => _showBusDetails(bus, location),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.directions_bus_rounded, size: 34,
              color: fresh ? _mapGreen : Colors.orange.shade800),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6),
                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)]),
              child: Text((busData['busNumber'] ?? 'Bus').toString(),
                maxLines: 1, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          ]),
        ),
      ));
    }
    final center = markers.isNotEmpty ? markers.first.point : const LatLng(10.8505, 76.2711);

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(children: [
            _stat('${liveBuses.length}', 'Active trips'),
            const SizedBox(width: 8),
            _stat(freshCount.toString(), 'Live GPS'),
            const Spacer(),
            IconButton(tooltip: 'Refresh map', onPressed: () => setState(() {}),
              icon: const Icon(Icons.refresh)),
          ]),
        ),
        Expanded(child: FlutterMap(
          mapController: _mapController,
          options: MapOptions(initialCenter: center, initialZoom: markers.length == 1 ? 14 : 7),
          children: [
            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.zeohm.playplace'),
            MarkerLayer(markers: markers),
          ],
        )),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .94),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)]),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.circle, color: _mapGreen, size: 10),
              const SizedBox(width: 6),
              Text('${freshCount} live', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(width: 14),
              Icon(Icons.circle, color: Colors.orange.shade700, size: 10),
              const SizedBox(width: 6),
              Text('${liveBuses.length - freshCount} stale'),
              const Spacer(),
              Text('${widget.buses.length} fleet buses', style: const TextStyle(color: Colors.black54)),
            ]),
            const SizedBox(height: 8),
            if (liveBuses.isEmpty)
              const Text('No active bus locations yet. A driver must start a trip and allow GPS access.')
            else
              SizedBox(height: 74, child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final bus in liveBuses)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        avatar: Icon(Icons.directions_bus, color: _isFresh(_locations[bus.id]!)
                          ? _mapGreen : Colors.orange.shade800),
                        label: Text('${(_busData[bus.id] ?? bus.data())['busNumber'] ?? 'Bus'} · ${_timeLabel(_locations[bus.id])}'),
                        onPressed: () => _showBusDetails(bus, _locations[bus.id]!),
                      ),
                    ),
                ],
              )),
          ]),
        ),
      ]),
    );
  }

  Widget _stat(String value, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(color: const Color(0xFFE4F4E9), borderRadius: BorderRadius.circular(12)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _mapDark)),
      Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF64816D))),
    ]),
  );
}
