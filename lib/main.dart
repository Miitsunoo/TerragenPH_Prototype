import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

void main() {
  runApp(const TerraGenPHApp());
}

class TerraGenPHApp extends StatelessWidget {
  const TerraGenPHApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Design system colors extracted from images
    const seedColor = Color(0xFF2E7D32); // Primary green from images
    const surfaceColor = Color(0xFFF8FAF5); // Light background from images
    const cardColor = Color(0xFFFFFFFF);

    return MaterialApp(
      title: 'TerraGenPH Prototype',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          brightness: Brightness.light,
          surface: surfaceColor,
          surfaceContainerLowest: cardColor,
          surfaceContainerLow: const Color(0xFFEFF5EB),
          surfaceContainer: const Color(0xFFE0E9DB),
          surfaceContainerHigh: const Color(0xFFD1DCD3),
          surfaceContainerHighest: const Color(0xFFC2CEC5),
        ),
        scaffoldBackgroundColor: surfaceColor,
        cardTheme: CardThemeData(
          color: cardColor,
          elevation: 1,
          shadowColor: Colors.black26,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: surfaceColor,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 1,
          centerTitle: true,
          titleTextStyle: const TextStyle(
            color: Color(0xFF0D1A14),
            fontSize: 20,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.3,
          ),
          iconTheme: const IconThemeData(color: Color(0xFF0D1A14), size: 24),
          actionsIconTheme: const IconThemeData(color: Color(0xFF0D1A14), size: 24),
          toolbarHeight: 56,
        ),
        navigationBarTheme: NavigationBarThemeData(
          height: 72,
          backgroundColor: cardColor,
          surfaceTintColor: Colors.transparent,
          elevation: 8,
          shadowColor: Colors.black12,
          indicatorColor: const Color(0xFFE0E9DB),
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, height: 1.2),
          ),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: Color(0xFF2E7D32), size: 24);
            }
            return const IconThemeData(color: Color(0xFF6B7A6F), size: 24);
          }),
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: seedColor,
          foregroundColor: Colors.white,
          elevation: 4,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          extendedPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
        listTileTheme: const ListTileThemeData(
          contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
          titleTextStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Color(0xFF0D1A14)),
          subtitleTextStyle: TextStyle(fontSize: 13, color: Color(0xFF4A5A4F)),
          leadingAndTrailingTextStyle: TextStyle(fontSize: 13, color: Color(0xFF6B7A6F)),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFFE0E9DB),
          thickness: 1,
          space: 1,
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF0D1A14),
          contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 6,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: cardColor,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          titleTextStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Color(0xFF0D1A14)),
          contentTextStyle: const TextStyle(fontSize: 15, color: Color(0xFF2E3E33)),
        ),
        bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: cardColor,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          elevation: 8,
          showDragHandle: true,
          dragHandleColor: const Color(0xFFC2CEC5),
          dragHandleSize: const Size(36, 4),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4CAF50),
          brightness: Brightness.dark,
          surface: const Color(0xFF121A14),
          surfaceContainerLowest: const Color(0xFF1A231E),
          surfaceContainerLow: const Color(0xFF1F2A24),
          surfaceContainer: const Color(0xFF27342D),
          surfaceContainerHigh: const Color(0xFF2F3E36),
          surfaceContainerHighest: const Color(0xFF384940),
        ),
        scaffoldBackgroundColor: const Color(0xFF121A14),
        cardTheme: CardThemeData(
          color: const Color(0xFF1A231E),
          elevation: 2,
          shadowColor: Colors.black54,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: const Color(0xFF121A14),
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 1,
          centerTitle: true,
          titleTextStyle: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: -0.3),
          iconTheme: const IconThemeData(color: Colors.white, size: 24),
          actionsIconTheme: const IconThemeData(color: Colors.white, size: 24),
          toolbarHeight: 56,
        ),
        navigationBarTheme: NavigationBarThemeData(
          height: 72,
          backgroundColor: const Color(0xFF1A231E),
          surfaceTintColor: Colors.transparent,
          elevation: 8,
          shadowColor: Colors.black54,
          indicatorColor: const Color(0xFF27342D),
          labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, height: 1.2, color: Colors.white)),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: Color(0xFF4CAF50), size: 24);
            }
            return const IconThemeData(color: Color(0xFF8A9A8F), size: 24);
          }),
        ),
        dividerTheme: const DividerThemeData(color: Color(0xFF2F3E36), thickness: 1, space: 1),
      ),
      themeMode: ThemeMode.system,
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  late final AnimationController _fabController;
  late final Animation<double> _fabAnimation;
  late final AnimationController _pageController;

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _fabAnimation = CurvedAnimation(parent: _fabController, curve: Curves.easeOutBack);
    _fabController.forward();

    _pageController = AnimationController(duration: const Duration(milliseconds: 250), vsync: this);
  }

  @override
  void dispose() {
    _fabController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _onTabChanged(int index) {
    if (index != _selectedIndex) {
      _pageController.reverse().then((_) {
        setState(() => _selectedIndex = index);
        _pageController.forward();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? const Color(0xFF121A14) : const Color(0xFFF8FAF5);

    return Scaffold(
      backgroundColor: surfaceColor,
      appBar: _buildAppBar(),
      body: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(begin: const Offset(0.03, 0), end: Offset.zero)
                    .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
                child: child,
              ),
            );
          },
          child: _buildPage(_selectedIndex),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
      floatingActionButton: ScaleTransition(
        scale: _fabAnimation,
        child: FloatingActionButton.extended(
          onPressed: _showQuickActionSheet,
          icon: const Icon(Icons.add_rounded, size: 22),
          label: const Text('New Project', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    return AppBar(
      title: const Text('TerraGenPH'),
      leadingWidth: 56,
      leading: IconButton(
        icon: Icon(isDark ? Icons.menu_rounded : Icons.menu_rounded),
        onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Menu coming soon')),
        ),
        tooltip: 'Menu',
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.search_rounded),
          onPressed: () => _showSearchSheet(),
          tooltip: 'Search',
        ),
        const SizedBox(width: 4),
        IconButton(
          icon: const Icon(Icons.notifications_none_rounded),
          onPressed: () => _showNotificationsSheet(),
          tooltip: 'Notifications',
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildBottomNav() {
    return NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: _onTabChanged,
      animationDuration: const Duration(milliseconds: 300),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard_rounded),
          label: 'Dashboard',
        ),
        NavigationDestination(
          icon: Icon(Icons.terrain_outlined),
          selectedIcon: Icon(Icons.terrain_rounded),
          label: 'Terrain',
        ),
        NavigationDestination(
          icon: Icon(Icons.map_outlined),
          selectedIcon: Icon(Icons.map_rounded),
          label: 'Map',
        ),
        NavigationDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings_rounded),
          label: 'Settings',
        ),
      ],
    );
  }

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return const _DashboardPage(key: ValueKey('dashboard'));
      case 1:
        return const _TerrainPage(key: ValueKey('terrain'));
      case 2:
        return const _MapPage(key: ValueKey('map'));
      case 3:
        return const _SettingsPage(key: ValueKey('settings'));
      default:
        return const _DashboardPage(key: ValueKey('dashboard'));
    }
  }

  void _showQuickActionSheet() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Quick Actions', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _QuickActionButton(
                  icon: Icons.add_photo_alternate_rounded,
                  label: 'New Project',
                  color: const Color(0xFF1976D2),
                  onTap: () => Navigator.pop(context),
                ),
                _QuickActionButton(
                  icon: Icons.terrain_rounded,
                  label: 'Generate',
                  color: const Color(0xFF2E7D32),
                  onTap: () => Navigator.pop(context),
                ),
                _QuickActionButton(
                  icon: Icons.map_rounded,
                  label: 'Open Map',
                  color: const Color(0xFF7B1FA2),
                  onTap: () {
                    Navigator.pop(context);
                    _onTabChanged(2);
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _showSearchSheet() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20, right: 20, top: 8,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Search Projects', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search terrains, projects, locations...',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceContainer,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.filter_list_rounded),
                    label: const Text('Filters'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Search'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showNotificationsSheet() {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      builder: (context) => SizedBox(
        height: 300,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Notifications', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
                  TextButton(onPressed: () => Navigator.pop(context), child: const Text('Clear All')),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                children: [
                  _NotificationTile(
                    icon: Icons.check_circle_rounded,
                    color: const Color(0xFF2E7D32),
                    title: 'Mountain Ridge v2.1 exported',
                    subtitle: '2 hours ago',
                  ),
                  _NotificationTile(
                    icon: Icons.hourglass_empty_rounded,
                    color: const Color(0xFFF57F17),
                    title: 'Valley Generator processing',
                    subtitle: '5 hours ago',
                  ),
                  _NotificationTile(
                    icon: Icons.error_rounded,
                    color: const Color(0xFFC62828),
                    title: 'Coastal Plains generation failed',
                    subtitle: 'Yesterday',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _NotificationTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.15),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.3), width: 1),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
        ],
      ),
    );
  }
}

