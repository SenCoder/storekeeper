import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/auth_service.dart';
import 'pages/login_page.dart';
import 'pages/home_page.dart';
import 'pages/warehouse_page.dart';
import 'pages/data_page.dart';
import 'pages/profile_page.dart';

void main() {
  runApp(const StorekeeperApp());
}

class StorekeeperApp extends StatelessWidget {
  const StorekeeperApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthService(),
      child: Consumer<AuthService>(
        builder: (context, authService, _) {
          return MaterialApp(
            title: 'Storekeeper',
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.light,
              scaffoldBackgroundColor: const Color(0xFFF8F9F4),
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color(0xFF006838),
                primary: const Color(0xFF006838),
                primaryContainer: const Color(0xFFD4EDDA),
                secondaryContainer: const Color(0xFFF5F5DC),
                surface: Colors.white,
                background: const Color(0xFFF8F9F4),
              ),
              cardTheme: CardThemeData(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              chipTheme: ChipThemeData(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                labelPadding: EdgeInsets.zero,
              ),
              inputDecorationTheme: InputDecorationTheme(
                filled: true,
                fillColor: const Color(0xFFEEF0E8),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: const BorderSide(color: Color(0xFF006838), width: 1.5),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFFF8F9F4),
                elevation: 0,
                centerTitle: true,
                titleTextStyle: TextStyle(
                  color: Color(0xFF1A1A1A),
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            home: authService.isLoggedIn
                ? const MainScaffold()
                : const LoginPage(),
          );
        },
      ),
    );
  }
}

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;

  final List<Map<String, dynamic>> _pages = const [
    {'widget': HomePage(), 'label': '首页', 'icon': Icons.home_outlined, 'activeIcon': Icons.home},
    {'widget': WarehousePage(), 'label': '仓库', 'icon': Icons.warehouse_outlined, 'activeIcon': Icons.warehouse},
    {'widget': DataPage(), 'label': '数据', 'icon': Icons.bar_chart_outlined, 'activeIcon': Icons.bar_chart},
    {'widget': ProfilePage(), 'label': '我的', 'icon': Icons.person_outline, 'activeIcon': Icons.person},
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages.map((p) => p['widget'] as Widget).toList(),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(_pages.length, (i) {
                final page = _pages[i];
                final isSelected = i == _currentIndex;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _currentIndex = i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: isSelected
                            ? BoxDecoration(
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                              )
                            : null,
                        child: Icon(
                          isSelected ? page['activeIcon'] : page['icon'],
                          color: isSelected ? Colors.white : Colors.grey[500],
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        page['label'],
                        style: TextStyle(
                          fontSize: 11,
                          color: isSelected ? theme.colorScheme.primary : Colors.grey[500],
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
