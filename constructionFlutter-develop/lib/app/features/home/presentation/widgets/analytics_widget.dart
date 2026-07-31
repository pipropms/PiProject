import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../config/app_colors.dart';
import '../../../../config/app_text_styles.dart';
import '../../../../core/helpers/helpers.dart';
import '../manager/controllers/analytics_controller.dart';
import '../manager/controllers/home_controller.dart';

class AnalyticsWidget extends StatelessWidget {
  const AnalyticsWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(AnalyticsController());

    return Scaffold(
      backgroundColor: AppColors.constructionGrey,
      body: Obx(() {
        if (controller.isLoading.value) {
          return _buildSkeletonLoader();
        }
        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader()),
            SliverToBoxAdapter(child: _buildKpiCards(controller)),
            SliverToBoxAdapter(child: _buildChartsSection(controller)),
            SliverToBoxAdapter(child: _buildProgressSection(controller)),
            SliverToBoxAdapter(child: _buildRecentProjects(controller)),
            const SliverPadding(padding: EdgeInsets.only(bottom: 96)),
          ],
        );
      }),
    );
  }

  // ───────────────────────────────────────────────────────────
  // HEADER
  // ───────────────────────────────────────────────────────────
  Widget _buildHeader() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Analytics',
                    style: AppTextStyles.cardStyle.copyWith(
                      color: AppColors.ink,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Vue d’ensemble de vos chantiers',
                    style: AppTextStyles.cardStyle.copyWith(
                      color: AppColors.grey700,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primaryColor, AppColors.primaryLight],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryColor.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(
                Icons.analytics_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ],
        ),
      ],
    ),
  );

  // ───────────────────────────────────────────────────────────
  // KPI CARDS (2×2 grid)
  // ───────────────────────────────────────────────────────────
  Widget _buildKpiCards(AnalyticsController controller) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _AnimatedKpiCard(
                icon: Icons.folder_copy_rounded,
                value: controller.totalProjects.value.toString(),
                label: 'Projets',
                gradient: const [Color(0xFFFF8C00), Color(0xFFFFB347)],
                delay: 0,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _AnimatedKpiCard(
                icon: Icons.check_circle_rounded,
                value: controller.activeProjects.value.toString(),
                label: 'Actifs',
                gradient: const [Color(0xFF16A34A), Color(0xFF4ADE80)],
                delay: 100,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _AnimatedKpiCard(
                icon: Icons.payments_rounded,
                value:
                    '${Helper.formatWithPeriods(controller.totalBudget.value.toString())} TND',
                label: 'Budget total',
                gradient: const [Color(0xFF1B6FD0), Color(0xFF5D9EEA)],
                delay: 200,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _AnimatedKpiCard(
                icon: Icons.event_rounded,
                value: controller.totalEvents.value.toString(),
                label: 'Événements',
                gradient: const [Color(0xFF7C3AED), Color(0xFFA78BFA)],
                delay: 300,
              ),
            ),
          ],
        ),
    
      ],
    ),
  );

  // ───────────────────────────────────────────────────────────
  // CHARTS SECTION (Pie + Bar)
  // ───────────────────────────────────────────────────────────
  Widget _buildChartsSection(AnalyticsController controller) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
    child: Column(
      children: [
        _buildSectionTitle('Répartition des projets'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: _cardDecoration(),
          child: Column(
            children: [
              SizedBox(height: 184, child: _buildPieChart(controller)),
              const SizedBox(height: 22),
              Wrap(
                alignment: WrapAlignment.center,
                runAlignment: WrapAlignment.center,
                spacing: 18,
                runSpacing: 10,
                children: [
                  _buildLegend('Actifs', AppColors.success),
                  _buildLegend('Archivés', AppColors.lightRed),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildSectionTitle('Top 5 budgets'),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: _cardDecoration(),
          child: SizedBox(height: 220, child: _buildBarChart(controller)),
        ),
      ],
    ),
  );

  // ───────────────────────────────────────────────────────────
  // PROGRESS SECTION
  // ───────────────────────────────────────────────────────────
  Widget _buildProgressSection(AnalyticsController controller) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
    child: Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          CircularPercentIndicator(
            radius: 52,
            lineWidth: 10,
            percent: controller.completionRate.value.clamp(0, 100) / 100,
            center: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${controller.completionRate.value.toStringAsFixed(0)}%',
                  style: AppTextStyles.cardStyle.copyWith(
                    color: AppColors.ink,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'Taux',
                  style: AppTextStyles.cardStyle.copyWith(
                    color: AppColors.grey700,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            progressColor: AppColors.primaryColor,
            backgroundColor: AppColors.primarySoft,
            circularStrokeCap: CircularStrokeCap.round,
            animation: true,
            animationDuration: 1200,
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Avancement global',
                  style: AppTextStyles.cardStyle.copyWith(
                    color: AppColors.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                _buildMiniStat(
                  'Utilisateurs',
                  controller.totalUsers.value.toString(),
                  Icons.people_alt_rounded,
                ),
                const SizedBox(height: 8),
                _buildMiniStat(
                  'Réserves',
                  controller.totalReserves.value.toString(),
                  Icons.warning_amber_rounded,
                ),
                const SizedBox(height: 8),
                _buildMiniStat(
                  'Archivés',
                  controller.archivedProjects.value.toString(),
                  Icons.archive_rounded,
                  onTap: () {
                    final homeController = Get.find<HomeController>();
                    homeController.showArchivedList();
                    homeController.selectedItemHome.value = 0;
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  // ───────────────────────────────────────────────────────────
  // RECENT PROJECTS
  // ───────────────────────────────────────────────────────────
  Widget _buildRecentProjects(AnalyticsController controller) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Projets récents'),
        const SizedBox(height: 12),
        if (controller.recentProjects.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: _cardDecoration(),
            child: Center(
              child: Text(
                'Aucun projet récent',
                style: AppTextStyles.cardStyle.copyWith(
                  color: AppColors.grey700,
                  fontSize: 13,
                ),
              ),
            ),
          )
        else
          ...controller.recentProjects.map(
            (p) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildProjectTile(p),
            ),
          ),
      ],
    ),
  );

  // ───────────────────────────────────────────────────────────
  // PIE CHART (fl_chart)
  // ───────────────────────────────────────────────────────────
  Widget _buildPieChart(AnalyticsController controller) {
    final data = controller.statusDistribution;
    if (data.isEmpty || controller.totalProjects.value == 0) {
      return const Center(child: Text('Aucune donnée'));
    }

    final sections = <PieChartSectionData>[];
    final colors = [AppColors.success, AppColors.lightRed];
    int i = 0;

    data.forEach((label, value) {
      if (value > 0) {
        sections.add(
          PieChartSectionData(
            color: colors[i % colors.length],
            value: value,
            title: '${value.toStringAsFixed(0)}',
            radius: 60,
            titleStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
            badgeWidget: i == 0
                ? _buildPieBadge(Icons.trending_up_rounded, AppColors.success)
                : _buildPieBadge(
                    Icons.trending_down_rounded,
                    AppColors.lightRed,
                  ),
            badgePositionPercentageOffset: 1.15,
          ),
        );
      }
      i++;
    });

    return PieChart(
      PieChartData(
        sectionsSpace: 4,
        centerSpaceRadius: 38,
        sections: sections,
        pieTouchData: PieTouchData(enabled: false),
      ),
      swapAnimationDuration: const Duration(milliseconds: 800),
    );
  }

  Widget _buildPieBadge(IconData icon, Color color) => Container(
    height: 32,
    width: 32,
    decoration: BoxDecoration(
      color: color,
      shape: BoxShape.circle,
      boxShadow: [
        BoxShadow(
          color: color.withOpacity(0.3),
          blurRadius: 8,
          offset: const Offset(0, 3),
        ),
      ],
    ),
    child: Icon(icon, color: Colors.white, size: 16),
  );

  // ───────────────────────────────────────────────────────────
  // BAR CHART (fl_chart)
  // ───────────────────────────────────────────────────────────
  Widget _buildBarChart(AnalyticsController controller) {
    final values = controller.budgetDistribution;
    final names = controller.projectNames;

    if (values.isEmpty) {
      return const Center(child: Text('Aucune donnée'));
    }

    final maxY = values.reduce((a, b) => a > b ? a : b) * 1.2;

    return BarChart(
      BarChartData(
        maxY: maxY > 0 ? maxY : 100,
        barTouchData: BarTouchData(enabled: false),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= names.length)
                  return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    names[idx].length > 8
                        ? '${names[idx].substring(0, 6)}..'
                        : names[idx],
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.grey700,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              },
              reservedSize: 32,
            ),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: List.generate(values.length, (i) {
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: values[i],
                color: AppColors.primaryColor,
                width: 22,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(8),
                ),
                backDrawRodData: BackgroundBarChartRodData(
                  show: true,
                  toY: maxY > 0 ? maxY : 100,
                  color: AppColors.primarySoft,
                ),
              ),
            ],
          );
        }),
      ),
      swapAnimationDuration: const Duration(milliseconds: 800),
    );
  }

  // ───────────────────────────────────────────────────────────
  // PROJECT TILE
  // ───────────────────────────────────────────────────────────
  Widget _buildProjectTile(dynamic p) => Container(
    padding: const EdgeInsets.all(14),
    decoration: _cardDecoration(),
    child: Row(
      children: [
        Container(
          height: 44,
          width: 44,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryColor, AppColors.primaryLight],
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.apartment_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p.name ?? 'Projet',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardStyle.copyWith(
                  color: AppColors.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${Helper.formatWithPeriods((p.budget ?? 0).toString())} TND • ${p.localisation ?? ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardStyle.copyWith(
                  color: AppColors.grey700,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: p.isActive == true
                ? const Color(0xFFDCFCE7)
                : const Color(0xFFFEE2E2),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(
            p.isActive == true ? 'Actif' : 'Archivé',
            style: AppTextStyles.cardStyle.copyWith(
              color: p.isActive == true ? AppColors.success : AppColors.danger,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );

  // ───────────────────────────────────────────────────────────
  // MINI STAT
  // ───────────────────────────────────────────────────────────
  Widget _buildMiniStat(
    String label,
    String value,
    IconData icon, {
    VoidCallback? onTap,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(10),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primaryColor, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.cardStyle.copyWith(
                color: AppColors.grey700,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: AppTextStyles.cardStyle.copyWith(
              color: AppColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );

  // ───────────────────────────────────────────────────────────
  // LEGEND
  // ───────────────────────────────────────────────────────────
  Widget _buildLegend(String label, Color color) => Container(
    constraints: const BoxConstraints(minHeight: 24),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 7),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.cardStyle.copyWith(
            color: AppColors.grey700,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
      ],
    ),
  );

  // ───────────────────────────────────────────────────────────
  // SECTION TITLE
  // ───────────────────────────────────────────────────────────
  Widget _buildSectionTitle(String title) => Text(
    title,
    style: AppTextStyles.cardStyle.copyWith(
      color: AppColors.ink,
      fontSize: 16,
      fontWeight: FontWeight.w800,
    ),
  );

  // ───────────────────────────────────────────────────────────
  // CARD DECORATION
  // ───────────────────────────────────────────────────────────
  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(22),
    border: Border.all(color: AppColors.borderGrey),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withOpacity(0.04),
        blurRadius: 24,
        offset: const Offset(0, 12),
      ),
    ],
  );

  // ───────────────────────────────────────────────────────────
  // SKELETON LOADER
  // ───────────────────────────────────────────────────────────
  Widget _buildSkeletonLoader() => Shimmer.fromColors(
    baseColor: Colors.grey.shade300,
    highlightColor: Colors.grey.shade100,
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
      children: [
        _buildSkeletonBox(height: 60, radius: 16),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(child: _buildSkeletonBox(height: 110, radius: 22)),
            const SizedBox(width: 12),
            Expanded(child: _buildSkeletonBox(height: 110, radius: 22)),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildSkeletonBox(height: 110, radius: 22)),
            const SizedBox(width: 12),
            Expanded(child: _buildSkeletonBox(height: 110, radius: 22)),
          ],
        ),
        const SizedBox(height: 20),
        _buildSkeletonBox(height: 280, radius: 22),
        const SizedBox(height: 20),
        _buildSkeletonBox(height: 280, radius: 22),
        const SizedBox(height: 20),
        _buildSkeletonBox(height: 160, radius: 22),
      ],
    ),
  );

  Widget _buildSkeletonBox({required double height, required double radius}) =>
      Container(
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
        ),
      );
}

// ═════════════════════════════════════════════════════════════
// ANIMATED KPI CARD
// ═════════════════════════════════════════════════════════════
class _AnimatedKpiCard extends StatefulWidget {
  final IconData icon;
  final String value;
  final String label;
  final List<Color> gradient;
  final int delay;

  const _AnimatedKpiCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.gradient,
    required this.delay,
  });

  @override
  State<_AnimatedKpiCard> createState() => _AnimatedKpiCardState();
}

class _AnimatedKpiCardState extends State<_AnimatedKpiCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);

    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _anim,
    builder: (context, child) =>
        Transform.scale(scale: _anim.value, child: child),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: widget.gradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: widget.gradient[0].withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(widget.icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 14),
          Text(
            widget.value,
            style: AppTextStyles.cardStyle.copyWith(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.label,
            style: AppTextStyles.cardStyle.copyWith(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}
