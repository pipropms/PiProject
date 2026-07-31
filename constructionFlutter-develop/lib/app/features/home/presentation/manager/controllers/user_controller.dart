import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../../config/app_colors.dart';
import '../../../../../config/app_text_styles.dart';
import '../../../../../core/core.dart';
import '../../../../../core/enums/payment_method_enum.dart';
import '../../../../../core/helpers/helpers.dart';
import '../../../../login/data/models/user.dart';
import '../../../../register/data/repositories/register_repo.dart';
import '../../../../subscription/data/models/subscription_model.dart';
import '../../../../subscription/presentation/manager/controllers/subscription_controller.dart';
import '../../../data/models/config_model.dart';
import '../../../data/models/organization.dart';
import '../../../data/models/role.dart';
import '../../../home.dart';

class UserController extends GetxController {
  final RxList<User> allUserList = <User>[].obs;
  final RxList<User> userList = <User>[].obs;
  final RxString hint = 'Sélectionner un organisme'.obs;
  final RxList<User?> selectedUsers = <User?>[].obs;
  final RxList<RoleModel> roleList = <RoleModel>[].obs;
  final RxList<OrganizationModel> organizationList = <OrganizationModel>[].obs;
  Map<String, Map<String, bool>> optionsMap = {};
  String? slugRole;

  /// Configuration model
  Rx<ConfigModel?> configModel = Rx<ConfigModel?>(null);

  /// Text editing controllers for project details
  TextEditingController functionController = TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController memberStartDateController = TextEditingController();
  TextEditingController memberEndDateController = TextEditingController();

  /// Form keys for each step in the project creation process
  final GlobalKey<FormState> step1FormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> step2FormKey = GlobalKey<FormState>();

  /// Loading
  RxBool isLoading = false.obs;

  /// Array List
  List<String> listOfSlugs = [];

  ProjectModel? project;
  User? user;
  DateTime? startDate;
  DateTime? endDate;
  UserSubscriptionModel? paymentData;

  /// Flag to prevent multiple payment processing
  bool _isProcessingPayment = false;

  @override
  Future<void> onInit() async {
    super.onInit();
    try {
      await getAllUsers();
      await getAllOrganization();
      await getDefaultConfig();
    } catch (e) {
      debugPrint('Initial user/project data load failed: $e');
    }
  }

  /// Get All User
  Future<void> getAllUsers() async {
    final currentUser = injector<HiveHelper>().getUser();
    final projectId = project?.id;
    final companyId = _companyIdForUser(currentUser);
    final organizationId =
        project?.organizationId ?? currentUser?.organizationId;
    final assignedProjectUserIds = _assignedProjectUserIds();

    debugPrint(
      '[AddUser][Controller] load users params '
      'projectId=$projectId companyId=$companyId '
      'organizationId=$organizationId '
      'assignedProjectUserIds=${assignedProjectUserIds.toList()}',
    );

    final result = await injector<HomeRepoImpl>().getAllUsers(
      projectId: projectId,
      companyId: companyId,
      organizationId: organizationId,
    );
    result.fold(
      (failure) {
        debugPrint(
          '[AddUser][Controller] failed to load company users: '
          '${failure.message}',
        );
        update();
      },
      (users) {
        final receivedUsers = users ?? <User>[];
        debugPrint(
          '[AddUser][Controller] users received=${receivedUsers.length}',
        );

        final filteredUsers = receivedUsers.where((candidate) {
          final candidateId = candidate.id;
          return candidateId == null ||
              !assignedProjectUserIds.contains(candidateId);
        }).toList();

        debugPrint(
          '[AddUser][Controller] users after filtering='
          '${filteredUsers.length} '
          'excludedAssigned=${receivedUsers.length - filteredUsers.length}',
        );

        allUserList.assignAll(filteredUsers);
        userList.assignAll(filteredUsers);
        update();
      },
    );
  }

  Set<int> _assignedProjectUserIds() {
    final projectUserIds = <int>{};
    for (final userProject in project?.userProjects ?? <UserProjects>[]) {
      final userId = userProject.userId ?? userProject.user?.id;
      if (userId != null) {
        projectUserIds.add(userId);
      }
    }

    if (projectUserIds.isNotEmpty) {
      return projectUserIds;
    }

    return selectedUsers
        .map((selectedUser) => selectedUser?.id)
        .whereType<int>()
        .toSet();
  }