/// Dashboard Page - Matches wNuyGekW.jpg pattern: welcome card + stats grid + activity list
class _DashboardPage extends StatelessWidget {
  const _DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        _WelcomeCard(),
        const SizedBox(height: 16),
        _StatsGrid(),
        const SizedBox(height: 24),
        _SectionHeader(
          title: 'Recent Activity',
          actionLabel: 'View All',
          onAction: () {},
        ),
        const SizedBox(height: 8),
        _ActivityList(),
      ],
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    return Card(
      elevation: isDark ? 4 : 2,
      shadowColor: isDark ? Colors.black54 : Colors.black26,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: isDark
                ? [const Color(0xFF1B5E20), const Color(0xFF2E7D32)]
                : [colorScheme.primary, colorScheme.primary.withValues(alpha: 0.85)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                  ),
                  child: Icon(Icons.terrain_rounded, size: 32, color: colorScheme.onPrimary),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome to TerraGenPH',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: colorScheme.onPrimary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Generate stunning terrains for your projects',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onPrimary.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _StatChip(
                    icon: Icons.folder_rounded,
                    label: '12 Projects',
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatChip(
                    icon: Icons.terrain_rounded,
                    label: '48 Terrains',
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatChip(
                    icon: Icons.cloud_download_rounded,
                    label: '156 Exports',
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatChip({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
        ],
      ),
    );
  }
}

class _StatsGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final stats = [
      {'label': 'Active Projects', 'value': '12', 'icon': Icons.folder_rounded, 'color': const Color(0xFF1976D2)},
      {'label': 'Terrains Generated', 'value': '48', 'icon': Icons.terrain_rounded, 'color': const Color(0xFF2E7D32)},
      {'label': 'Total Exports', 'value': '156', 'icon': Icons.download_rounded, 'color': const Color(0xFFF57F17)},
      {'label': 'Storage Used', 'value': '2.4 GB', 'icon': Icons.storage_rounded, 'color': const Color(0xFF7B1FA2)},
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.15,
      ),
      itemCount: stats.length,
      itemBuilder: (context, index) {
        final stat = stats[index];
        final color = stat['color'] as Color;
        return Card(
          elevation: 1,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {},
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: color.withValues(alpha: 0.2)),
                    ),
                    child: Icon(stat['icon'] as IconData, color: color, size: 28),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    stat['value'] as String,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    stat['label'] as String,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3)),
        TextButton(onPressed: onAction, child: Text(actionLabel, style: const TextStyle(fontWeight: FontWeight.w600))),
      ],
    );
  }
}

