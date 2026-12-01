import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hugeicons/hugeicons.dart';
import '../constants.dart';
import 'dashboard_screen.dart';
import 'sms_logs_screen.dart';
import 'settings_screen.dart';
import 'quick_sms_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  bool _composing = false;
  bool _sidebarCollapsed = false;

  void _openQuickSms() {
    if (MediaQuery.sizeOf(context).width < 800) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const QuickSmsScreen()),
      );
    } else {
      setState(() => _composing = true);
    }
  }

  void _selectScreen(int index) {
    setState(() {
      _currentIndex = index;
      _composing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 800;
    return Scaffold(
      body: Row(
        children: [
          if (isWide) _buildSidebar(),
          Expanded(
            child: IndexedStack(
              index: _composing ? 3 : _currentIndex,
              children: [
                DashboardScreen(onQuickSms: _openQuickSms),
                SmsLogsScreen(onQuickSms: _openQuickSms),
                const SettingsScreen(),
                if (_composing)
                  QuickSmsScreen(
                    onBack: () => setState(() => _composing = false),
                  )
                else
                  const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: BottomNavigationBar(
                currentIndex: _currentIndex,
                onTap: _selectScreen,
                type: BottomNavigationBarType.fixed,
                backgroundColor: Colors.white,
                selectedItemColor: AppConstants.primaryColor,
                unselectedItemColor: Colors.grey.shade400,
                selectedLabelStyle: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
                unselectedLabelStyle: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
                items: [
                  BottomNavigationBarItem(
                    icon: HugeIcon(
                      icon: HugeIcons.strokeRoundedDashboardSquare01,
                      color: Colors.grey.shade400,
                      size: 22,
                    ),
                    activeIcon: HugeIcon(
                      icon: HugeIcons.strokeRoundedDashboardSquare01,
                      color: AppConstants.primaryColor,
                      size: 22,
                    ),
                    label: 'Dashboard',
                  ),
                  BottomNavigationBarItem(
                    icon: HugeIcon(
                      icon: HugeIcons.strokeRoundedMessage01,
                      color: Colors.grey.shade400,
                      size: 22,
                    ),
                    activeIcon: HugeIcon(
                      icon: HugeIcons.strokeRoundedMessage01,
                      color: AppConstants.primaryColor,
                      size: 22,
                    ),
                    label: 'SMS Logs',
                  ),
                  BottomNavigationBarItem(
                    icon: HugeIcon(
                      icon: HugeIcons.strokeRoundedSettings01,
                      color: Colors.grey.shade400,
                      size: 22,
                    ),
                    activeIcon: HugeIcon(
                      icon: HugeIcons.strokeRoundedSettings01,
                      color: AppConstants.primaryColor,
                      size: 22,
                    ),
                    label: 'Settings',
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSidebar() {
    final items = [
      (HugeIcons.strokeRoundedDashboardSquare01, 'Dashboard'),
      (HugeIcons.strokeRoundedMessage01, 'SMS Logs'),
      (HugeIcons.strokeRoundedSettings01, 'Settings'),
    ];

    return Container(
      width: _sidebarCollapsed ? 73 : 240,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Colors.grey.shade200)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                _sidebarCollapsed ? 12 : 24,
                28,
                12,
                24,
              ),
              child: Row(
                children: [
                  if (!_sidebarCollapsed) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppConstants.primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const HugeIcon(
                        icon: HugeIcons.strokeRoundedMessage01,
                        color: AppConstants.primaryColor,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RURA',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            'SMS Gateway',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  IconButton(
                    tooltip: _sidebarCollapsed
                        ? 'Expand sidebar'
                        : 'Collapse sidebar',
                    onPressed: () =>
                        setState(() => _sidebarCollapsed = !_sidebarCollapsed),
                    icon: Icon(
                      _sidebarCollapsed ? Icons.menu_open : Icons.menu,
                    ),
                  ),
                ],
              ),
            ),
            if (!_sidebarCollapsed)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  'WORKSPACE',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: Colors.grey.shade500,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            for (var index = 0; index < items.length; index++)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 3,
                ),
                child: Material(
                  color: index == _currentIndex
                      ? AppConstants.primaryColor.withValues(alpha: 0.09)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  child: _sidebarCollapsed
                      ? IconButton(
                          tooltip: items[index].$2,
                          onPressed: () => _selectScreen(index),
                          icon: HugeIcon(
                            icon: items[index].$1,
                            color: index == _currentIndex
                                ? AppConstants.primaryColor
                                : Colors.grey.shade600,
                            size: 21,
                          ),
                        )
                      : ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          selected: index == _currentIndex,
                          leading: HugeIcon(
                            icon: items[index].$1,
                            color: index == _currentIndex
                                ? AppConstants.primaryColor
                                : Colors.grey.shade600,
                            size: 21,
                          ),
                          title: Text(
                            items[index].$2,
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: index == _currentIndex
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: index == _currentIndex
                                  ? AppConstants.primaryColor
                                  : const Color(0xFF475569),
                            ),
                          ),
                          onTap: () => _selectScreen(index),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