  int? _companyIdForUser(User? currentUser) {
    for (final userCompany in currentUser?.userCompanies ?? <UserCompany>[]) {
      final companyId = userCompany.company?.id;
      if (companyId != null) {
        return companyId;
      }
    }
    return null;
  }

  /// Get All Organization
  Future<void> getAllOrganization() async {
    final result = await injector<HomeRepoImpl>().getAllOrganizations();
    result.fold((failure) {}, (organizations) {
      if (organizations?.isEmpty ?? true) {
      } else {
        organizationList.assignAll(organizations ?? []);
      }
    });
  }

  /// Get Default Configuration
  Future<void> getDefaultConfig() async {
    final result = await injector<HomeRepoImpl>().getDefaultConfig();
    result.fold(
      (failure) {
        // Handle failure - you might want to set a default config or show error
        print('Failed to load config: ${failure.message}');
      },
      (config) {
        configModel.value = config;
        print('object ${configModel.value?.priceSubscription}');
      },
    );
  }

  /// Create or update payment data
  void setPaymentData({
    required int userCount,
    String paymentMethod = 'Konnect',
    bool isPaidComplete = true,
    String paymentRef = '',
    String notes = '',
  }) {
    if (user?.id == null || project?.id == null) {
      print('User or project data is missing ${user?.id}, ${project?.id}');
      return;
    }

    paymentData = UserSubscriptionModel(
      userId: user?.id,
      projectId: project?.id,
      nbStakeholderPaid: userCount,
      month: DateTime.now().month,
      year: DateTime.now().year,
      paymentMethod: paymentMethod,
      isPaidComplete: isPaidComplete,
      paymentRef: paymentRef,
      notes: notes,
    );
  }

  /// Update Payment
  Future<void> updatePayment(String konnectId, [BuildContext? context]) async {
    if (paymentData == null) {
      if (context != null) {
        Helper.showSnackBar(
          'Aucune donnée de paiement disponible',
          context,
          SnackBarType.error,
        );
      }
      return;
    }

    try {
      final result = await injector<HomeRepoImpl>().updatePayment(
        paymentData!.copyWith(paymentRef: konnectId),
      );

      await result.fold(
        (failure) async {
          print('Failed to update payment: ${failure.message}');
          if (context != null) {
            Helper.showSnackBar(
              'Erreur lors de la mise à jour du paiement: ${failure.message}',
              context,
              SnackBarType.error,
            );
          }
        },
        (response) async {
          if (context != null) {
            Helper.showSnackBar(
              'Paiement enregistré, ajout de l\'utilisateur en cours...',
              context,
              SnackBarType.info,
            );
          }

          await _retryUpdateProjectAfterPayment(context);

          // Clear payment data after successful processing
          paymentData = null;
        },
      );
    } catch (e) {
      print('Unexpected error during payment update: $e');
      if (context != null) {
        Helper.showSnackBar(
          'Erreur inattendue lors du paiement: $e',
          context,
          SnackBarType.error,
        );
      }
    }
  }

  /// Add user to project after successful payment.
  Future<void> _retryUpdateProjectAfterPayment(BuildContext? context) async {
    if (_isProcessingPayment) {
      return;
    }

    try {
      _isProcessingPayment = true;
      if (context != null) {
        isLoading.value = true;
      }

      final success = await _createProjectMember(context);
      if (!success) {
        return;
      }

      if (context != null) {
        int popCount = 0;
        while (Navigator.canPop(context) && popCount < 3) {
          if (popCount == 0) {
            Navigator.of(context).pop(true);
          } else {
            Navigator.of(context).pop();
          }
          popCount++;
        }
      }

      _showMemberFlowMessage(
        Get.context ?? context,
        'Paiement effectué avec succès! ${user?.firstname ?? ''} ${user?.lastname ?? ''} a été ajouté au projet.',
        SnackBarType.success,
      );
      clearData();
    } catch (e) {
      _showMemberFlowMessage(
        context,
        'Erreur inattendue lors de l\'ajout de l\'utilisateur: $e',
        SnackBarType.error,
      );
    } finally {
      if (context != null) {
        isLoading.value = false;
      }
      _isProcessingPayment = false;
    }
  }

