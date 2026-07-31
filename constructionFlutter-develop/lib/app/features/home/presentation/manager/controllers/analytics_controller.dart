import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../core/core.dart';
import '../../../../events/presentation/manager/controllers/event_controller.dart';
import '../../../data/models/project.dart';
import 'home_controller.dart';

class AnalyticsController extends GetxController {
  // Loading state
  final RxBool isLoading = true.obs;

  // Projects stats
  final RxInt totalProjects = 0.obs;
  final RxInt activeProjects = 0.obs;
  final RxInt archivedProjects = 0.obs;
  final RxDouble totalBudget = 0.0.obs;
  final RxInt totalUsers = 0.obs;
  final RxInt totalReserves = 0.obs;

  // Events stats
  final RxInt totalEvents = 0.obs;

  // Completion rate (placeholder for future backend)
  final RxDouble completionRate = 0.0.obs;

  // Chart data
  final RxList<double> budgetDistribution = <double>[].obs;
  final RxList<String> projectNames = <String>[].obs;
  final RxMap<String, double> statusDistribution = <String, double>{}.obs;

  // Recent activity
  final RxList<ProjectModel> recentProjects = <ProjectModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadAnalytics();
  }

  Future<void> loadAnalytics() async {
    isLoading.value = true;

    try {
      // Simulate network delay for skeleton effect
      await Future.delayed(const Duration(milliseconds: 800));

      // Load from existing controllers (local computation)
      // TODO: Replace with actual API call when backend endpoint is ready
      // Example: final result = await injector<AnalyticsRepoImpl>().getAnalytics();

      _computeProjectStats();
      _computeEventStats();
      _computeChartsData();

      // Placeholder completion rate (can be replaced with real data)
      completionRate.value = activeProjects.value > 0
          ? (activeProjects.value / totalProjects.value * 100)
          : 0.0;
    } catch (e) {
      debugPrint('Analytics load error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void _computeProjectStats() {
    final homeController = Get.find<HomeController>();
    final projects = homeController.projectList;

    totalProjects.value = projects.length;
    activeProjects.value = projects.where((p) => p.isActive == true).length;
    archivedProjects.value = projects.where((p) => p.isActive != true).length;
    totalBudget.value = projects.fold<double>(
      0.0,
      (sum, p) => sum + (p.budget ?? 0),
    );
    totalReserves.value = projects.fold<int>(
      0,
      (sum, p) => sum + (p.countofReserve ?? 0),
    );

    // Count unique users across all projects
    final Set<int?> userIds = {};
    for (final project in projects) {
      final users = project.userProjects;
      if (users != null) {
        for (final u in users) {
          if (u.user?.id != null) {
            userIds.add(u.user!.id);
          }
        }
      }
    }
    totalUsers.value = userIds.length;

    // Recent projects (last 5)
    recentProjects.assignAll(
      projects.take(5).toList(),
    );
  }

  void _computeEventStats() {
    if (Get.isRegistered<EventController>()) {
      final eventController = Get.find<EventController>();
      totalEvents.value = eventController.eventList.length;
    }
  }

  void _computeChartsData() {
    final homeController = Get.find<HomeController>();
    final projects = homeController.projectList;

    // Budget distribution for bar chart (top 5 projects by budget)
    final sorted = List<ProjectModel>.from(projects)
      ..sort((a, b) => (b.budget ?? 0).compareTo(a.budget ?? 0));

    budgetDistribution.assignAll(
      sorted.take(5).map((p) => p.budget ?? 0.0).toList(),
    );
    projectNames.assignAll(
      sorted.take(5).map((p) => p.name ?? 'Projet').toList(),
    );

    // Status distribution for pie chart
    final active = projects.where((p) => p.isActive == true).length.toDouble();
    final archived =
        projects.where((p) => p.isActive != true).length.toDouble();

    statusDistribution.assignAll({
      'Actifs': active,
      'Archivés': archived,
    });
  }

  void refresh() => loadAnalytics();
}