class _ActivityList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final activities = [
      {'title': 'Mountain Ridge v2.1', 'subtitle': 'Exported successfully', 'time': '2h ago', 'icon': Icons.check_circle_rounded, 'color': const Color(0xFF2E7D32)},
      {'title': 'Valley Generator', 'subtitle': 'Processing terrain...', 'time': '5h ago', 'icon': Icons.hourglass_empty_rounded, 'color': const Color(0xFFF57F17)},
      {'title': 'Coastal Plains', 'subtitle': 'Generation failed', 'time': '1d ago', 'icon': Icons.error_rounded, 'color': const Color(0xFFC62828)},
      {'title': 'Desert Dunes v1.0', 'subtitle': 'Completed', 'time': '3d ago', 'icon': Icons.check_circle_rounded, 'color': const Color(0xFF2E7D32)},
    ];

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: List.generate(activities.length * 2 - 1, (index) {
          if (index.isOdd) {
            return Divider(height: 1, indent: 56, endIndent: 16, color: Theme.of(context).colorScheme.outlineVariant);
          }
          final activity = activities[index ~/ 2];
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: (activity['color'] as Color).withValues(alpha: 0.12),
              child: Icon(activity['icon'] as IconData, color: activity['color'] as Color, size: 20),
            ),
            title: Text(activity['title'] as String, style: const TextStyle(fontWeight: FontWeight.w500)),
            subtitle: Text(activity['subtitle'] as String),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(activity['time'] as String, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                const SizedBox(height: 2),
                Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 20),
              ],
            ),
            onTap: () {},
          );
        }),
      ),
    );
  }
}

