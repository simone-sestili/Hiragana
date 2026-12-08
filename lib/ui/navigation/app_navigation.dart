import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../screens/screens.dart';

/// App navigation shell with bottom navigation.
class AppNavigation extends StatefulWidget {
  const AppNavigation({super.key});

  @override
  State<AppNavigation> createState() => _AppNavigationState();
}

class _AppNavigationState extends State<AppNavigation> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    HomeScreen(),
    HistoryScreen(),
    StatisticsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: _buildBottomNav(theme),
    );
  }

  Widget _buildBottomNav(ThemeData theme) {
    return Container(
      margin: const EdgeInsets.fromLTRB(48, 0, 48, 56),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(100),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(4, (index) {
              final isSelected = _currentIndex == index;
              final destinations = [
                {
                  'icon': Icons.mic_none_rounded,
                  'selectedIcon': Icons.mic_rounded,
                  'label': 'Record',
                },
                {
                  'icon': Icons.history_rounded,
                  'selectedIcon': Icons.history_rounded,
                  'label': 'History',
                },
                {
                  'icon': Icons.bar_chart_outlined,
                  'selectedIcon': Icons.bar_chart_rounded,
                  'label': 'Stats',
                },
                {
                  'icon': Icons.tune_rounded,
                  'selectedIcon': Icons.tune_rounded,
                  'label': 'Settings',
                },
              ];
              return Flexible(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                  child: SizedBox(
                    height: 52,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AnimatedScale(
                          scale: isSelected ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 150),
                          curve: Curves.easeInOut,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            curve: Curves.easeInOut,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.15,
                              ),
                              borderRadius: BorderRadius.circular(100),
                            ),
                            // margin: const EdgeInsets.symmetric(horizontal: 0),
                            height: double.infinity,
                            width: double.infinity,
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isSelected
                                  ? destinations[index]['selectedIcon']
                                        as IconData
                                  : destinations[index]['icon'] as IconData,
                              color: isSelected
                                  ? theme.colorScheme.primary
                                  : theme.iconTheme.color,
                              size: 24,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              destinations[index]['label'] as String,
                              style: TextStyle(
                                fontSize: 12,
                                color: isSelected
                                    ? theme.colorScheme.primary
                                    : theme.textTheme.bodyMedium?.color,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
