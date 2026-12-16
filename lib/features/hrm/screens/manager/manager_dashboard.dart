import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';

import 'package:auth_ui_app/common/widgets/sync/global_sync_indicator.dart';
import 'package:auth_ui_app/features/authentication/screens/login/login.dart';
import 'package:auth_ui_app/features/hrm/controllers/controllers.dart';
import 'package:auth_ui_app/features/hrm/screens/common/me_screen.dart';
import 'package:auth_ui_app/features/hrm/screens/manager/manager_approvals_screen.dart';
import 'package:auth_ui_app/features/hrm/screens/manager/manager_attendance_screen.dart';
import 'package:auth_ui_app/features/hrm/screens/manager/manager_payroll_screen.dart';
import 'package:auth_ui_app/features/hrm/screens/manager/manager_targets_screen.dart';
import 'package:auth_ui_app/features/hrm/screens/manager/manager_tasks_screen.dart';
import 'package:auth_ui_app/features/hrm/screens/manager/manager_team_screen.dart';
import 'package:auth_ui_app/services/auth_service.dart';
import 'package:auth_ui_app/services/notification_engine_service.dart';
import 'package:auth_ui_app/services/payroll_service.dart';
import 'package:auth_ui_app/utils/constants/app_design_system.dart' show AppColors;

class ManagerDashboardScreen extends StatefulWidget {
  final VoidCallback? onSwitchToStaffMode;

  const ManagerDashboardScreen({
    super.key,
    this.onSwitchToStaffMode,
  });

  @override
  State<ManagerDashboardScreen> createState() => _ManagerDashboardScreenState();
}

class _ManagerDashboardScreenState extends State<ManagerDashboardScreen> {
  int _currentNavIndex = 0;
  final ManagerDashboardController dashboardController = ManagerDashboardController.instance;
  final PayrollService _payrollService = PayrollService.instance;

  @override
  void initState() {
    super.initState();
    dashboardController.refreshAllDashboardData();
  }

