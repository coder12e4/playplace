// ============================================================
// Voice Trigger – record voices, pin them on a map, and have
// them play (through your connected Bluetooth speaker) when you
// arrive at that spot.
//
// SETUP
// 1) flutter create voice_trigger && cd voice_trigger
// 2) flutter pub add record audioplayers geolocator flutter_map \
//      latlong2 path_provider shared_preferences
// 3) Replace lib/main.dart with this file.
// 4) Android: android/app/src/main/AndroidManifest.xml (inside <manifest>)
//      <uses-permission android:name="android.permission.INTERNET"/>
//      <uses-permission android:name="android.permission.RECORD_AUDIO"/>
//      <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
//      <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
//      <uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION"/>
//      <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>
//      <uses-permission android:name="android.permission.FOREGROUND_SERVICE_LOCATION"/>
//      <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>
//      <uses-permission android:name="android.permission.WAKE_LOCK"/>
//    and in android/app/build.gradle set minSdkVersion 23 (or higher).
// 5) iOS: ios/Runner/Info.plist
//      NSLocationWhenInUseUsageDescription
//      NSLocationAlwaysAndWhenInUseUsageDescription
//      NSMicrophoneUsageDescription
//      UIBackgroundModes -> [location, audio]
//
// Bluetooth: no code needed. Audio plays through whatever output the
// phone is using, so connect your speaker first and it will play there.
// ============================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:get/get.dart';
import 'features/announcements/models/voice_trigger.dart';
import 'features/announcements/controllers/voice_triggers_controller.dart';
import 'features/routes/controllers/route_progress_controller.dart';
import 'app/bindings/app_binding.dart';
import 'admin/super_admin_dashboard_page.dart';
import 'admin/super_admin_binding.dart';
import 'admin/admin_binding.dart';
import 'app/routes/app_routes.dart';
import 'bus_routes_page.dart';
import 'driver_calendar_page.dart';
import 'driver_manual_page.dart';
import 'driver_localization.dart';
import 'admin/admin_gate.dart';
import 'driver_auth_gate.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';



void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const PlayPlaceApp());
}

class PlayPlaceApp extends StatelessWidget {
  const PlayPlaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      initialBinding: AppBinding(),
      initialRoute: kIsWeb ? AppRoutes.admin : AppRoutes.driver,
      getPages: [
        GetPage(name: AppRoutes.driver, page: () => const DriverAuthGate()),
        GetPage(name: AppRoutes.admin, page: () => const AdminGate(), binding: AdminBinding()),
        GetPage(name: AppRoutes.superAdmin, page: () => const SuperAdminDashboardPage(), binding: SuperAdminBinding()),
        GetPage(name: AppRoutes.home, page: () => const Home()),
      ],
      title: 'PlayPlace',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFEAF8EF),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF55B879),
          brightness: Brightness.light,
          surface: const Color(0xFFF5FCF7),
          primary: const Color(0xFF328B55),
          onPrimary: Colors.white,
          secondary: const Color(0xFF8BCFA3),
          onSurface: const Color(0xFF173D29),
        ),
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: const Color(0xFF173D29),
          displayColor: const Color(0xFF173D29),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: Color(0xFF17452D),
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xDDFBFFFC),
          elevation: 0,
          margin: const EdgeInsets.symmetric(vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: const Color(0xFF80B996).withOpacity(0.28)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xDDFBFFFC),
          labelStyle: const TextStyle(color: Color(0xFF47775A)),
          hintStyle: const TextStyle(color: Color(0xFF779582)),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0x3380B996)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0x3380B996)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF55A875), width: 1.5),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF4EAA70),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: Color(0xFF4EAA70),
          foregroundColor: Colors.white,
        ),
      ),
      
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1600), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const Home()),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEAF8EF),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: const Color(0xFF65BD83),
                borderRadius: BorderRadius.circular(26),
              ),
              child: const Icon(Icons.place_rounded, color: Colors.white, size: 52),
            ),
            const SizedBox(height: 22),
            const Text(
              'PlayPlace',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Location-aware audio for everyone',
              style: TextStyle(color: Color(0xFF62816D), fontSize: 14),
            ),
            const SizedBox(height: 34),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4EAA70)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------- Model ----------

