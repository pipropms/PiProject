import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../core/enums/enums.dart';
import '../../../../../core/helpers/helpers.dart';
import '../../../../../core/helpers/hive_helper.dart';
import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/services/injector.dart';
import '../../../../home/data/models/project.dart';
import '../../../../home/data/repositories/home_repo.dart';
import '../../../../home/presentation/manager/controllers/home_controller.dart';
import '../../../../login/data/models/user.dart';
import '../../../data/models/notification.dart';
import '../../../data/repositories/notification_repo.dart';

class NotificationController extends GetxController
    with StateMixin<List<NotificationModel>> {
  /// Index of the selected screen
  final RxInt selectedItem = 0.obs;

  /// Number of notifications (observed)
  final RxString nbNotifications = '0'.obs;

  /// List of notifications
  final RxList<NotificationModel> notifications = <NotificationModel>[].obs;

  /// Current logged-in user
  User? currentUser;

  /// Initializes the controller
  @override
  void onInit() {
    super.onInit();
    currentUser = injector<HiveHelper>()
        .getUser(); // Fetch the current user from Hive
    _initializeNotifications();
  }

  /// Fetch and initialize notification data
  Future<void> _initializeNotifications() async {
    await getCountNotificationByUserId();
    // await getAllNotificationByUserId();
  }

  /// Fetch the count of notifications for the current user
  Future<void> getCountNotificationByUserId() async {
    final userId =
        currentUser?.id ?? -1; // Use -1 as a fallback for invalid user IDs
    final result = await injector<NotificationRepoImpl>()
        .getCountNotificationByUserId(userId);

    result.fold(
      (failure) {
        // Log the error or display a toast/snackbar if needed
        debugPrint('Error fetching notification count: ${failure.message}');
      },
      (count) {
        nbNotifications.value = count; // Ensure count is non-null
      },
    );
  }

  /// Fetch all notifications for the current user
  Future<void> getAllNotificationByUserId() async {
    final userId =
        currentUser?.id ?? -1; // Use -1 as a fallback for invalid user IDs
    final result = await injector<NotificationRepoImpl>()
        .getAllNotificationByUserId(userId);

    result.fold(
      (failure) {
        // Log the error or display a toast/snackbar if needed
        change([], status: RxStatus.error(failure.message));
      },
      (notificationsData) {
        if (notificationsData != null && notificationsData.isNotEmpty) {
          change(notificationsData, status: RxStatus.success());

          notifications.assignAll(notificationsData);
        } else {
          change([], status: RxStatus.empty());

          notifications.clear(); // Clear the list if no data is returned
        }
      },
    );
  }

  void filterNotificationsByType(int type) {
    if (type == 0) {
      change(notifications, status: RxStatus.success());
    } else {
      final filteredNotifications = notifications
          .where(
            (notification) =>
                notification.entity == 'project' ||
                notification.entity == 'event',
          )
          .toList();
      change(filteredNotifications, status: RxStatus.success());
    }
  }

  /// Accept a project invitation and refresh notification list
  Future<void> acceptProjectInvite(int projectId, BuildContext context) async {
    final userId =
        currentUser?.id ?? -1; // Use -1 as a fallback for invalid user IDs
    final result = await injector<NotificationRepoImpl>().acceptProjectInvite(
      userId,
      projectId,
    );

    await result.fold(
      (failure) {
        // Show error message if needed
        if (Get.context != null) {
          Helper.showSnackBar(
            'Failed to accept invitation: ${failure.message}',
            context,
            SnackBarType.error,
          );
        }
        return Future.value();
      },
      (success) async {
        // Show success message
        if (Get.context != null) {
          Helper.showSnackBar(
            'Invitation acceptée avec succès',
            context,
            SnackBarType.success,
          );
        }
        // Refresh notification list
        await getAllNotificationByUserId();
        // Refresh notification count
        await getCountNotificationByUserId();
        await _openAcceptedProject(projectId);
      },
    );
  }

  Future<void> _openAcceptedProject(int projectId) async {
    final result = await injector<HomeRepoImpl>().getProjectById(projectId);

    await result.fold(
      (failure) async {
        Helper.showNotification(failure.message);
      },
      (response) async {
        final projectData = response['data'];
        if (projectData == null) {
          Helper.showNotification('Projet introuvable');
          return;
        }

        final project = ProjectModel.fromJson(
          Map<String, dynamic>.from(projectData),
        );

        if (!Get.isRegistered<HomeController>()) {
          Get.put(HomeController());
        }

        final homeController = Get.find<HomeController>();
        homeController.selectedItem.value = 0;
        homeController.selectedIdProject = project.id ?? projectId;
        homeController.projectModel.value = project;
        await homeController.getProjectNameAndPermissions();
        await homeController.getAllProjects();

        await Get.toNamed(
          AppRoutes.PROJECT,
          arguments: {'projectModel': project},
        );
      },
    );
  }

  /// Reject a project invitation and refresh notification list
  Future<void> rejectProjectInvite(int projectId, BuildContext context) async {
    final userId =
        currentUser?.id ?? -1; // Use -1 as a fallback for invalid user IDs
    final result = await injector<NotificationRepoImpl>().rejectProjectInvite(
      userId,
      projectId,
    );

    result.fold(
      (failure) {
        // Show error message if needed
        if (Get.context != null) {
          Helper.showSnackBar(
            'Failed to reject invitation: ${failure.message}',
            context,
            SnackBarType.error,
          );
        }
        return false;
      },
      (success) {
        // Show success message
        if (Get.context != null) {
          Helper.showSnackBar(
            'Invitation rejected successfully',
            context,
            SnackBarType.success,
          );
        }
        // Refresh notification list
        getAllNotificationByUserId();
        // Refresh notification count
        getCountNotificationByUserId();
        return true;
      },
    );
  }

  /// Mark all notifications as read for the current user
  Future<void> markNotificationsAsRead(BuildContext context) async {
    final userId =
        currentUser?.id ?? -1; // Use -1 as a fallback for invalid user IDs
    final result = await injector<NotificationRepoImpl>()
        .markNotificationsAsRead(userId);

    result.fold(
      (failure) {
        // Show error message if needed
        if (Get.context != null) {
          Helper.showSnackBar(
            'Failed to mark notifications as read: ${failure.message}',
            context,
            SnackBarType.error,
          );
        }
        return false;
      },
      (success) {
        // Show success message
        if (Get.context != null) {
          Helper.showSnackBar(
            'Notifications marked as read successfully',
            context,
            SnackBarType.success,
          );
        }
        // Refresh notification list
        getAllNotificationByUserId();
        // Refresh notification count
        getCountNotificationByUserId();
        return true;
      },
    );
  }
}
