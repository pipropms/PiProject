import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:collection/collection.dart';

import '../../../../config/app_text_styles.dart';
import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../../../../core/helpers/helpers.dart';
import '../../data/models/journal_model.dart';
import '../manager/controllers/journal_controller.dart';

class JournalFormScreen extends StatefulWidget {
  const JournalFormScreen({super.key});

  @override
  State<JournalFormScreen> createState() => _JournalFormScreenState();
}

class _JournalFormScreenState extends State<JournalFormScreen>
    with SingleTickerProviderStateMixin {
  final JournalController controller = Get.find<JournalController>();
  final _formKey = GlobalKey<FormState>();

  late bool isEditing;
  late String journalId;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  final FocusNode _meteoFocus = FocusNode();
  final FocusNode _accidentsFocus = FocusNode();
  final FocusNode _materiauxFocus = FocusNode();
  final FocusNode _ressourcesFocus = FocusNode();
  final FocusNode _approvisionnementFocus = FocusNode();
  final FocusNode _travauxFocus = FocusNode();
  final FocusNode _essaisFocus = FocusNode();
  final FocusNode _experienceFocus = FocusNode();
  final FocusNode _observationsFocus = FocusNode();

  static const String _kAccidents = 'accidents';
  static const String _kRessources = 'ressources';
  static const String _kAssistants = 'assistants';
  static const String _kEquipements = 'equipements';
  static const String _kApprovisionnement = 'approvisionnement';
  static const String _kTravaux = 'travauxTermines';
  static const String _kNotes = 'notesFlux';

  final Map<String, List<TextEditingController>> _multiControllers = {};

  @override
  void initState() {
    super.initState();

    final args = Get.arguments ?? {};
    isEditing = (args['isEditing'] ?? false) as bool;
    journalId = (args['journalId'] ?? '').toString();

    _syncMultiControllersFromText();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final hiveUser = injector<HiveHelper>().getUser();
      final hiveOrgType = hiveUser?.organization?.organismeType;

      if (isEditing) {
        final found = controller.journalList.firstWhereOrNull(
          (j) => j.id?.toString() == journalId,
        );

        if (found != null) {
          controller.selectedJournal.value = found;
          controller.loadJournalToForm(found);
          _syncMultiControllersFromText();

          await controller.fetchAllowedFieldsLocal(
            fallbackOrganismeType: found.organismeType ?? hiveOrgType,
          );
          return;
        }

        isEditing = false;
        journalId = '';
        controller.selectedJournal.value = null;
        controller.clearForm();
        controller.dateController.text =
            DateFormat('dd/MM/yyyy').format(DateTime.now());
        _syncMultiControllersFromText();

        await controller.fetchAllowedFieldsLocal(
          fallbackOrganismeType: hiveOrgType,
        );

        if (!mounted) return;
        setState(() {});
        return;
      }

      controller.selectedJournal.value = null;
      controller.clearForm();
      controller.dateController.text =
          DateFormat('dd/MM/yyyy').format(DateTime.now());
      _syncMultiControllersFromText();

      await controller.fetchAllowedFieldsLocal(
        fallbackOrganismeType: hiveOrgType,
      );
    });

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _meteoFocus.dispose();
    _accidentsFocus.dispose();
    _materiauxFocus.dispose();
    _ressourcesFocus.dispose();
    _approvisionnementFocus.dispose();
    _travauxFocus.dispose();
    _essaisFocus.dispose();
    _experienceFocus.dispose();
    _observationsFocus.dispose();
    _disposeMultiControllers();
    super.dispose();
  }

  void _disposeMultiControllers() {
    for (final entry in _multiControllers.values) {
      for (final controller in entry) {
        controller.dispose();
      }
    }
    _multiControllers.clear();
  }

  void _syncMultiControllersFromText() {
    _disposeMultiControllers();

    _multiControllers[_kAccidents] = _controllersFromText(
      controller.accidentsController.text,
    );
    _multiControllers[_kRessources] = _controllersFromText(
      controller.ressourcesController.text,
    );
    _multiControllers[_kAssistants] = _controllersFromText(
      controller.listeAssistantsController.text,
    );
    _multiControllers[_kEquipements] = _controllersFromText(
      controller.listeEquipementsController.text,
    );
    _multiControllers[_kApprovisionnement] = _controllersFromText(
      controller.approvisionnementController.text,
    );
    _multiControllers[_kTravaux] = _controllersFromText(
      controller.travauxTerminesController.text,
    );
    _multiControllers[_kNotes] = _controllersFromText(
      controller.notesFluxTravailController.text,
    );

    if (mounted) {
      setState(() {});
    }
  }

  List<TextEditingController> _controllersFromText(String text) {
    final values = text
        .split('\n')
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();

    if (values.isEmpty) {
      return [TextEditingController()];
    }

    return values.map((value) => TextEditingController(text: value)).toList();
  }

  void _updateTargetController(String key) {
    final list = _multiControllers[key];
    if (list == null) return;

    final joined = list
        .map((controller) => controller.text.trim())
        .where((value) => value.isNotEmpty)
        .join('\n');

    if (key == _kAccidents) controller.accidentsController.text = joined;
    if (key == _kRessources) controller.ressourcesController.text = joined;
    if (key == _kAssistants) {
      controller.listeAssistantsController.text = joined;
    }
    if (key == _kEquipements) {
      controller.listeEquipementsController.text = joined;
    }
    if (key == _kApprovisionnement) {
      controller.approvisionnementController.text = joined;
    }
    if (key == _kTravaux) controller.travauxTerminesController.text = joined;
    if (key == _kNotes) controller.notesFluxTravailController.text = joined;
  }

  Widget _buildMultiEntryField({
    required String key,
    required String label,
    required String hint,
    required IconData icon,
    required bool readOnly,
  }) {
    final list = _multiControllers[key] ?? [TextEditingController()];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.inputTextStyle.copyWith(
                  color: Colors.black,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              onPressed: readOnly
                  ? null
                  : () {
                      setState(() {
                        list.add(TextEditingController());
                      });
                    },
              icon: const Icon(Icons.add_circle, color: AppColors.primaryColor),
              tooltip: 'Ajouter',
            ),
          ],
        ),
        const SizedBox(height: 6),
        Column(
          children: List.generate(list.length, (index) {
            final itemController = list[index];

            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: CustomInputField(
                      hintText: hint,
                      label: index == 0 ? null : null,
                      controller: itemController,
                      enabled: !readOnly,
                      icon: icon,
                      onChanged: (_) => _updateTargetController(key),
                    ),
                  ),
                  if (!readOnly && list.length > 1)
                    IconButton(
                      onPressed: () {
                        setState(() {
                          final removed = list.removeAt(index);
                          removed.dispose();
                          _updateTargetController(key);
                        });
                      },
                      icon: const Icon(
                        Icons.remove_circle,
                        color: AppColors.danger,
                      ),
                      tooltip: 'Supprimer',
                    ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }

  JournalModel? get journal => controller.selectedJournal.value;

  bool get isReadOnly {
    if (!isEditing) return false;
    final j = controller.selectedJournal.value;
    return !(j?.canEditMobile ?? true);
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 8.0, top: 8.0),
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
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _card({required Widget child}) => Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppColors.borderGrey, width: 1),
        ),
        margin: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.all(18.0),
          child: child,
        ),
      );

  Widget _buildOrganismeTabs() {
    return Obx(() {
      final selected = controller.selectedOrganismeTab.value;

      Widget tab(String key, String label, IconData icon) {
        final isSelected = selected == key;

        return Expanded(
          child: GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              controller.changeOrganismeTab(key);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primaryColor : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primaryColor
                      : AppColors.borderGrey,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.primaryColor.withOpacity(0.2),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : [],
              ),
              child: Column(
                children: [
                  Icon(
                    icon,
                    size: 22,
                    color: isSelected ? Colors.white : AppColors.primaryColor,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? Colors.white : AppColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }

      return Row(
        children: [
          tab('entreprise', 'Entreprise', Icons.business),
          tab('bureau_etude', 'Bureau\nétude', Icons.architecture),
          tab('bureau_controle', 'Bureau\ncontrôle', Icons.verified_user),
        ],
      );
    });
  }

  Widget _buildFieldsByOrganisme({required double padding}) {
    return Obx(() {
      final type = controller.selectedOrganismeTab.value;

      if (type == 'entreprise') {
        return Column(
          children: [
            _buildSectionHeader(context, 'Entreprise'),
            _card(
              child: Column(
                children: [
                  _buildDateField(context),
                  SizedBox(height: padding * 0.5),
                  _buildTextField(
                    controller: controller.meteoController,
                    readOnly: true,
                    label: 'Météo',
                    hint: 'Météo automatique',
                    icon: Icons.wb_sunny,
                  ),
                  SizedBox(height: padding * 0.5),
                  _buildMultiEntryField(
                    key: _kAccidents,
                    label: 'Accident enregistré',
                    hint: 'Décrire accident',
                    icon: Icons.warning_amber_rounded,
                    readOnly: isReadOnly,
                  ),
                  SizedBox(height: padding * 0.5),
                  _buildMultiEntryField(
                    key: _kRessources,
                    label: 'Ressources',
                    hint: 'Ex: 12 ouvriers',
                    icon: Icons.groups_2,
                    readOnly: isReadOnly,
                  ),
                  SizedBox(height: padding * 0.5),
                  _buildMultiEntryField(
                    key: _kAssistants,
                    label: 'Liste des assistants',
                    hint: 'Ahmed, Sami...',
                    icon: Icons.people,
                    readOnly: isReadOnly,
                  ),
                  SizedBox(height: padding * 0.5),
                  _buildMultiEntryField(
                    key: _kEquipements,
                    label: 'Liste d’équipements',
                    hint: 'Grue, camion...',
                    icon: Icons.construction,
                    readOnly: isReadOnly,
                  ),
                  SizedBox(height: padding * 0.5),
                  _buildMultiEntryField(
                    key: _kApprovisionnement,
                    label: 'Approvisionnement journalier',
                    hint: 'Ciment, fer...',
                    icon: Icons.local_shipping_outlined,
                    readOnly: isReadOnly,
                  ),
                ],
              ),
            ),
          ],
        );
      }

      if (type == 'bureau_etude') {
        return Column(
          children: [
            _buildSectionHeader(context, 'Bureau d’étude'),
            _card(
              child: Column(
                children: [
                  _buildMultiEntryField(
                    key: _kTravaux,
                    label: 'Travaux terminés ou en cours',
                    hint: 'Décrire les travaux',
                    icon: Icons.task_alt,
                    readOnly: isReadOnly,
                  ),
                  SizedBox(height: padding * 0.5),
                  _buildTextField(
                    controller: controller.materiauxController,
                    readOnly: isReadOnly,
                    label: 'Matériaux / équipements',
                    hint: 'Décrire les matériaux',
                    icon: Icons.category,
                    maxLines: 3,
                  ),
                ],
              ),
            ),
          ],
        );
      }

      return Column(
        children: [
          _buildSectionHeader(context, 'Bureau de contrôle'),
          _card(
            child: _buildMultiEntryField(
              key: _kNotes,
              label: 'Notes sur le flux de travail',
              hint: 'Décrire les remarques',
              icon: Icons.notes,
              readOnly: isReadOnly,
            ),
          ),
        ],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool requiresJournalButMissing = isEditing && journal == null;
    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: AppColors.constructionGrey,
      appBar: CustomAppBar(
        isMainMenu: false,
        backButtonCallback: () {},
        scaffoldKey: scaffoldKey,
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double screenWidth = constraints.maxWidth;
              final double padding = screenWidth * 0.01;

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (requiresJournalButMissing)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24.0),
                            child: Text(
                              'Impossible de modifier: journal introuvable.',
                              style:
                                  TextStyle(fontSize: 18, color: Colors.grey),
                            ),
                          ),
                        )
                      else ...[
                        if (isReadOnly)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppColors.mediumYellow.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: AppColors.mediumYellow.withOpacity(0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.lock,
                                  color: AppColors.mediumYellow,
                                  size: 26,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    controller.selectedJournal.value
                                            ?.mobileLockedReason ??
                                        'Lecture seule',
                                    style: AppTextStyles.settingsStyle.copyWith(
                                      fontSize: 13,
                                      color: AppColors.ink,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        _buildFormHeader(),
                        SizedBox(height: padding * 0.8),
                        _buildOrganismeTabs(),
                        SizedBox(height: padding * 1.5),
                        _buildFieldsByOrganisme(padding: padding),
                        SizedBox(height: padding * 2),
                        _buildSubmitButton(),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildFormHeader() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isEditing ? 'Modifier le journal' : 'Créer un nouveau journal',
            style: AppTextStyles.stepWidgetStyle.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 4),
          Text(
            'Détail du journal.',
            style: AppTextStyles.stepWidgetStyle.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );

  Widget _buildSubmitButton() => SizedBox(
        height: 48,
        child: ElevatedButton(
          onPressed: isReadOnly
              ? null
              : () {
                  HapticFeedback.mediumImpact();
                  _submitForm(context);
                },
          style: ElevatedButton.styleFrom(
            backgroundColor:
                isReadOnly ? AppColors.grey500 : AppColors.primaryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(
                Radius.circular(AppBorderRadius.large),
              ),
            ),
          ),
          child: Obx(() {
            if (controller.isSubmitting.value) {
              return const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              );
            }

            return Text(
              isReadOnly
                  ? 'Lecture seule'
                  : isEditing
                      ? 'Enregistrer'
                      : 'Créer',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.textStyleButton,
            );
          }),
        ),
      );
  Widget _buildDateField(BuildContext context) => AbsorbPointer(
        child: CustomInputField(
          hintText: 'Date système',
          label: 'Date',
          controller: controller.dateController,
          enabled: false,
          suffixIcon: Icons.calendar_today_rounded,
        ),
      );
  Widget _buildTextField({
    required TextEditingController controller,
    bool readOnly = false,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
    FocusNode? focusNode,
    FocusNode? nextFocus,
    String? Function(String?)? validator,
  }) =>
      CustomInputField(
        hintText: hint,
        label: label,
        controller: controller,
        enabled: !readOnly,
        icon: icon,
        isParagraph: maxLines > 1,
        validator: validator,
      );

  void _submitForm(BuildContext context) async {
    FocusScope.of(context).unfocus();

    if (isReadOnly) {
      Helper.showSnackBar(
        controller.selectedJournal.value?.mobileLockedReason ??
            'Lecture seule',
        context,
        SnackBarType.warning,
      );
      return;
    }

    if (!_formKey.currentState!.validate()) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Veuillez remplir tous les champs obligatoires',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(10),
        ),
      );
      return;
    }

    bool success;
    if (isEditing) {
      success = await controller.updateJournal(context, journalId);
    } else {
      success = await controller.createJournal(context);
    }

    if (success) {
      await controller.getAllJournals();
      _showSuccessAnimation(context);
    }
  }

  void _showSuccessAnimation(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle,
                color: AppColors.mediumGreen,
                size: 48,
              ),
              const SizedBox(height: 20),
              Text(
                isEditing
                    ? 'Journal mis à jour avec succès'
                    : 'Journal créé avec succès',
                style: AppTextStyles.settingsStyle.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.grey800,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );

    Future.delayed(const Duration(milliseconds: 1500), () {
      Navigator.of(context).pop();
      Get.back();
    });
  }
}
