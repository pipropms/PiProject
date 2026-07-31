import 'package:constructionflutter/app/features/home/presentation/pages/add-project/select_map_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../../config/config.dart';
import '../../../../../core/core.dart';
import '../../../../../core/helpers/helpers.dart';
import '../../../../../core/widgets/access_denied_widget.dart';
import '../../../domain/services/permission_service.dart';
import '../../../home.dart';

class AddProjectScreen extends StatelessWidget {
  AddProjectScreen({super.key});

  final controller = Get.find<HomeController>();

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> args = Get.arguments ?? {};
    final bool isUpdate = args['isUpdate'] ?? false;
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
    controller.isLoading.value = false;

    return Scaffold(
      key: scaffoldKey,
      appBar: CustomAppBar(
        backButtonCallback: () => controller.clearData(),
        scaffoldKey: scaffoldKey,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final double screenWidth = constraints.maxWidth;
          final bool isCompact = screenWidth < 380;
          final double fieldSpacing = isCompact ? 14 : 18;
          final double cardPadding = isCompact ? 12 : 16;

          return CustomStepper(
            isLoading: controller.isLoading,
            steps: [_step1(isUpdate, fieldSpacing, cardPadding, isCompact, context)],
            onFinish: () => !isUpdate
                ? controller.addProject(context: context)
                : controller.updateProject(context),
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 8.0, top: 16.0),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: AppColors.primaryColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.grey800,
            ),
          ),
        ],
      ),
    );
  }

  CustomStepWidget _step1(
    bool isUpdate,
    double fieldSpacing,
    double cardPadding,
    bool isCompact,
    BuildContext context,
  ) =>
      CustomStepWidget(
        key: UniqueKey(),
        formKey: controller.step1FormKey,
        title: !isUpdate
            ? LanguageGlobalVar.NEW_PROJECT.tr
            : LanguageGlobalVar.UPDATE_PROJECT.tr,
        subTitle: 'Détails du projet.',
        contentWidgets: [
          _buildSectionHeader(context, 'Informations de base'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppBorderRadius.small),
              side: const BorderSide(color: AppColors.grey200, width: 1),
            ),
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: EdgeInsets.all(cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomInputField(
                    hintText: LanguageGlobalVar.INPUT_PROJECT_NAME.tr,
                    label: LanguageGlobalVar.INPUT_PROJECT_NAME.tr,
                    controller: controller.projectNameController,
                    validator: (text) => Validators.validateNullOrEmpty(text!),
                  ),
                  SizedBox(height: fieldSpacing),
                  CustomInputField(
                    isParagraph: true,
                    hintText: LanguageGlobalVar.INPUT_PROJECT_DESCRIPTION.tr,
                    label: LanguageGlobalVar.INPUT_PROJECT_DESCRIPTION.tr,
                    controller: controller.projectDescriptionController,
                    validator: (text) => Validators.validateNullOrEmpty(text!),
                  ),
                  SizedBox(height: fieldSpacing),
                  CustomInputField(
                    hintText: LanguageGlobalVar.INPUT_PROJECT_COST.tr,
                    label: LanguageGlobalVar.INPUT_PROJECT_COST.tr,
                    controller: controller.budgetController,
                    textInputFormatter: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly
                    ],
                    isNumber: true,
                    suffixText: 'TND',
                    onChanged: (val) =>
                        controller.budgetController.text = Helper.formatWithPeriods(val),
                    validator: (text) => Validators.validateNullOrEmpty(text!),
                  ),
                ],
              ),
            ),
          ),

          _buildSectionHeader(context, 'Localisation'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppBorderRadius.small),
              side: const BorderSide(color: AppColors.grey200, width: 1),
            ),
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: EdgeInsets.all(cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    onTap: () async {
                      final selectedLocation =
                          await Get.to(const SelectMapScreen());
                      if (selectedLocation != null) {
                        controller.projectLocationController.text =
                            selectedLocation['name'];
                        controller.latitude =
                            selectedLocation['latitude'].toString();
                        controller.longitude =
                            selectedLocation['longitude'].toString();
                      }
                    },
                    child: CustomInputField(
                      hintText: LanguageGlobalVar.INPUT_PROJECT_LOCATION.tr,
                      label: LanguageGlobalVar.INPUT_PROJECT_LOCATION.tr,
                      suffixIcon: Icons.location_on,
                      controller: controller.projectLocationController,
                      validator: (text) =>
                          Validators.validateNullOrEmpty(text!),
                      enabled: false,
                    ),
                  ),
                ],
              ),
            ),
          ),

          _buildSectionHeader(context, 'Calendrier'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppBorderRadius.small),
              side: const BorderSide(color: AppColors.grey200, width: 1),
            ),
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: EdgeInsets.all(cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomDatePickerField(
                    label: LanguageGlobalVar.INPUT_PROJECT_STARTDATE.tr,
                    hintText: LanguageGlobalVar.HINT_PROJECT_STARTDATE.tr,
                    context: context,
                    controller: controller.projectStartDateController,
                    validator: (e) => Validators.validateNullOrEmpty(e),
                    onChanged: (date) {
                      controller.projectStartDateController.text =
                          DateFormat('yyyy-MM-dd').format(date);
                      controller.calculateEndDateProject();
                    },
                  ),
                  SizedBox(height: fieldSpacing),
                  _buildDurationFields(isCompact),
                  SizedBox(height: fieldSpacing),
                  CustomInputField(
                    hintText: 'YYYY-MM-DD',
                    label: 'Date de fin',
                    controller: controller.projectEndDateController,
                    enabled: false,
                    validator: (text) => Validators.validateNullOrEmpty(text!),
                  ),
                ],
              ),
            ),
          ),
        ],
      );

  Widget _buildDurationFields(bool isCompact) {
    final durationField = CustomInputField(
      hintText: LanguageGlobalVar.INPUT_PROJECT_DEADLINE.tr,
      label: LanguageGlobalVar.INPUT_PROJECT_DEADLINE.tr,
      controller: controller.projectDurationController,
      textInputFormatter: <TextInputFormatter>[
        FilteringTextInputFormatter.digitsOnly,
      ],
      isNumber: true,
      validator: (text) => Validators.validateNullOrEmpty(text!),
      onChanged: (_) => controller.calculateEndDateProject(),
    );

    final unitField = CustomDropdown(
      hint: LanguageGlobalVar.DAY.tr.obs,
      label: isCompact ? 'Unité' : '',
      options: [
        LanguageGlobalVar.DAY.tr,
        LanguageGlobalVar.MONTH.tr,
        LanguageGlobalVar.YEAR.tr,
      ],
      onChanged: (val) {
        controller.selectedDurationUnit = val;
        controller.calculateEndDateProject();
      },
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          durationField,
          const SizedBox(height: 14),
          unitField,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          flex: 2,
          child: durationField,
        ),
        const SizedBox(width: 12),
        Flexible(child: unitField),
      ],
    );
  }
}