// ---------- Home ----------
class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  final voiceController = Get.find<VoiceTriggersController>();
  final routeProgress = Get.find<RouteProgressController>();
  final player = AudioPlayer();
  final FlutterTts tts = FlutterTts();
  StreamSubscription<Position>? sub;
  bool announcing = false;
  Position? _currentPosition;
  String _locationStatus = 'Checking device location…';
  bool _locationBusy = false;
  String _driverLanguage = 'en';

  @override
  void initState() {
    super.initState();
    _loadDriverLanguage();
    voiceController.load();
    _initializeTts();
    _startTracking();
  }

  @override
  void dispose() {
    sub?.cancel();
    player.dispose();
    tts.stop();
    super.dispose();
  }

  String _driverText(String key) => DriverLocalization.text(_driverLanguage, key);

  Future<void> _loadDriverLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('playplace_driver_language_${FirebaseAuth.instance.currentUser?.uid ?? 'guest'}');
    if (!mounted || saved == null || !DriverLocalization.supportedLanguages.containsKey(saved)) return;
    setState(() => _driverLanguage = saved);
  }

  Future<void> _selectDriverLanguage() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Text(_driverText('language'),
                style: Theme.of(sheetContext).textTheme.titleLarge),
            ),
            for (final entry in DriverLocalization.supportedLanguages.entries)
              ListTile(
                title: Text(entry.value),
                trailing: _driverLanguage == entry.key
                    ? const Icon(Icons.check_circle, color: Color(0xFF328B55))
                    : null,
                onTap: () => Navigator.pop(sheetContext, entry.key),
              ),
          ],
        ),
      ),
    );
    if (selected == null || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('playplace_driver_language_${FirebaseAuth.instance.currentUser?.uid ?? 'guest'}', selected);
    if (mounted) setState(() => _driverLanguage = selected);
  }

  Future<void> _initializeTts() async {
    await tts.setSpeechRate(0.45);
    await tts.setPitch(1.0);
    await tts.awaitSpeakCompletion(true);
  }

  Future<void> _announce(VoiceTrigger trigger, {required bool arrived}) async {
    if (announcing) return;
    announcing = true;
    try {
      final audioPath = arrived ? trigger.path : trigger.approachPath;
      if (audioPath != null && await File(audioPath).exists()) {
        await tts.stop();
        await player.stop();
        await player.play(DeviceFileSource(audioPath));
        return;
      }
      final template = arrived ? trigger.arrivalTemplate : trigger.approachTemplate;
      final fallback = arrived
          ? 'You have arrived at ${trigger.name}.'
          : 'You are approaching ${trigger.name}.';
      final message = template.trim().isEmpty
          ? fallback
          : template.replaceAll('{name}', trigger.name);
      await player.stop();
      await tts.setLanguage(trigger.languageCode);
      await tts.speak(message);
    } catch (error) {
      debugPrint('Voice announcement failed: $error');
    } finally {
      announcing = false;
    }
  }

  Future<void> _startTracking() async {
    if (_locationBusy) return;
    setState(() {
      _locationBusy = true;
      _locationStatus = 'Checking GPS and permissions…';
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) setState(() => _locationStatus = 'Location services are turned off');
        _showLocationNotification(
          title: 'GPS is turned off',
          message: 'Enable device location and tap the location button to retry.',
          icon: Icons.location_disabled,
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(() => _locationStatus = permission == LocationPermission.deniedForever
              ? 'Location permission blocked — allow it in Settings'
              : 'Location permission not granted');
        }
        _showLocationNotification(
          title: 'Location permission required',
          message: permission == LocationPermission.deniedForever
              ? 'Allow location access for PlayPlace in app settings.'
              : 'Grant location permission to enable stop announcements.',
          icon: Icons.location_off,
        );
        return;
      }

      final LocationSettings settings;
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        settings = AndroidSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 5,
          intervalDuration: const Duration(seconds: 3),
          foregroundNotificationConfig: const ForegroundNotificationConfig(
            notificationTitle: 'PlayPlace location active',
            notificationText: 'Checking saved stop locations',
            enableWakeLock: true,
            setOngoing: true,
          ),
        );
      } else if (!kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS)) {
        settings = AppleSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 5,
          allowBackgroundLocationUpdates: true,
          showBackgroundLocationIndicator: true,
          pauseLocationUpdatesAutomatically: false,
        );
      } else {
        settings = const LocationSettings(
          accuracy: LocationAccuracy.best,
          distanceFilter: 5,
          timeLimit: Duration(seconds: 25),
        );
      }

      final initial = await Geolocator.getCurrentPosition(
        locationSettings: settings,
      );
      if (!mounted) return;
      setState(() {
        _currentPosition = initial;
        _locationStatus = initial.accuracy <= 50
            ? 'GPS connected · accuracy ±${initial.accuracy.toStringAsFixed(0)} m'
            : 'GPS connected · waiting for a more accurate fix';
      });

      await sub?.cancel();
      sub = Geolocator.getPositionStream(locationSettings: settings).listen(
        (position) {
          if (!mounted) return;
          setState(() {
            _currentPosition = position;
            _locationStatus = position.accuracy <= 50
                ? 'Live GPS · accuracy ±${position.accuracy.toStringAsFixed(0)} m'
                : 'GPS signal weak · accuracy ±${position.accuracy.toStringAsFixed(0)} m';
          });
          _onPosition(position);
        },
        onError: (Object error) {
          if (mounted) setState(() => _locationStatus = 'GPS stream error: $error');
        },
        cancelOnError: false,
      );
    } catch (error) {
      if (mounted) {
        setState(() => _locationStatus = 'Unable to get GPS fix. Tap to retry.');
        _showLocationNotification(
          title: 'Could not fetch current location',
          message: error.toString(),
          icon: Icons.gps_off,
        );
      }
    } finally {
      if (mounted) setState(() => _locationBusy = false);
    }
  }

  void _showLocationNotification({
    required String title,
    required String message,
    required IconData icon,
  }) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFFF8FFF9),
        elevation: 8,
        duration: const Duration(seconds: 5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF8FC6A1)),
        ),
        content: Row(
          children: [
            Icon(icon, color: const Color(0xFF328B55), size: 26),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: const TextStyle(
                    color: Color(0xFF17452D), fontWeight: FontWeight.w700,
                  )),
                  Text(message, style: const TextStyle(color: Color(0xFF52745E))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onPosition(Position pos) {
    if (pos.accuracy <= 0 || pos.accuracy > 100) return;
    final triggers = voiceController.triggers.toList();
    if (triggers.isEmpty || announcing) return;
    final nextIndex = routeProgress.nextIndex.value;
    final approached = routeProgress.approached.value;
    final index = nextIndex >= triggers.length ? 0 : nextIndex;
    final trigger = triggers[index];
    final distance = Geolocator.distanceBetween(
      pos.latitude, pos.longitude,
      trigger.point.latitude, trigger.point.longitude,
    );
    if (distance <= trigger.radius) {
      _showLocationNotification(
        title: 'Arrived at ${trigger.name}',
        message: 'You have reached this saved location.',
        icon: Icons.location_on,
      );
      _announce(trigger, arrived: true);
      routeProgress.advance(triggers.length);
    } else if (!approached && distance <= trigger.approachRadius) {
      routeProgress.markApproached();
      _showLocationNotification(
        title: 'Approaching ${trigger.name}',
        message: 'About ${distance.round()} m away.',
        icon: Icons.near_me,
      );
      _announce(trigger, arrived: false);
    } else if (distance > trigger.approachRadius && approached) {
      routeProgress.resetApproached();
    }
  }

  Future<void> _add() async {
    final trigger = await Navigator.push<VoiceTrigger>(
      context,
      MaterialPageRoute(builder: (_) => const AddPage()),
    );
    if (trigger == null || !mounted) return;
    await voiceController.add(trigger);
  }

  Future<void> _delete(int index) async {
    final trigger =
        await voiceController.removeAt(index);
    routeProgress.normalize(voiceController.triggers.length);
    for (final file in [trigger.path, trigger.approachPath]) {
      if (file == null) continue;
      try {
        await File(file).delete();
      } catch (_) {
        // A missing recording should not prevent deleting its saved trigger.
      }
    }
  }

  Future<void> _confirmDriverSignOut() async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.logout_rounded, color: Color(0xFF328B55), size: 32),
        title: Text(_driverText('signOutTitle')),
        content: Text(_driverText('signOutBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_driverText('cancel')),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(dialogContext, true),
            icon: const Icon(Icons.logout, size: 18),
            label: Text(_driverText('signOut')),
          ),
        ],
      ),
    );

    if (shouldSignOut != true || !mounted) return;

    // Stop GPS and audio before ending the authenticated driver session.
    await sub?.cancel();
    sub = null;
    await player.stop();
    await tts.stop();
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const DriverAuthGate()),
      (_) => false,
    );
  }

  Widget _driverQuickAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white.withOpacity(0.78),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF80B996).withOpacity(0.28)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDF4E5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: const Color(0xFF328B55), size: 21),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                    const SizedBox(height: 2),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10, color: Color(0xFF62816D))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final triggers = voiceController.triggers.toList();
      final nextIndex = routeProgress.nextIndex.value;
      return Directionality(
        textDirection: _driverLanguage == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              const UserAccountsDrawerHeader(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF287A4A), Color(0xFF55B879)],
                  ),
                ),
                accountName: Text('PlayPlace Driver'),
                accountEmail: Text('Driver tools and help'),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Icon(Icons.directions_bus, color: Color(0xFF328B55), size: 30),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.dashboard_rounded),
                title: Text(_driverText('dashboard')),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.translate_rounded),
                title: Text(_driverText('language')),
                subtitle: Text(DriverLocalization.supportedLanguages[_driverLanguage] ?? 'English'),
                onTap: () {
                  Navigator.pop(context);
                  _selectDriverLanguage();
                },
              ),
              ListTile(
                leading: const Icon(Icons.menu_book_rounded),
                title: Text(_driverText('manual')),
                subtitle: const Text('മലയാളം · English · العربية · हिन्दी · தமிழ்'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => DriverManualPage(preferenceScope: FirebaseAuth.instance.currentUser?.uid)),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.directions_bus_rounded),
                title: Text(_driverText('routes')),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const BusRoutesPage()));
                },
              ),
              ListTile(
                leading: const Icon(Icons.calendar_month_rounded),
                title: Text(_driverText('performance')),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const DriverCalendarPage()));
                },
              ),
              const Spacer(),
              ListTile(
                leading: const Icon(Icons.logout_rounded),
                title: Text(_driverText('signOut')),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDriverSignOut();
                },
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: _driverText('menu'),
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Text(_driverText('dashboard')),
        actions: [
          IconButton(
            tooltip: 'Bus routes',
            icon: const Icon(Icons.directions_bus),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BusRoutesPage()),
            ),
          ),
          IconButton(
            tooltip: 'Driver calendar and performance',
            icon: const Icon(Icons.calendar_month),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const DriverCalendarPage()),
            ),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _confirmDriverSignOut,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _add,
        child: const Icon(Icons.add),
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF2FBF5), Color(0xFFE2F4E8), Color(0xFFD5EEDD)],
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF287A4A), Color(0xFF55B879)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF328B55).withOpacity(0.18),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _driverText('journey'),
                            style: TextStyle(
                              color: Color(0xFFD7F4E0),
                              fontSize: 11,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _driverText('slogan'),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              height: 1.12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${triggers.length} saved location${triggers.length == 1 ? '' : 's'} · PlayPlace driver',
                            style: const TextStyle(color: Color(0xFFE2F5E8), fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white.withOpacity(0.22)),
                      ),
                      child: const Icon(Icons.directions_bus_rounded, size: 42, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
              child: Row(
                children: [
                  Expanded(
                    child: _driverQuickAction(
                      icon: Icons.alt_route_rounded,
                      title: _driverText('routes'),
                      subtitle: _driverText('routeSub'),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BusRoutesPage()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _driverQuickAction(
                      icon: Icons.calendar_month_rounded,
                      title: _driverText('performance'),
                      subtitle: _driverText('performanceSub'),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const DriverCalendarPage()),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.76),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: const Color(0xFF80B996).withOpacity(0.35)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 46, height: 46,
                          decoration: BoxDecoration(
                            color: _currentPosition != null && _currentPosition!.accuracy <= 50
                                ? const Color(0xFFDDF4E5) : const Color(0xFFFFF1D6),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Icon(
                            _currentPosition != null ? Icons.gps_fixed : Icons.gps_not_fixed,
                            color: const Color(0xFF328B55),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_driverText('live'), style: TextStyle(fontWeight: FontWeight.w800)),
                              const SizedBox(height: 3),
                              Text(_locationStatus, style: const TextStyle(fontSize: 12, color: Color(0xFF62816D))),
                              if (_currentPosition != null)
                                Text(
                                  '${_currentPosition!.latitude.toStringAsFixed(5)}, ${_currentPosition!.longitude.toStringAsFixed(5)}',
                                  style: const TextStyle(fontSize: 11, color: Color(0xFF47775A)),
                                ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Refresh current location',
                          onPressed: _locationBusy ? null : _startTracking,
                          icon: _locationBusy
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.my_location),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: triggers.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 76, height: 76,
                              decoration: BoxDecoration(color: const Color(0xFFDDF4E5), borderRadius: BorderRadius.circular(24)),
                              child: const Icon(Icons.add_location_alt_rounded, size: 38, color: Color(0xFF328B55)),
                            ),
                            const SizedBox(height: 14),
                            const Text('Your saved stops will appear here', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                            const SizedBox(height: 6),
                            const Text('Add a location and PlayPlace can announce when you approach or arrive.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF62816D), fontSize: 12)),
                            const SizedBox(height: 14),
                            FilledButton.icon(onPressed: _add, icon: const Icon(Icons.add_location_alt), label: const Text('Add first stop')),
                          ],
                        ),
                      ),
                    )
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.only(bottom: 12),
                      itemCount: triggers.length,
                      onReorder: (oldIndex, newIndex) {
                        if (newIndex > oldIndex) newIndex--;
                        voiceController.reorder(oldIndex, newIndex);
                        routeProgress.select(0);
                      },
                      itemBuilder: (_, index) {
                        final trigger = triggers[index];
                        return Padding(
                          key: ValueKey('${trigger.name}_${trigger.point.latitude}_${trigger.point.longitude}'),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.72),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: const Color(0xFF80B996).withOpacity(0.30)),
                                ),
                                child: ListTile(
                                  selected: index == nextIndex,
                                  onTap: () => routeProgress.select(index),
                                  leading: CircleAvatar(
                                    backgroundColor: index == nextIndex ? const Color(0xFF4EAA70) : const Color(0xFFDDF4E5),
                                    child: Text('${index + 1}', style: TextStyle(color: index == nextIndex ? Colors.white : const Color(0xFF17452D))),
                                  ),
                                  title: Text(trigger.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  subtitle: Text(
                                    '${trigger.point.latitude.toStringAsFixed(5)}, ${trigger.point.longitude.toStringAsFixed(5)} · arrival ${trigger.radius.round()} m',
                                  ),
                                  trailing: Wrap(
                                    spacing: 0,
                                    children: [
                                      IconButton(
                                        tooltip: 'Preview arrival announcement',
                                        icon: const Icon(Icons.volume_up_outlined),
                                        onPressed: () => _announce(trigger, arrived: true),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete stop',
                                        icon: const Icon(Icons.delete_outline, color: Color(0xFFD56C6C)),
                                        onPressed: () => _delete(index),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      ));
    });
  }
}