  void _handleLogout() {
    Get.defaultDialog(
      title: "Confirm Logout",
      titleStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A)),
      middleText: "Are you sure you want to sign out from your Manager account?",
      middleTextStyle: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
      textConfirm: "Log Out",
      textCancel: "Cancel",
      confirmTextColor: Colors.white,
      buttonColor: const Color(0xFFEF4444),
      cancelTextColor: const Color(0xFF64748B),
      onConfirm: () async {
        await AuthService.instance.logout();
        Get.offAll(() => const LoginScreen());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget activeBody;
    switch (_currentNavIndex) {
      case 1:
        activeBody = ManagerTeamScreen(onBack: () => setState(() => _currentNavIndex = 0));
        break;
      case 2:
        activeBody = ManagerAttendanceScreen(onBack: () => setState(() => _currentNavIndex = 0));
        break;
      case 3:
        activeBody = ManagerApprovalsScreen(onBack: () => setState(() => _currentNavIndex = 0));
        break;
      case 4:
        activeBody = ManagerTargetsScreen(onBack: () => setState(() => _currentNavIndex = 0));
        break;
      case 5:
        activeBody = MeScreen(
          onBackToDashboard: () => setState(() => _currentNavIndex = 0),
          onNavigateToTab: (index) => setState(() => _currentNavIndex = index),
        );
        break;
      case 6:
        activeBody = ManagerTasksScreen(onBack: () => setState(() => _currentNavIndex = 0));
        break;
      case 7:
        activeBody = ManagerPayrollScreen(onBack: () => setState(() => _currentNavIndex = 0));
        break;
      case 0:
      default:
        activeBody = _buildProfessionalManagerDashboard();
        break;
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: KeyedSubtree(key: ValueKey(_currentNavIndex), child: activeBody),
          ),
        ),
        bottomNavigationBar: _buildManagerBottomNav(),
      ),
    );
  }

  // ============================================================================
  // PROFESSIONAL EXECUTIVE MANAGER DASHBOARD HOME
  // ============================================================================
  Widget _buildProfessionalManagerDashboard() {
    final unreadNotifs = NotificationEngineService.instance.getUnreadCount();
    final todayDateStr = DateFormat('EEEE, dd MMM yyyy').format(DateTime.now());

    return RefreshIndicator(
      onRefresh: () => dashboardController.refreshAllDashboardData(),
      color: AppColors.primary,
      child: Column(
        children: [
          // 1. EXECUTIVE TOP APP BAR & PROFILE HEADER
          _buildExecutiveHeader(todayDateStr, unreadNotifs),

          // 2. MAIN SCROLLABLE DASHBOARD BODY
          Expanded(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // KPI GRID CARDS (4 METRICS)
                  _buildKpiMetricsGrid(),
                  const SizedBox(height: 18),

                  // ACTIONABLE ALERTS CENTER (If there are pending items)
                  _buildActionableAlertsBanner(),
                  const SizedBox(height: 18),

                  // 5 CORE SECTIONS OPERATIONS HUB (5 QUICK TILES)
                  const Text(
                    "5 CORE MANAGEMENT MODULES",
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.6),
                  ),
                  const SizedBox(height: 10),
                  _buildOperationsHubGrid(),
                  const SizedBox(height: 22),

                  // TEAM SALES TARGET BENCHMARK
                  _buildTeamSalesTargetCard(),
                  const SizedBox(height: 22),

                  // DIRECT REPORTS SUMMARY
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "TEAM QUICK DIRECTORY",
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B), letterSpacing: 0.6),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _currentNavIndex = 1),
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero),
                        child: const Text(
                          "View Full Directory →",
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _buildTeamMemberCard("Alex Rahman", "Sales Executive", "Active", "BDT 40,000", const Color(0xFF059669)),
                  _buildTeamMemberCard("Sarah Khan", "Sales Executive", "Active", "BDT 35,000", AppColors.primary),
                  _buildTeamMemberCard("Tanvir Ahmed", "Business Analyst", "Active", "BDT 45,000", const Color(0xFF7C3AED)),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 1. EXECUTIVE HEADER
  // ==========================================
  Widget _buildExecutiveHeader(String dateStr, int unreadNotifs) {
    final user = AuthService.instance.getCurrentUser();
    final userName = user?.name ?? "Manager";
    final userRole = user?.roles.isNotEmpty == true ? user!.roles.first.toUpperCase() : "HR / ADMIN";

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: () => setState(() => _currentNavIndex = 5),
            borderRadius: BorderRadius.circular(12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    userName.isNotEmpty ? userName[0] : "M",
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)),
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(4)),
                          child: Text(userRole, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.primary)),
                        ),
                        const SizedBox(width: 8),
                        Text(dateStr, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          Row(
            children: [
              const GlobalSyncIndicator(),
              const SizedBox(width: 4),
              IconButton(
                icon: const Icon(Icons.refresh_rounded, color: AppColors.primary, size: 22),
                tooltip: "Refresh Dashboard",
                onPressed: () => dashboardController.refreshAllDashboardData(),
              ),
              if (widget.onSwitchToStaffMode != null)
                IconButton(
                  icon: const Icon(Iconsax.user_tag, color: Color(0xFF64748B), size: 22),
                  tooltip: "Switch to Staff View",
                  onPressed: widget.onSwitchToStaffMode,
                ),
              IconButton(
                icon: const Icon(Icons.logout_rounded, color: Color(0xFFEF4444), size: 22),
                tooltip: "Logout",
                onPressed: () => _handleLogout(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 2. KPI METRICS GRID (4 CARDS)
  // ==========================================
  Widget _buildKpiMetricsGrid() {
    return Obx(() {
      final activeStaff = dashboardController.totalActiveEmployees.value;
      final presentToday = dashboardController.presentTodayCount.value;
      final pendingLeaves = dashboardController.pendingLeavesCount.value;
      final pendingTasks = dashboardController.pendingTasksCount.value;

      return GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.55,
        children: [
          _buildKpiCard(
            title: "Staff Attendance",
            value: "$presentToday Present",
            subtitle: "Today's Verified Count",
            icon: Iconsax.calendar_tick,
            accentColor: const Color(0xFF059669),
            bgColor: const Color(0xFFF0FDF4),
            borderColor: const Color(0xFFBBF7D0),
            onTap: () => setState(() => _currentNavIndex = 2),
          ),
          _buildKpiCard(
            title: "Total Staff",
            value: "$activeStaff Active",
            subtitle: "Employees Onboarded",
            icon: Iconsax.people,
            accentColor: AppColors.primary,
            bgColor: AppColors.primaryLight,
            borderColor: AppColors.primaryMid,
            onTap: () => setState(() => _currentNavIndex = 1),
          ),
          _buildKpiCard(
            title: "Leave Queue",
            value: "$pendingLeaves Pending",
            subtitle: "Requires Approval",
            icon: Iconsax.verify,
            accentColor: const Color(0xFF7C3AED),
            bgColor: const Color(0xFFFAF5FF),
            borderColor: const Color(0xFFE9D5FF),
            onTap: () => setState(() => _currentNavIndex = 3),
          ),
          _buildKpiCard(
            title: "Task Approvals",
            value: "$pendingTasks Submissions",
            subtitle: "Daily Branch Tasks",
            icon: Iconsax.task_square,
            accentColor: const Color(0xFFD97706),
            bgColor: const Color(0xFFFFFBEB),
            borderColor: const Color(0xFFFDE68A),
            onTap: () => setState(() => _currentNavIndex = 6),
          ),
        ],
      );
    });
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required Color bgColor,
    required Color borderColor,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [BoxShadow(color: Color(0x06000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF64748B))),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(8), border: Border.all(color: borderColor)),
                    child: Icon(icon, size: 16, color: accentColor),
                  ),
                ],
              ),
              Text(
                value,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: accentColor, letterSpacing: -0.3),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(subtitle, style: const TextStyle(fontSize: 10, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }

  // ==========================================
  // 3. ACTIONABLE ALERTS CENTER
  // ==========================================
  Widget _buildActionableAlertsBanner() {
    return Obx(() {
      final pendingLeaves = dashboardController.pendingLeavesCount.value;
      final pendingTasks = dashboardController.pendingTasksCount.value;
      final pendingSales = dashboardController.pendingSalesLogsCount.value;
      final total = pendingLeaves + pendingTasks + pendingSales;

      if (total == 0) return const SizedBox.shrink();

      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFDE68A)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Iconsax.danger, color: Color(0xFFB45309), size: 18),
                const SizedBox(width: 8),
                Text(
                  "ACTION REQUIRED ($total PENDING)",
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF92400E), letterSpacing: 0.5),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (pendingLeaves > 0)
              _buildAlertItem(
                "$pendingLeaves Leave Request(s) awaiting approval",
                Iconsax.verify,
                const Color(0xFF7C3AED),
                () => setState(() => _currentNavIndex = 3),
              ),

            if (pendingTasks > 0)
              _buildAlertItem(
                "$pendingTasks Branch Task Submission(s) to verify",
                Iconsax.task_square,
                const Color(0xFFD97706),
                () => setState(() => _currentNavIndex = 6),
              ),

            if (pendingSales > 0)
              _buildAlertItem(
                "$pendingSales Sales Log Entry(ies) for review",
                Iconsax.receipt_edit,
                const Color(0xFF059669),
                () => setState(() => _currentNavIndex = 4),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildAlertItem(String title, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFFDE68A))),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 8),
                Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
              ],
            ),
            const Row(
              children: [
                Text("Review", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary)),
                Icon(Icons.arrow_forward_ios, size: 10, color: AppColors.primary),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 4. 5 CORE SECTIONS OPERATIONS HUB (5 TILES)
  // ==========================================
  Widget _buildOperationsHubGrid() {
    return Obx(() {
      final pendingLeaves = dashboardController.pendingLeavesCount.value;
      final pendingTasks = dashboardController.pendingTasksCount.value;
      final pendingSales = dashboardController.pendingSalesLogsCount.value;

      return GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.05,
        children: [
          _buildHubTile("1. Staff Directory", Iconsax.people, AppColors.primary, AppColors.primaryLight, () => setState(() => _currentNavIndex = 1)),
          _buildHubTile("2. Attendance", Iconsax.calendar_tick, const Color(0xFF059669), const Color(0xFFECFDF5), () => setState(() => _currentNavIndex = 2)),
          _buildHubTile("3. Leave Approvals", Iconsax.verify, const Color(0xFF7C3AED), const Color(0xFFFAF5FF), () => setState(() => _currentNavIndex = 3), badgeCount: pendingLeaves),
          _buildHubTile("4. Daily Tasks", Iconsax.task_square, const Color(0xFF0284C7), const Color(0xFFF0F9FF), () => setState(() => _currentNavIndex = 6), badgeCount: pendingTasks),
          _buildHubTile("5. Sales Targets", Iconsax.radar_2, const Color(0xFFDC2626), const Color(0xFFFEF2F2), () => setState(() => _currentNavIndex = 4), badgeCount: pendingSales),
          _buildHubTile("Payroll", Iconsax.wallet_money, const Color(0xFFD97706), const Color(0xFFFFFBEB), () => setState(() => _currentNavIndex = 7)),
        ],
      );
    });
  }

  Widget _buildHubTile(String label, IconData icon, Color accent, Color bg, VoidCallback onTap, {int badgeCount = 0}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [BoxShadow(color: Color(0x06000000), blurRadius: 4, offset: Offset(0, 2))],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
                    child: Icon(icon, size: 22, color: accent),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (badgeCount > 0)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFFEF4444), borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    badgeCount.toString(),
                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // 5. SALES TARGET PERFORMANCE CARD
  // ==========================================
  Widget _buildTeamSalesTargetCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("SALES PERFORMANCE", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF94A3B8), letterSpacing: 0.5)),
                  SizedBox(height: 2),
                  Text("Team Sales Overview", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
              InkWell(
                onTap: () => setState(() => _currentNavIndex = 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(6)),
                  child: const Text("Manage Targets →", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            "Track individual sales logs and verify invoice claims in real-time.",
            style: TextStyle(fontSize: 11, color: Color(0xFFCBD5E1)),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // 6. TEAM MEMBER TILE
  // ==========================================
  Widget _buildTeamMemberCard(String name, String role, String status, String salary, Color color) {
    return InkWell(
      onTap: () => setState(() => _currentNavIndex = 1),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFFDBEAFE),
                  child: Text(name[0], style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary)),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFF0F172A))),
                    Text("$role • $status", style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                  ],
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(salary, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)),
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // BOTTOM NAVIGATION BAR WITH REAL LIVE BADGES & PROFILE/LOGOUT
  // ==========================================
  Widget _buildManagerBottomNav() {
    return Obx(() {
      final pendingLeaves = dashboardController.pendingLeavesCount.value;
      final pendingTasks = dashboardController.pendingTasksCount.value;
      final pendingSales = dashboardController.pendingSalesLogsCount.value;
      final totalApprovals = pendingLeaves + pendingTasks + pendingSales;

      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildManagerNavItem(0, Icons.grid_view_rounded, Icons.grid_view_outlined, "Overview"),
                _buildManagerNavItem(1, Icons.people_alt_rounded, Icons.people_outline_rounded, "Team"),
                _buildManagerNavItem(2, Icons.event_available_rounded, Icons.event_available_outlined, "Attendance"),
                _buildManagerNavItem(3, Icons.fact_check_rounded, Icons.fact_check_outlined, "Approvals", badgeCount: totalApprovals),
                _buildManagerNavItem(4, Icons.track_changes_rounded, Icons.track_changes_outlined, "Targets"),
                _buildManagerNavItem(5, Icons.person_rounded, Icons.person_outline_rounded, "Profile"),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildManagerNavItem(int index, IconData activeIcon, IconData inactiveIcon, String label, {int badgeCount = 0}) {
    final isSelected = _currentNavIndex == index;

    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _currentNavIndex = index);
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryLight : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Badge(
              isLabelVisible: badgeCount > 0,
              label: Text(badgeCount.toString()),
              backgroundColor: const Color(0xFFEF4444),
              child: Icon(
                isSelected ? activeIcon : inactiveIcon,
                color: isSelected ? AppColors.primary : const Color(0xFF94A3B8),
                size: 22,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 180),
              style: TextStyle(
                fontSize: 10,
                color: isSelected ? AppColors.primary : const Color(0xFF94A3B8),
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}