  Future<void> addUser(BuildContext context, String mail) async {
    if (!GetUtils.isEmail(mail)) {
      Helper.showSnackBar(
        'Veuillez saisir une adresse email valide',
        context,
        SnackBarType.error,
      );
      return;
    }

    // Check if user already exists
    if (allUserList.any(
      (user) => user.email?.toLowerCase() == mail.toLowerCase(),
    )) {
      Helper.showSnackBar(
        'Cet utilisateur existe déjà',
        context,
        SnackBarType.error,
      );
      return;
    }

    isLoading.value = true;
    try {
      final result = await injector<RegisterRepoImpl>().inviteUser(email: mail);
      await result.fold(
        (failure) {
          Helper.showSnackBar(failure.message, context, SnackBarType.error);
        },
        (r) async {
          user = r;

          Helper.showSnackBar(
            'Utilisateur ajouté avec succès.',
            context,
            SnackBarType.success,
          );
        },
      );
    } catch (e) {
      Helper.showSnackBar(
        'Une erreur est survenue: $e',
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Show payment popup when stakeholder limit is exceeded
  Future<void> _showPaymentPopup(BuildContext context) async {
    final TextEditingController userCountController = TextEditingController();
    final currentUserCount = project?.userProjects?.length ?? 0;
    // Capture current user/project to ensure they persist while dialogs are open
    final capturedUser = user;
    final capturedProject = project;

    await showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (BuildContext context) => Dialog(
        elevation: 0,
        backgroundColor: Colors.white,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.white,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with icon
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryColor.withOpacity(0.1),
                    ),
                    child: const Icon(
                      Icons.people_alt_outlined,
                      color: AppColors.primaryColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      'Limite de parties prenantes atteinte',
                      style: AppTextStyles.cardStyle.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Vous avez ajouté ${user?.firstname ?? ''} ${user?.lastname ?? ''} au projet.',
                    style: AppTextStyles.cardStyle.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.group,
                          size: 15,
                          color: AppColors.primaryColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Parties prenantes actuelles: $currentUserCount',
                          style: AppTextStyles.cardStyle.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),
              Text(
                'Choisissez une option de paiement:',
                style: AppTextStyles.cardStyle.copyWith(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 16),

              // Action buttons
              Column(
                children: [
                  // Pay for just the added user
                  CustomButton(
                    icon: Icons.payment_outlined,
                    onPressed: () {
                      final parentContext = Get.context ?? context;
                      Navigator.pop(context);
                      // Restore captured state in case it was cleared elsewhere
                      if (user == null && capturedUser != null)
                        user = capturedUser;
                      if (project == null && capturedProject != null)
                        project = capturedProject;
                      _proceedToPayment(parentContext, 1);
                    },
                    title: 'Payer pour cette personne',
                  ),
                  const SizedBox(height: 12),

                  // Choose custom number of users
                  CustomButton(
                    color: Colors.white,
                    hasBorder: true,
                    icon: Icons.group_add_outlined,
                    onPressed: () {
                      final parentContext = Get.context ?? context;
                      Navigator.pop(context);
                      // Restore captured state in case it was cleared elsewhere
                      if (user == null && capturedUser != null)
                        user = capturedUser;
                      if (project == null && capturedProject != null)
                        project = capturedProject;
                      _showCustomUserCountDialog(parentContext);
                    },
                    title: "Choisir le nombre d'utilisateurs",
                  ),
                  const SizedBox(height: 12),

                  // Cancel
                  CustomButton(
                    color: Colors.white,
                    hasBorder: true,
                    icon: Icons.cancel_outlined,
                    onPressed: () => Navigator.pop(context),
                    title: 'Annuler',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Show dialog to choose custom number of users to pay for
  Future<void> _showCustomUserCountDialog(BuildContext context) async {
    final TextEditingController userCountController = TextEditingController();

    await showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.7),
      builder: (BuildContext context) => Dialog(
        elevation: 0,
        backgroundColor: Colors.white,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with icon
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.calculate_outlined,
                      color: AppColors.primaryColor,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'Nombre d\'utilisateurs à payer',
                      style: AppTextStyles.cardStyle.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Description
              Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.primaryColor,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Combien d\'utilisateurs voulez-vous payer?',
                      style: AppTextStyles.cardStyle.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Input field
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.primaryColor.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: TextField(
                  controller: userCountController,
                  keyboardType: TextInputType.number,
                  style: AppTextStyles.cardStyle.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Nombre d\'utilisateurs',
                    labelStyle: AppTextStyles.cardStyle.copyWith(
                      color: AppColors.primaryColor,
                      fontWeight: FontWeight.w500,
                    ),
                    hintText: 'Ex: 5',
                    hintStyle: AppTextStyles.cardStyle.copyWith(
                      color: Colors.grey.shade500,
                    ),
                    prefixIcon: const Icon(
                      Icons.people,
                      color: AppColors.primaryColor,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.transparent,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: CustomButton(
                      onPressed: () {
                        final userCount =
                            int.tryParse(userCountController.text) ?? 0;
                        if (userCount > 0) {
                          final parentContext = Get.context ?? context;
                          Navigator.pop(context);
                          _proceedToPayment(parentContext, userCount);
                        } else {
                          // Show error for invalid number
                          Get.snackbar(
                            'Erreur',
                            'Veuillez entrer un nombre valide d\'utilisateurs',
                            snackPosition: SnackPosition.BOTTOM,
                            backgroundColor: Colors.red.shade100,
                            colorText: Colors.red.shade800,
                            icon: Icon(
                              Icons.error_outline,
                              color: Colors.red.shade800,
                            ),
                          );
                        }
                      },
                      title: 'Confirmer',
                      icon: Icons.check_circle_outline,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomButton(
                      hasBorder: true,
                      color: Colors.white,
                      onPressed: () => Navigator.pop(context),
                      title: 'Annuler',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Proceed to payment with specified number of users
  Future<void> _proceedToPayment(BuildContext context, int userCount) async {
    try {
      // Ensure configuration is loaded and has a valid subscription price
      if (configModel.value?.priceSubscription == null ||
          (configModel.value!.priceSubscription!) <= 0.0) {
        await getDefaultConfig();
      }

      final double price = configModel.value?.priceSubscription ?? 0.0;
      if (price <= 0) {
        Helper.showSnackBar(
          "Le prix de l'abonnement est indisponible. Veuillez réessayer.",
          context,
          SnackBarType.error,
        );
        return;
      }

      // Store payment data for later use in updatePayment
      setPaymentData(userCount: userCount);

      await Get.find<SubscriptionController>().paidUsersInvoice(
        price,
        context,
        paymentData!,
      );

      // Show confirmation message
      Helper.showSnackBar(
        'Redirection vers le paiement pour $userCount utilisateur${userCount > 1 ? 's' : ''}',
        context,
        SnackBarType.info,
      );
    } catch (e) {
      Helper.showSnackBar(
        'Erreur lors de la redirection vers le paiement: $e',
        context,
        SnackBarType.error,
      );
    }
  }

  Future<void> updateUser(BuildContext context) async {}

  Future<void> updateProject(BuildContext context) async {
    final currentUser = injector<HiveHelper>().getUser();
    isLoading.toggle();
    project?.userProjectPermissions = [
      ...project?.userProjectPermissions?.map(
            (e) => UserProjectPermissions(
              projectId: e!.projectId,
              userId: e.userId,
              permissionSlugs: e.permissionSlugs ?? [],
            ),
          ) ??
          [],
      UserProjectPermissions(
        projectId: project?.id,
        userId: user?.id,
        permissionSlugs: listOfSlugs,
      ),
    ];
    project?.organizationId = currentUser?.organizationId;

    project?.userProjects = [
      UserProjects(
        userId: user?.id,
        role: '',
        projectId: project?.id,
        status: 'pending', // Set default status for new user
      ),
    ];
    if (!_prepareProjectDatesForSubmit(context)) {
      isLoading.value = false;
      return;
    }

    bool shouldClearData = true; // Avoid clearing when showing payment popup
    try {
      final currentProject = project;
      if (currentProject == null) {
        return;
      }

      _debugLogAddMemberRequest(currentProject);
      final result = await injector<HomeRepoImpl>().updateProject(
        currentProject,
      );
      await result.fold(
        (l) async {
          if (l is UnVerifiedFailure) {
            Helper.showSnackBar(
              "Vous n'avez pas le droit d'effectuer cette action.",
              context,
              SnackBarType.error,
            );
          } else {
            FailureHelper.instance.handleFailures(l, context);
          }
        },
        (r) async {
          if (r != null) {
            selectedUsers.add(user);
            await Get.find<HomeController>().getAllProjects();
            isLoading.toggle();
            Navigator.of(context).pop(true);
            Helper.showSnackBar(
              'Votre projet a été mis à jour avec succès',
              context,
              SnackBarType.success,
            );
          }
        },
      );
    } catch (e) {
      Get.snackbar('Error', 'Error during logging in: $e');
    } finally {
      if (shouldClearData) {
        clearData();
      }
      isLoading.value = false;
    }
  }

  Future<void> addUserProjectRole(BuildContext context) async {
    isLoading.value = true;
    var shouldClearData = false;
    try {
      final success = await _createProjectMember(context);
      if (success) {
        shouldClearData = true;
        _showMemberFlowMessage(
          context,
          'Utilisateur ajouté avec succès.',
          SnackBarType.success,
        );
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(true);
        } else {
          Get.back(result: true);
        }
      }
    } catch (e) {
      _showMemberFlowMessage(
        context,
        'Erreur inattendue lors de l\'ajout de l\'utilisateur: $e',
        SnackBarType.error,
      );
    } finally {
      if (shouldClearData) {
        clearData();
      }
      isLoading.value = false;
    }
  }

  Future<bool> _createProjectMember(BuildContext? context) async {
    final currentProjectId = project?.id;
    final selectedUser = user;
    final selectedUserId = selectedUser?.id;

    if (currentProjectId == null || selectedUserId == null) {
      _showMemberFlowMessage(
        context,
        'Données utilisateur ou projet manquantes',
        SnackBarType.error,
      );
      return false;
    }

    final result = await injector<HomeRepoImpl>().addUserProjectRole(
      projectId: currentProjectId,
      userId: selectedUserId,
      listSlugs: List<String>.from(listOfSlugs),
      role: 'Membre',
      status: 'pending',
    );

    return result.fold<Future<bool>>(
      (failure) async {
        final message = failure is UnVerifiedFailure
            ? "Vous n'avez pas le droit d'effectuer cette action."
            : failure.message;
        _showMemberFlowMessage(context, message, SnackBarType.error);
        return false;
      },
      (response) async {
        if (!selectedUsers.any(
          (selectedUser) => selectedUser?.id == selectedUserId,
        )) {
          selectedUsers.add(selectedUser);
        }
        selectedUsers.refresh();
        await _refreshCurrentProject(currentProjectId);
        update();
        return true;
      },
    );
  }

  Future<void> _refreshCurrentProject(int projectId) async {
    final homeController = Get.find<HomeController>();
    await homeController.getAllProjects();
    for (final refreshedProject in homeController.projectList) {
      if (refreshedProject.id == projectId) {
        homeController.projectModel.value = refreshedProject;
        homeController.selectedIdProject = projectId;
        project = refreshedProject;
        break;
      }
    }
  }

  void _showMemberFlowMessage(
    BuildContext? context,
    String message,
    SnackBarType type,
  ) {
    final snackContext = context ?? Get.context;
    if (snackContext != null) {
      Helper.showSnackBar(message, snackContext, type);
    } else {
      Get.snackbar(type == SnackBarType.error ? 'Erreur' : 'Info', message);
    }
  }

  bool canManageProjectMembers() {
    final currentUser = injector<HiveHelper>().getUser();
    if (currentUser?.isAdmin == true) {
      return true;
    }

    final currentUserProject = project?.userProjects?.firstWhereOrNull(
      (userProject) => userProject.userId == currentUser?.id,
    );
    return _isProjectManagerRole(currentUserProject?.role);
  }

  bool canManageProjectMember(UserProjects userProject) {
    final currentUser = injector<HiveHelper>().getUser();
    if (currentUser?.isAdmin == true) {
      return true;
    }

    if (!canManageProjectMembers()) {
      return false;
    }

    if (userProject.userId == currentUser?.id) {
      return false;
    }

    if (userProject.user?.isAdmin == true) {
      return false;
    }

    return userProject.projectId == project?.id;
  }

  Future<void> deleteProjectMember(
    BuildContext context,
    UserProjects userProject,
  ) async {
    if (!canManageProjectMember(userProject)) {
      Helper.showSnackBar(
        "Vous n'avez pas le droit d'effectuer cette action.",
        context,
        SnackBarType.error,
      );
      return;
    }

    final userProjectId = userProject.id;
    if (userProjectId == null) {
      Helper.showSnackBar(
        "Impossible de supprimer ce membre.",
        context,
        SnackBarType.error,
      );
      return;
    }

    isLoading.value = true;
    try {
      final result = await injector<HomeRepoImpl>().deleteUserProject(
        userProjectId,
      );
      await result.fold(
        (failure) async {
          final message = failure is UnVerifiedFailure
              ? "Vous n'avez pas le droit d'effectuer cette action."
              : failure.message;
          Helper.showSnackBar(message, context, SnackBarType.error);
        },
        (response) async {
          selectedUsers.removeWhere((user) => user?.id == userProject.userId);
          project?.userProjects?.removeWhere(
            (item) => item.id == userProject.id,
          );
          await Get.find<HomeController>().getAllProjects();
          update();
          Helper.showSnackBar(
            'Membre supprimé avec succès.',
            context,
            SnackBarType.success,
          );
        },
      );
    } catch (_) {
      Helper.showSnackBar(
        "Vous n'avez pas le droit d'effectuer cette action.",
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  bool _isProjectManagerRole(String? role) {
    final normalizedRole = role?.trim().toLowerCase();
    return normalizedRole == 'owner' ||
        normalizedRole == 'chef_de_projet' ||
        normalizedRole == 'chef de projet';
  }

  void clearData() {
    hint.value = 'Sélectionner un organisme';
    optionsMap.clear();
    functionController.clear();
    emailController.clear();
    memberStartDateController.clear();
    memberEndDateController.clear();
    listOfSlugs.clear();
    startDate = null;
    endDate = null;
    user = null; // Reset user selection
    update(); // Update UI
  }

  void setMemberStartDate(DateTime date) {
    startDate = DateTime(date.year, date.month, date.day);
    memberStartDateController.text = DateFormat(
      'yyyy-MM-dd',
    ).format(startDate!);
    update();
  }

  void setMemberEndDate(DateTime date) {
    endDate = DateTime(date.year, date.month, date.day);
    memberEndDateController.text = DateFormat('yyyy-MM-dd').format(endDate!);
    update();
  }

  void preparePermissionsForMember(
    ProjectModel projectModel,
    UserProjects userProject,
  ) {
    project = projectModel;
    user = userProject.user;
    listOfSlugs = _permissionSlugsForUser(projectModel, userProject.userId);
    optionsMap = _optionsMapFromSlugs(listOfSlugs);
    update();
  }

  List<String> permissionSlugsForMember(
    ProjectModel projectModel,
    UserProjects userProject,
  ) =>
      _permissionSlugsForUser(projectModel, userProject.userId);

  Future<void> updateProjectMemberPermissions(
    BuildContext context,
    ProjectModel projectModel,
    UserProjects userProject,
  ) async {
    if (!canManageProjectMember(userProject)) {
      Helper.showSnackBar(
        "Vous n'avez pas le droit d'effectuer cette action.",
        context,
        SnackBarType.error,
      );
      return;
    }

    final targetUserId = userProject.userId;
    final projectId = projectModel.id;
    if (targetUserId == null || projectId == null) {
      Helper.showSnackBar(
        'Impossible de modifier les droits de ce membre.',
        context,
        SnackBarType.error,
      );
      return;
    }

    final permissions = <UserProjectPermissions>[
      UserProjectPermissions(
        projectId: projectId,
        userId: targetUserId,
        permissionSlugs: List<String>.from(listOfSlugs),
      ),
    ];

    final payload = ProjectModel(
      id: projectModel.id,
      name: projectModel.name,
      description: projectModel.description,
      startDate: projectModel.startDate,
      endDate: projectModel.endDate,
      budget: projectModel.budget,
      localisation: projectModel.localisation,
      latitude: projectModel.latitude,
      longitude: projectModel.longitude,
      isActive: projectModel.isActive,
      color: projectModel.color,
      delaiUnity: projectModel.delaiUnity,
      delai: projectModel.delai,
      parentId: projectModel.parentId,
      activityProjects: projectModel.activityProjects,
      userProjectPermissions: permissions,
      userProjects: <UserProjects>[],
      listIdPlannings: projectModel.listIdPlannings,
      plannings: projectModel.plannings,
      countofReserve: projectModel.countofReserve,
      organizationId: projectModel.organizationId,
    );

    isLoading.value = true;
    try {
      final result = await injector<HomeRepoImpl>().updateProject(payload);
      await result.fold(
        (failure) async {
          final message = failure is UnVerifiedFailure
              ? "Vous n'avez pas le droit d'effectuer cette action."
              : failure.message;
          Helper.showSnackBar(message, context, SnackBarType.error);
        },
        (response) async {
          await Get.find<HomeController>().getAllProjects();
          Helper.showSnackBar(
            'Droits du membre mis à jour avec succès.',
            context,
            SnackBarType.success,
          );
        },
      );
    } catch (_) {
      Helper.showSnackBar(
        "Vous n'avez pas le droit d'effectuer cette action.",
        context,
        SnackBarType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  List<String> _permissionSlugsForUser(ProjectModel projectModel, int? userId) {
    if (userId == null) {
      return <String>[];
    }

    return projectModel.userProjectPermissions
            ?.where((permission) => permission.userId == userId)
            .expand((permission) => permission.permissionSlugs ?? <String>[])
            .where((slug) => slug.isNotEmpty)
            .toSet()
            .toList() ??
        <String>[];
  }

  Map<String, Map<String, bool>> _optionsMapFromSlugs(List<String> slugs) {
    const sections = <String, String>{
      'Lot': 'lot',
      'Plans': 'zone',
      'Activité': 'activity',
      'Gestion des utilisateurs': 'user_management',
      'Rapport de contrôle': 'cr',
      'Procés Verbal': 'pv',
      'Procès Verbal': 'pv',
      'Réserves': 'reserve',
      'Evénements': 'event',
      'Documents': 'document',
    };

    final slugSet = slugs.toSet();
    return {
      for (final entry in sections.entries)
        entry.key: {
          'read': slugSet.contains('${entry.value}_read'),
          'create': slugSet.contains('${entry.value}_create') ||
              slugSet.contains('create_${entry.value}'),
          'update': slugSet.contains('${entry.value}_update'),
          'delete': slugSet.contains('${entry.value}_delete'),
          if (entry.value == 'document') 'download': false,
        },
    };
  }

  void addSlug(String slug) {
    if (!listOfSlugs.contains(slug)) {
      listOfSlugs.add(slug);
    }
  }

  // Method to remove a slug from the list
  void removeSlug(String slug) {
    if (listOfSlugs.contains(slug)) {
      listOfSlugs.remove(slug);
    }
  }

  bool _prepareProjectDatesForSubmit(BuildContext? context) {
    final preparedStartDate =
        startDate ?? _parseProjectDate(project?.startDate);
    final preparedEndDate = endDate ?? _parseProjectDate(project?.endDate);

    if (preparedStartDate == null) {
      _showDateValidationError(
        context,
        'Veuillez renseigner une date de début valide.',
      );
      return false;
    }

    if (preparedEndDate == null) {
      _showDateValidationError(
        context,
        'Veuillez renseigner une date de fin valide.',
      );
      return false;
    }

    if (preparedEndDate.isBefore(preparedStartDate)) {
      _showDateValidationError(
        context,
        'La date de fin doit être postérieure à la date de début.',
      );
      return false;
    }

    project?.startDate = DateFormat('yyyy-MM-dd').format(preparedStartDate);
    project?.endDate = DateFormat('yyyy-MM-dd').format(preparedEndDate);
    return true;
  }

  DateTime? _parseProjectDate(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    final trimmed = value.trim();
    try {
      return DateFormat('yyyy-MM-dd').parseStrict(trimmed);
    } catch (_) {
      return DateTime.tryParse(trimmed);
    }
  }

  void _showDateValidationError(BuildContext? context, String message) {
    final snackContext = context ?? Get.context;
    if (snackContext != null) {
      Helper.showSnackBar(message, snackContext, SnackBarType.error);
    } else {
      Get.snackbar('Erreur', message);
    }
  }

  void _debugLogAddMemberRequest(ProjectModel currentProject) {
    final body = currentProject.toJson();
    final startDate = currentProject.startDate;
    final endDate = currentProject.endDate;

    print('startDate=$startDate');
    print('endDate=$endDate');
    print('ADD MEMBER startDate=$startDate');
    print('ADD MEMBER endDate=$endDate');
    print('ADD MEMBER body=$body');
  }
}