// ---------- Add page: record + pick location ----------
class AddPage extends StatefulWidget {
  const AddPage({super.key});
  @override
  State<AddPage> createState() => _AddPageState();
}

class _AddPageState extends State<AddPage> {
  final rec = AudioRecorder();
  final nameCtl = TextEditingController();
  final arrivalCtl = TextEditingController();
  final approachCtl = TextEditingController();
  final previewTts = FlutterTts();
  String languageCode = 'en-US';
  Position? currentPosition;
  final MapController mapController = MapController();
  bool mapReady = false;
  String? path; // arrived voice
  String? approachPath; // optional approaching voice
  String? recordingWhich; // 'arrive' | 'approach' | null
  bool get recording => recordingWhich != null;
  double approachRadius = 400;
  LatLng? center = const LatLng(10.0, 76.3);
  LatLng? point;
  double radius = 150;

  @override
  void initState() {
    super.initState();
    arrivalCtl.text = 'You have arrived at {name}.';
    approachCtl.text = 'You are approaching {name}.';
    _locate();
  }

  @override
  void dispose() {
    rec.dispose();
    previewTts.stop();
    nameCtl.dispose();
    arrivalCtl.dispose();
    approachCtl.dispose();
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please enable device location services.')),
          );
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permission is required to fetch your position.')),
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final current = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() {
        currentPosition = position;
        center = current;
        point = current;
      });
      if (mapReady) mapController.move(current, 18);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Location fetched (±${position.accuracy.toStringAsFixed(0)} m)'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not fetch location: $error')),
      );
    }
  }

  Future<void> _locate() async {
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) return;
      final p = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.best,
          timeLimit: Duration(seconds: 20),
        ),
      );
      if (!mounted) return;
      setState(() {
        currentPosition = p;
        center = LatLng(p.latitude, p.longitude);
        point ??= center;
      });
    } catch (error) {
      debugPrint('Initial map location unavailable: $error');
      // Keep the map's default regional view; never fabricate a GPS point.
    }
  }

  Future<void> _toggleRecord(String which) async {
    if (recordingWhich == which) {
      await rec.stop();
      setState(() => recordingWhich = null);
      return;
    }
    if (recording || !await rec.hasPermission()) return;
    final dir = await getApplicationDocumentsDirectory();
    final f =
        '${dir.path}/${which}_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await rec.start(const RecordConfig(), path: f);
    setState(() {
      recordingWhich = which;
      if (which == 'arrive') {
        path = f;
      } else {
        approachPath = f;
      }
    });
  }

  Widget _recordRow(String label, String which, String? file) {
    final active = recordingWhich == which;
    return Row(children: [
      Expanded(child: Text(label)),
      if (file != null && !active)
        const Padding(
            padding: EdgeInsets.only(right: 8),
            child: Icon(Icons.check_circle, color: Colors.green)),
      IconButton.filled(
        onPressed: () => _toggleRecord(which),
        icon: Icon(active ? Icons.stop : Icons.mic),
        style:
        IconButton.styleFrom(backgroundColor: active ? Colors.red : null),
      ),
    ]);
  }

  Future<void> _previewSpeech({required bool arrived}) async {
    final name = nameCtl.text.trim().isEmpty ? 'this location' : nameCtl.text.trim();
    final template = arrived ? arrivalCtl.text : approachCtl.text;
    final fallback = arrived ? 'You have arrived at $name.' : 'You are approaching $name.';
    final message = template.trim().isEmpty ? fallback : template.replaceAll('{name}', name);
    try {
      await previewTts.setLanguage(languageCode);
      await previewTts.setSpeechRate(0.45);
      await previewTts.speak(message);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('TTS preview failed: $error')),
      );
    }
  }

  void _saveAndClose() {
    if (point == null || recording) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Select a map location and stop any active recording.')));
      return;
    }
    final name = nameCtl.text.trim().isEmpty ? 'Location' : nameCtl.text.trim();
    Navigator.pop(
      context,
      VoiceTrigger(
        name, path, point!, radius,
        approachPath: approachPath,
        approachRadius: approachRadius,
        languageCode: languageCode,
        arrivalTemplate: arrivalCtl.text.trim(),
        approachTemplate: approachCtl.text.trim(),
      ),
    );
  }

  Widget _sectionCard({required String title, required IconData icon, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.88),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF80B996).withOpacity(.30)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF17452D).withOpacity(.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFDDF4E5),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: const Color(0xFF328B55), size: 20),
          ),
          const SizedBox(width: 10),
          Text(title, style: const TextStyle(
            fontSize: 16, fontWeight: FontWeight.w800,
            color: Color(0xFF17452D),
          )),
        ]),
        const SizedBox(height: 14),
        child,
      ]),
    );
  }

  Widget _radiusControl({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
    required String helper,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(label,
          style: const TextStyle(fontWeight: FontWeight.w700))),
        Text('${value.round()} m',
          style: const TextStyle(
            color: Color(0xFF328B55), fontWeight: FontWeight.w800)),
      ]),
      Slider(value: value, min: min, max: max, onChanged: onChanged),
      Text(helper, style: const TextStyle(
        color: Color(0xFF64816D), fontSize: 12)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New voice trigger'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              onPressed: recording ? null : _saveAndClose,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Save'),
            ),
          ),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF2FBF5), Color(0xFFE2F4E8), Color(0xFFD5EEDD)],
          ),
        ),
        child: SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _sectionCard(
                        title: 'Location details',
                        icon: Icons.place_outlined,
                        child: Column(children: [
                          TextField(
                            controller: nameCtl,
                            textCapitalization: TextCapitalization.words,
                            decoration: const InputDecoration(
                              labelText: 'Stop name',
                              hintText: 'Example: Central Bus Station',
                              prefixIcon: Icon(Icons.edit_location_alt_outlined),
                            ),
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            value: languageCode,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Announcement language',
                              prefixIcon: Icon(Icons.language),
                            ),
                            items: const [
                              DropdownMenuItem(value: 'en-US', child: Text('English (US)')),
                              DropdownMenuItem(value: 'en-IN', child: Text('English (India)')),
                              DropdownMenuItem(value: 'ml-IN', child: Text('Malayalam')),
                              DropdownMenuItem(value: 'hi-IN', child: Text('Hindi')),
                              DropdownMenuItem(value: 'ta-IN', child: Text('Tamil')),
                            ],
                            onChanged: (value) {
                              if (value == null) return;
                              setState(() {
                                languageCode = value;
                                if (value == 'ml-IN') {
                                  approachCtl.text = '{name} എന്ന സ്ഥലത്തിന് സമീപം എത്തിയിരിക്കുന്നു.';
                                  arrivalCtl.text = 'നിങ്ങൾ {name} എന്ന സ്ഥലത്ത് എത്തിയിരിക്കുന്നു.';
                                } else {
                                  approachCtl.text = 'You are approaching {name}.';
                                  arrivalCtl.text = 'You have arrived at {name}.';
                                }
                              });
                            },
                          ),
                        ]),
                      ),
                      const SizedBox(height: 14),
                      _sectionCard(
                        title: 'Voice announcements',
                        icon: Icons.record_voice_over_outlined,
                        child: Column(children: [
                          _recordRow('Arrival voice recording', 'arrive', path),
                          const Divider(height: 20),
                          _recordRow('Approach voice recording (optional)', 'approach', approachPath),
                          const SizedBox(height: 12),
                          TextField(
                            controller: approachCtl,
                            minLines: 1,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Automatic approaching message',
                              helperText: 'Use {name} to insert the stop name.',
                              alignLabelWithHint: true,
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _previewSpeech(arrived: false),
                              icon: const Icon(Icons.play_arrow),
                              label: const Text('Preview approach'),
                            ),
                          ),
                          TextField(
                            controller: arrivalCtl,
                            minLines: 1,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Automatic arrival message',
                              helperText: 'Use {name} to insert the stop name.',
                              alignLabelWithHint: true,
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _previewSpeech(arrived: true),
                              icon: const Icon(Icons.play_arrow),
                              label: const Text('Preview arrival'),
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 14),
                      _sectionCard(
                        title: 'Announcement distance',
                        icon: Icons.radar_outlined,
                        child: Column(children: [
                          _radiusControl(
                            label: 'Play arrival announcement',
                            value: radius,
                            min: 50,
                            max: 500,
                            helper: 'The arrival message plays when the bus is within this distance.',
                            onChanged: (v) => setState(() => radius = v),
                          ),
                          const SizedBox(height: 12),
                          _radiusControl(
                            label: 'Play approach announcement',
                            value: approachRadius,
                            min: 200,
                            max: 1000,
                            helper: 'The approach message plays before reaching the stop.',
                            onChanged: (v) => setState(() => approachRadius = v),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 14),
                      _sectionCard(
                        title: 'Choose stop on map',
                        icon: Icons.map_outlined,
                        child: Column(children: [
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _useCurrentLocation,
                              icon: const Icon(Icons.my_location),
                              label: const Text('Use my current location'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (point == null)
                            const Text(
                              'Fetch your current location or tap anywhere on the map to select this stop.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Color(0xFF64816D), fontSize: 12),
                            )
                          else
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0F8F2),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(children: [
                                Text('Latitude  ${point!.latitude.toStringAsFixed(6)}',
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text('Longitude  ${point!.longitude.toStringAsFixed(6)}',
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                                if (currentPosition != null)
                                  Text('GPS accuracy ±${currentPosition!.accuracy.toStringAsFixed(0)} m',
                                    style: const TextStyle(
                                      color: Color(0xFF64816D), fontSize: 12)),
                              ]),
                            ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: SizedBox(
                              height: 360,
                              width: double.infinity,
                              child: center == null
                                  ? const Center(child: CircularProgressIndicator())
                                  : FlutterMap(
                                      mapController: mapController,
                                      options: MapOptions(
                                        initialCenter: center!,
                                        initialZoom: 16,
                                        onMapReady: () => mapReady = true,
                                        onTap: (_, p) => setState(() {
                                          point = p;
                                          currentPosition = null;
                                        }),
                                      ),
                                      children: [
                                        TileLayer(
                                          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                          userAgentPackageName: 'com.example.voice_trigger',
                                        ),
                                        if (point != null)
                                          CircleLayer(circles: [
                                            CircleMarker(
                                              point: point!,
                                              radius: radius,
                                              useRadiusInMeter: true,
                                              color: Colors.blue.withOpacity(.16),
                                              borderColor: Colors.blue,
                                              borderStrokeWidth: 2,
                                            ),
                                          ]),
                                        if (point != null)
                                          MarkerLayer(markers: [
                                            Marker(
                                              point: point!,
                                              width: 42,
                                              height: 42,
                                              child: const Icon(
                                                Icons.location_pin,
                                                color: Color(0xFFE34D4D),
                                                size: 42,
                                              ),
                                            ),
                                          ]),
                                      ],
                                    ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text('Tap the map to adjust the exact stop location.',
                            style: TextStyle(color: Color(0xFF64816D), fontSize: 12)),
                        ]),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        onPressed: recording ? null : _saveAndClose,
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 14),
                          child: Text('Save voice trigger'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}