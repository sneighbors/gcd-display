import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'ble/ble_manager.dart';
import 'models/gcd_state.dart';
import 'screens/connect_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/weather_screen.dart';
import 'screens/messages_screen.dart';
import 'screens/status_screen.dart';
import 'screens/settings_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  WakelockPlus.enable();
  runApp(const GcdApp());
}

class GcdApp extends StatelessWidget {
  const GcdApp({super.key});

  @override
  Widget build(BuildContext context) {
    final gcdState = GcdState();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: gcdState),
        ChangeNotifierProvider(create: (_) => BleManager(gcdState)),
      ],
      child: MaterialApp(
        title: 'GCD Display',
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: const Color(0xFF0D1117),
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF00C8FF),
            secondary: Color(0xFF00E676),
          ),
          sliderTheme: const SliderThemeData(
            thumbColor: Color(0xFF00C8FF),
          ),
        ),
        home: const _AppShell(),
      ),
    );
  }
}

class _AppShell extends StatefulWidget {
  const _AppShell();

  @override
  State<_AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<_AppShell> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      WakelockPlus.enable();
    } else if (state == AppLifecycleState.paused ||
               state == AppLifecycleState.inactive) {
      WakelockPlus.disable();
    }
  }

  static const _screens = [
    DashboardScreen(),
    WeatherScreen(),
    MessagesScreen(),
    StatusScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<GcdState>();

    // Show connect screen when not connected
    if (!state.connected) {
      return const ConnectScreen();
    }

    return Scaffold(
      body: _screens[_tab],
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF161B22),
        indicatorColor: const Color(0xFF00C8FF).withValues(alpha: 0.15),
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard, color: Color(0xFF00C8FF)),
            label: 'Dashboard',
          ),
          const NavigationDestination(
            icon: Icon(Icons.cloud_outlined),
            selectedIcon: Icon(Icons.cloud, color: Color(0xFF00C8FF)),
            label: 'Weather',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: state.unreadDms > 0,
              label: Text('${state.unreadDms}'),
              child: const Icon(Icons.chat_bubble_outline),
            ),
            selectedIcon:
                const Icon(Icons.chat_bubble, color: Color(0xFF00C8FF)),
            label: 'Messages',
          ),
          const NavigationDestination(
            icon: Icon(Icons.info_outline),
            selectedIcon: Icon(Icons.info, color: Color(0xFF00C8FF)),
            label: 'Status',
          ),
          const NavigationDestination(
            icon: Icon(Icons.tune),
            selectedIcon: Icon(Icons.tune, color: Color(0xFF00C8FF)),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