/// Terrain Page - Matches fhamEpcA.jpg: stacked terrain type cards
class _TerrainPage extends StatelessWidget {
  const _TerrainPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Text('Terrain Types', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3)),
        const SizedBox(height: 8),
        Text(
          'Choose a biome to generate procedural terrain',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),
        _TerrainTypeCard(
          title: 'Mountain',
          description: 'Generate realistic mountain ranges with erosion simulation',
          icon: Icons.landscape_rounded,
          color: const Color(0xFF6D4C41),
          gradientColors: [const Color(0xFF8D6E63), const Color(0xFF6D4C41)],
          onTap: () {},
        ),
        const SizedBox(height: 12),
        _TerrainTypeCard(
          title: 'Valley',
          description: 'Create deep valleys and canyons with river networks',
          icon: Icons.nature_rounded,
          color: const Color(0xFF2E7D32),
          gradientColors: [const Color(0xFF4CAF50), const Color(0xFF2E7D32)],
          onTap: () {},
        ),
        const SizedBox(height: 12),
        _TerrainTypeCard(
          title: 'Coastal',
          description: 'Procedural coastlines, beaches, and tidal zones',
          icon: Icons.beach_access_rounded,
          color: const Color(0xFF1565C0),
          gradientColors: [const Color(0xFF42A5F5), const Color(0xFF1565C0)],
          onTap: () {},
        ),
        const SizedBox(height: 12),
        _TerrainTypeCard(
          title: 'Desert',
          description: 'Sand dunes, mesas, and arid landscape formations',
          icon: Icons.wb_sunny_rounded,
          color: const Color(0xFFF57F17),
          gradientColors: [const Color(0xFFFFB300), const Color(0xFFF57F17)],
          onTap: () {},
        ),
      ],
    );
  }
}

class _TerrainTypeCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  const _TerrainTypeCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.gradientColors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      elevation: isDark ? 3 : 1,
      shadowColor: isDark ? Colors.black54 : Colors.black12,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: gradientColors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 30),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3)),
                    const SizedBox(height: 4),
                    Text(description, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant, height: 1.4)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.onSurfaceVariant, size: 22),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Map Page - Matches LAS6Sx1w.jpg and ckHVuORA.jpg: full-screen map with overlay cards
class _MapPage extends StatelessWidget {
  const _MapPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _MapPageContent();
  }
}

/// Settings Page - Matches f7p3B4y2.jpg: simple list with sections
class _SettingsPage extends StatelessWidget {
  const _SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      children: [
        Text('Settings', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.3)),
        const SizedBox(height: 8),
        Text(
          'Customize your TerraGenPH experience',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 20),

