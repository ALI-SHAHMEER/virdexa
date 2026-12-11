import 'package:flutter/material.dart';
import '../l10n.dart';
import '../main.dart';
import '../theme.dart';
import '../models/field.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import 'farms_screen.dart';
import 'dashboard_screen.dart';
import 'imagery_screen.dart';
import 'analytics_screen.dart';
import 'smart_farming_screen.dart';
import 'profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _tab = 0;
  Field? _selectedField;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Reset to Farms tab whenever app goes to background so it starts fresh.
    if (!mounted) return;
    if (state == AppLifecycleState.paused) {
      setState(() {
        _tab = 0;
        _selectedField = null;
      });
    }
  }

  void _onFieldSelected(Field field) {
    setState(() {
      _selectedField = field;
      _tab = 1;
    });
  }

  Future<void> _logout() async {
    await ApiService.clearToken();
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      FarmsScreen(
          onFieldSelected: _onFieldSelected,
          selectedField: _selectedField),
      DashboardScreen(selectedField: _selectedField),
      ImageryScreen(selectedField: _selectedField),
      AnalyticsScreen(selectedField: _selectedField),
      SmartFarmingScreen(selectedField: _selectedField),
      const ProfileScreen(),
    ];

    return ValueListenableBuilder<bool>(
      valueListenable: darkNotifier,
      builder: (context, dark, _) {
      return ValueListenableBuilder<String>(
      valueListenable: langNotifier,
      builder: (context, lang, _) {
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                const Icon(Icons.grass, size: 22),
                const SizedBox(width: 8),
                Text('Virdexa'),
                if (_selectedField != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _selectedField!.name,
                      style: TextStyle(
                          fontSize: 12, color: Colors.white70),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              ValueListenableBuilder<bool>(
                valueListenable: darkNotifier,
                builder: (_, d, __) => IconButton(
                  tooltip: d ? 'Light Mode' : 'Dark Mode',
                  onPressed: () => darkNotifier.value = !darkNotifier.value,
                  icon: Icon(
                    d ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                    color: Colors.white,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => langNotifier.value =
                    langNotifier.value == 'en' ? 'ur' : 'en',
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    lang == 'en' ? 'اردو' : 'EN',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
          body: IndexedStack(index: _tab, children: tabs),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _tab,
            onTap: (i) => setState(() => _tab = i),
            items: [
              BottomNavigationBarItem(
                  icon: const Icon(Icons.home_outlined),
                  activeIcon: const Icon(Icons.home),
                  label: tr('farms')),
              BottomNavigationBarItem(
                  icon: const Icon(Icons.bar_chart_outlined),
                  activeIcon: const Icon(Icons.bar_chart),
                  label: tr('dashboard')),
              BottomNavigationBarItem(
                  icon: const Icon(Icons.satellite_alt_outlined),
                  activeIcon: const Icon(Icons.satellite_alt),
                  label: tr('imagery')),
              BottomNavigationBarItem(
                  icon: const Icon(Icons.show_chart_outlined),
                  activeIcon: const Icon(Icons.show_chart),
                  label: tr('analytics')),
              BottomNavigationBarItem(
                  icon: const Icon(Icons.wb_sunny_outlined),
                  activeIcon: const Icon(Icons.wb_sunny),
                  label: tr('smart_farming')),
              BottomNavigationBarItem(
                  icon: const Icon(Icons.person_outlined),
                  activeIcon: const Icon(Icons.person),
                  label: tr('profile')),
            ],
          ),
        );
      },
      );
      },
    );
  }
}