        // Appearance Section
        _SettingsSection(
          title: 'Appearance',
          children: [
            _SettingsTile(
              title: 'Theme',
              subtitle: 'Light, Dark, or System default',
              icon: Icons.palette_rounded,
              trailing: const _ThemeSelector(),
              onTap: () {},
            ),
            _SettingsTile(
              title: 'Export Quality',
              subtitle: 'Default resolution for exports',
              icon: Icons.high_quality_rounded,
              trailing: const _QualitySelector(),
              onTap: () {},
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Preferences Section
        _SettingsSection(
          title: 'Preferences',
          children: [
            _SettingsTile(
              title: 'Auto-save Projects',
              subtitle: 'Automatically save changes',
              icon: Icons.save_rounded,
              trailing: Switch(value: true, onChanged: (_) {}),
              onTap: () {},
            ),
            _SettingsTile(
              title: 'Notifications',
              subtitle: 'Receive completion alerts',
              icon: Icons.notifications_rounded,
              trailing: Switch(value: false, onChanged: (_) {}),
              onTap: () {},
            ),
            _SettingsTile(
              title: 'Auto-generate Preview',
              subtitle: 'Show live preview while editing',
              icon: Icons.preview_rounded,
              trailing: Switch(value: true, onChanged: (_) {}),
              onTap: () {},
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Storage Section
        _SettingsSection(
          title: 'Storage & Data',
          children: [
            _SettingsTile(
              title: 'Clear Cache',
              subtitle: 'Free up storage space',
              icon: Icons.cleaning_services_rounded,
              textColor: const Color(0xFFF57F17),
              onTap: () {},
            ),
            _SettingsTile(
              title: 'Export All Data',
              subtitle: 'Download your projects and settings',
              icon: Icons.download_rounded,
              onTap: () {},
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Danger Zone
        _SettingsSection(
          title: 'Danger Zone',
          children: [
            _SettingsTile(
              title: 'Reset App Data',
              subtitle: 'Delete all projects and settings',
              icon: Icons.delete_forever_rounded,
              textColor: const Color(0xFFC62828),
              onTap: () {},
            ),
          ],
        ),

        const SizedBox(height: 24),

        // About Card
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.terrain_rounded, size: 40, color: Theme.of(context).colorScheme.onPrimaryContainer),
                ),
                const SizedBox(height: 16),
                Text('TerraGenPH Prototype', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('v1.0.0', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                const SizedBox(height: 8),
                Text(
                  'Built with Flutter • Material 3\nProcedural terrain generation for Philippines',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _SettingsSection({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(title.toUpperCase(), style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.5, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Widget? trailing;
  final Color? textColor;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.trailing,
    this.textColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: textColor ?? Theme.of(context).colorScheme.primary, size: 24),
      title: Text(title, style: TextStyle(color: textColor, fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle),
      trailing: trailing,
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  const _ThemeSelector();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<ThemeMode>(
      initialValue: ThemeMode.system,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('System', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ],
        ),
      ),
      itemBuilder: (context) => [
        const PopupMenuItem(value: ThemeMode.light, child: Text('Light')),
        const PopupMenuItem(value: ThemeMode.dark, child: Text('Dark')),
        const PopupMenuItem(value: ThemeMode.system, child: Text('System Default')),
      ],
    );
  }
}

class _QualitySelector extends StatelessWidget {
  const _QualitySelector();

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      initialValue: 'high',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('High (2048)', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ],
        ),
      ),
      itemBuilder: (context) => [
        const PopupMenuItem(value: 'low', child: Text('Low (512×512)')),
        const PopupMenuItem(value: 'medium', child: Text('Medium (1024×1024)')),
        const PopupMenuItem(value: 'high', child: Text('High (2048×2048)')),
        const PopupMenuItem(value: 'ultra', child: Text('Ultra (4096×4096)')),
      ],
    );
  }
}

/// OpenStreetMap page using flutter_map - no API key required!
/// Uses OpenStreetMap tiles (free, no key needed)
class _MapPageContent extends StatefulWidget {
  const _MapPageContent();

  @override
  State<_MapPageContent> createState() => _MapPageContentState();
}

class _MapPageContentState extends State<_MapPageContent> {
  final MapController _mapController = MapController();
  Position? _currentPosition;
  bool _isLoadingLocation = false;
  final List<Marker> _markers = [];
  final List<Polygon> _polygons = [];
  String _tileLayer = 'osm'; // 'osm', 'satellite', 'terrain'

  // Default to Manila, Philippines
  static const LatLng _initialCenter = LatLng(14.5995, 120.9842);
  static const double _initialZoom = 12.0;

  @override
  void initState() {
    super.initState();
    _addSampleTerrainPolygons();
    _addSampleMarkers();
  }

  void _addSampleTerrainPolygons() {
    // Sample terrain areas around Manila (using latlong2 LatLng)
    _polygons.addAll([
      Polygon(
        points: [
          const LatLng(14.65, 121.05),
          const LatLng(14.70, 121.05),
          const LatLng(14.70, 121.10),
          const LatLng(14.65, 121.10),
        ],
        color: const Color(0xFF6D4C41).withValues(alpha: 0.25),
        borderColor: const Color(0xFF6D4C41),
        borderStrokeWidth: 2,
        isDotted: false,
      ),
      Polygon(
        points: [
          const LatLng(14.50, 120.95),
          const LatLng(14.55, 120.95),
          const LatLng(14.55, 121.00),
          const LatLng(14.50, 121.00),
        ],
        color: const Color(0xFF2E7D32).withValues(alpha: 0.25),
        borderColor: const Color(0xFF2E7D32),
        borderStrokeWidth: 2,
        isDotted: false,
      ),
      Polygon(
        points: [
          const LatLng(14.45, 120.90),
          const LatLng(14.50, 120.90),
          const LatLng(14.50, 120.95),
          const LatLng(14.45, 120.95),
        ],
        color: const Color(0xFF1565C0).withValues(alpha: 0.25),
        borderColor: const Color(0xFF1565C0),
        borderStrokeWidth: 2,
        isDotted: false,
      ),
    ]);
  }

  void _addSampleMarkers() {
    // Add markers for terrain generation points
    _markers.addAll([
      Marker(
        point: const LatLng(14.675, 121.075),
        width: 40,
        height: 40,
        child: _buildMarkerIcon(const Color(0xFFE65100), Icons.terrain_rounded, 'Mountain'),
      ),
      Marker(
        point: const LatLng(14.525, 120.975),
        width: 40,
        height: 40,
        child: _buildMarkerIcon(const Color(0xFF2E7D32), Icons.terrain_rounded, 'Valley'),
      ),
      Marker(
        point: const LatLng(14.475, 120.925),
        width: 40,
        height: 40,
        child: _buildMarkerIcon(const Color(0xFF1565C0), Icons.waves_rounded, 'Coastal'),
      ),
    ]);
  }

  Widget _buildMarkerIcon(Color color, IconData icon, String type) {
    return GestureDetector(
      onTap: () => _generateTerrainAtLocation(type),
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: Colors.black26, blurRadius: 4, offset: const Offset(0, 2)),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showSnackBar('Location services are disabled');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showSnackBar('Location permission denied');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showSnackBar('Location permissions permanently denied');
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentPosition = position;
      });

      _mapController.move(
        LatLng(position.latitude, position.longitude),
        15.0,
      );

      _addCurrentLocationMarker();
      _showSnackBar('Found your location!');
    } catch (e) {
      _showSnackBar('Error getting location: $e');
    } finally {
      setState(() => _isLoadingLocation = false);
    }
  }

  void _addCurrentLocationMarker() {
    if (_currentPosition == null) return;

    _markers.removeWhere((m) => (m.key?.toString() ?? '').contains('current'));
    _markers.add(
      Marker(
        key: const ValueKey('current_location'),
        point: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
        width: 40,
        height: 40,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1976D2),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4, offset: const Offset(0, 2))],
          ),
          child: const Icon(Icons.my_location_rounded, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  void _generateTerrainAtLocation(String type) {
    _showSnackBar('Generating $type terrain...');
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  TileLayer _getTileLayer() {
    switch (_tileLayer) {
      case 'satellite':
        return TileLayer(
          urlTemplate: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
          userAgentPackageName: 'com.terragenph.app',
        );
      case 'terrain':
        return TileLayer(
          urlTemplate: 'https://{s}.tile.opentopomap.org/{z}/{x}/{y}.png',
          subdomains: const ['a', 'b', 'c'],
          userAgentPackageName: 'com.terragenph.app',
        );
      default: // 'osm'
        return TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.terragenph.app',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    return Stack(
      children: [
        // Full-screen Flutter Map (OpenStreetMap)
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _initialCenter,
            initialZoom: _initialZoom,
            minZoom: 3,
            maxZoom: 19,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onTap: (_, point) {
              // Add a marker on long press would need onLongPress
              // For now, remove any user tap markers
              _markers.removeWhere((m) => (m.key?.toString() ?? '').contains('user_tap'));
              setState(() {});
            },
            onLongPress: (_, point) {
              setState(() {
                _markers.add(
                  Marker(
                    key: const ValueKey('user_tap'),
                    point: point,
                    width: 40,
                    height: 40,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4, offset: const Offset(0, 2))],
                      ),
                      child: const Icon(Icons.place_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                );
              });
            },
          ),
          children: [
            _getTileLayer(),
            // Polygons layer
            PolygonLayer(polygons: _polygons),
            // Markers layer
            MarkerLayer(markers: _markers),
            // Current location marker (on top)
            if (_currentPosition != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                    width: 40,
                    height: 40,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1976D2),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4, offset: const Offset(0, 2))],
                      ),
                      child: const Icon(Icons.my_location_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
          ],
        ),

        // Top toolbar card - matches design pattern from images
        Positioned(
          top: MediaQuery.of(context).padding.top + 12,
          left: 16,
          right: 16,
          child: Card(
            elevation: isDark ? 6 : 4,
            shadowColor: isDark ? Colors.black54 : Colors.black26,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.map_rounded, color: colorScheme.onPrimaryContainer, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Terrain Map View', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2)),
                        Text('Manila, Philippines', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  _isLoadingLocation
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : IconButton(
                          onPressed: _getCurrentLocation,
                          icon: const Icon(Icons.my_location_rounded),
                          tooltip: 'My Location',
                          style: IconButton.styleFrom(
                            backgroundColor: colorScheme.primaryContainer,
                            foregroundColor: colorScheme.onPrimaryContainer,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    initialValue: _tileLayer,
                    icon: Icon(Icons.layers_rounded, color: colorScheme.onSurface, size: 22),
                    tooltip: 'Map Layer',
                    onSelected: (layer) {
                      setState(() => _tileLayer = layer);
                      _showSnackBar('Map layer: ${layer == 'osm' ? 'OpenStreetMap' : layer == 'satellite' ? 'Satellite' : 'Terrain'}');
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(value: 'osm', child: Row(children: [Icon(Icons.map_rounded, size: 20), SizedBox(width: 12), Text('OpenStreetMap')])),
                      const PopupMenuItem(value: 'satellite', child: Row(children: [Icon(Icons.satellite_rounded, size: 20), SizedBox(width: 12), Text('Satellite (ArcGIS)')])),
                      const PopupMenuItem(value: 'terrain', child: Row(children: [Icon(Icons.terrain_rounded, size: 20), SizedBox(width: 12), Text('Terrain (OpenTopoMap)')])),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

        // Bottom legend & actions panel - matches design from images
        Positioned(
          bottom: MediaQuery.of(context).padding.bottom + 12,
          left: 16,
          right: 16,
          child: Card(
            elevation: isDark ? 6 : 4,
            shadowColor: isDark ? Colors.black54 : Colors.black26,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Legend
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _MapLegendItem(color: const Color(0xFF6D4C41), label: 'Mountain'),
                      const SizedBox(width: 20),
                      _MapLegendItem(color: const Color(0xFF2E7D32), label: 'Valley'),
                      const SizedBox(width: 20),
                      _MapLegendItem(color: const Color(0xFF1565C0), label: 'Coastal'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  // Action buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _MapActionButton(
                        icon: Icons.add_location_rounded,
                        label: 'Add Point',
                        color: const Color(0xFF1976D2),
                        onTap: () => _showSnackBar('Long press map to add point'),
                      ),
                      _MapActionButton(
                        icon: Icons.terrain_rounded,
                        label: 'Generate All',
                        color: const Color(0xFF2E7D32),
                        onTap: () => _showSnackBar('Batch terrain generation started'),
                      ),
                      _MapActionButton(
                        icon: Icons.download_rounded,
                        label: 'Export Map',
                        color: const Color(0xFFF57F17),
                        onTap: () => _showSnackBar('Preparing map export...'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MapLegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _MapLegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.4),
            border: Border.all(color: color, width: 2),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    );
  }
}

class _MapActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _MapActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withValues(alpha: 0.3)),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 6),
            Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}