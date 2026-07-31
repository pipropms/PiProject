import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../../core/core.dart';
import '../../../../../core/helpers/helpers.dart';
import '../../../../home/presentation/manager/controllers/home_controller.dart';
import '../../../data/models/journal_model.dart';
import '../../../data/repositories/journal_repo.dart';

class JournalController extends GetxController {
  final RxList<String> allowedFields = <String>[].obs;
  final RxBool allowedFieldsLoading = false.obs;

  final RxString selectedOrganismeTab = 'entreprise'.obs;

  final TextEditingController dateController = TextEditingController();
  final TextEditingController meteoController = TextEditingController();
  final TextEditingController accidentsController = TextEditingController();
  final TextEditingController materiauxController = TextEditingController();
  final TextEditingController essaisController = TextEditingController();
  final TextEditingController experienceController = TextEditingController();
  final TextEditingController observationsController = TextEditingController();
  final TextEditingController ressourcesController = TextEditingController();
  final TextEditingController approvisionnementController =
      TextEditingController();
  final TextEditingController travauxController = TextEditingController();

  final TextEditingController listeAssistantsController =
      TextEditingController();
  final TextEditingController listeEquipementsController =
      TextEditingController();
  final TextEditingController travauxTerminesController =
      TextEditingController();
  final TextEditingController notesFluxTravailController =
      TextEditingController();

  final RxList<JournalModel> journalList = <JournalModel>[].obs;
  final RxList<JournalModel> filteredJournalList = <JournalModel>[].obs;
  final Rx<JournalModel?> selectedJournal = Rx<JournalModel?>(null);

  final RxString searchText = ''.obs;
  final RxBool sortAscending = true.obs;

  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxString errorMessage = ''.obs;

  final RxInt projectId = 0.obs;

  bool _isGettingJournals = false;
  DateTime? _lastGetJournalsAt;

  void changeOrganismeTab(String value) {
    selectedOrganismeTab.value = value;
  }

  @override
  void onInit() {
    super.onInit();

    if (Get.arguments != null && Get.arguments['projectId'] != null) {
      projectId.value = Get.arguments['projectId'];
    } else {
      try {
        projectId.value = Get.find<HomeController>().selectedIdProject;
      } catch (_) {}
    }

    filteredJournalList.value = [...journalList];

    ever(searchText, (_) => _filterJournals());
    ever(sortAscending, (_) {
      _sortJournals();
      _filterJournals();
    });

    if (projectId.value > 0) {
      getAllJournals(source: 'onInit');
    }

    fetchAllowedFieldsLocal();
  }

  @override
  void onClose() {
    dateController.dispose();
    meteoController.dispose();
    accidentsController.dispose();
    materiauxController.dispose();
    essaisController.dispose();
    experienceController.dispose();
    observationsController.dispose();
    ressourcesController.dispose();
    approvisionnementController.dispose();
    travauxController.dispose();

    listeAssistantsController.dispose();
    listeEquipementsController.dispose();
    travauxTerminesController.dispose();
    notesFluxTravailController.dispose();

    super.onClose();
  }

  Future<JournalModel?> openTodayJournal(
    int projectId,
    BuildContext context,
  ) async {
    final result = await injector<JournalRepository>().getToday(projectId);

    return result.fold(
      (failure) {
        errorMessage.value = failure.message;
        Helper.showSnackBar(failure.message, context, SnackBarType.error);
        return null;
      },
      (journal) => journal,
    );
  }

  Future<void> getAllJournals({
    bool force = false,
    String source = 'unknown',
  }) async {
    if (projectId.value <= 0) return;

    if (_isGettingJournals) {
      debugPrint('getAllJournals blocked: already loading | source=$source');
      return;
    }

    final now = DateTime.now();

    if (!force &&
        _lastGetJournalsAt != null &&
        now.difference(_lastGetJournalsAt!).inMilliseconds < 2000) {
      debugPrint('getAllJournals blocked: too fast | source=$source');
      return;
    }

    _isGettingJournals = true;
    _lastGetJournalsAt = now;

    if (journalList.isEmpty) {
      isLoading.value = true;
    }

    errorMessage.value = '';

    try {
      debugPrint('getAllJournals running | source=$source');

      final result =
          await injector<JournalRepository>().getJournals(projectId.value);

      result.fold(
        (failure) {
          errorMessage.value = failure.message;
          journalList.clear();
          filteredJournalList.clear();
        },
        (journals) {
          final unique = <String, JournalModel>{};

          for (final j in journals ?? <JournalModel>[]) {
            if (j.id != null) {
              unique[j.id!] = j;
            }
          }

          journalList.value = unique.values.toList();
          _sortJournals();
          _filterJournals();
        },
      );
    } catch (e) {
      errorMessage.value = e.toString();
      journalList.clear();
      filteredJournalList.clear();
    } finally {
      isLoading.value = false;
      _isGettingJournals = false;
    }
  }

  Future<void> fetchAllowedFieldsLocal({String? fallbackOrganismeType}) async {
    if (allowedFields.isNotEmpty) return;

    allowedFieldsLoading.value = true;

    try {
      allowedFields.value = [
        'date',
        'meteo',
        'accidents',
        'materiaux',
        'ressources',
        'approvisionnement',
        'travaux',
        'essaisControle',
        'experience',
        'observations',
        'listeAssistants',
        'listeEquipements',
        'travauxTerminesOuEnCours',
        'notesFluxTravail',
      ];
    } catch (_) {
      allowedFields.value = ['date', 'meteo'];
    } finally {
      allowedFieldsLoading.value = false;
    }
  }

  void toggleSortOrder() {
    sortAscending.value = !sortAscending.value;
  }

  void _sortJournals() {
    final sortedList = List<JournalModel>.from(journalList);

    sortedList.sort((a, b) {
      DateTime? dateA;
      DateTime? dateB;

      try {
        if (a.jour != null && a.mois != null && a.annee != null) {
          dateA = DateTime(a.annee!, a.mois!, a.jour!);
        }

        if (b.jour != null && b.mois != null && b.annee != null) {
          dateB = DateTime(b.annee!, b.mois!, b.jour!);
        }
      } catch (_) {}

      if (dateA == null && dateB == null) return 0;
      if (dateA == null) return 1;
      if (dateB == null) return -1;

      return sortAscending.value
          ? dateA.compareTo(dateB)
          : dateB.compareTo(dateA);
    });

    journalList.value = sortedList;
  }

void _filterJournals() {
  final query = searchText.value.trim().toLowerCase();

  if (query.isEmpty) {
    filteredJournalList.value = [...journalList];
    return;
  }

  final normalizedQuery = query.replaceAll('-', '/');

  filteredJournalList.value = journalList.where((journal) {
    if (journal.jour == null ||
        journal.mois == null ||
        journal.annee == null) {
      return false;
    }

    final day = journal.jour!.toString();
    final month = journal.mois!.toString();
    final year = journal.annee!.toString();

    final day2 = day.padLeft(2, '0');
    final month2 = month.padLeft(2, '0');

    final formats = [
      '$day/$month/$year',
      '$day2/$month2/$year',
      '$day-$month-$year',
      '$day2-$month2-$year',
      '$day/$month',
      '$day2/$month2',
      '$day',
      '$day2',
      '$month',
      '$month2',
      '$year',
    ];

    return formats.any(
      (dateText) => dateText.toLowerCase().contains(normalizedQuery),
    );
  }).toList();
}

  void updateSearchText(String text) {
    if (searchText.value == text) return;
    searchText.value = text;
  }

  JournalModel? getJournalById(String id, BuildContext context) {
    try {
      final journal = journalList.firstWhere((j) => j.id == id);
      selectedJournal.value = journal;
      return journal;
    } catch (_) {
      errorMessage.value = 'Journal non trouvé';
      Helper.showSnackBar('Journal non trouvé', context, SnackBarType.error);
      return null;
    }
  }

  void loadJournalToForm(JournalModel journal) {
    dateController.text = (journal.jour != null &&
            journal.mois != null &&
            journal.annee != null)
        ? '${journal.jour!.toString().padLeft(2, '0')}/${journal.mois!.toString().padLeft(2, '0')}/${journal.annee}'
        : '';

    meteoController.text = journal.meteo ?? '';
    accidentsController.text = journal.accidents ?? '';
    materiauxController.text = journal.materiaux ?? '';
    essaisController.text = journal.essaisControle ?? '';
    experienceController.text = journal.experience ?? '';
    observationsController.text = journal.observations ?? '';
    ressourcesController.text = journal.ressources ?? '';
    approvisionnementController.text = journal.approvisionnement ?? '';
    travauxController.text = journal.travaux ?? '';

listeAssistantsController.text = '';
listeEquipementsController.text = '';
travauxTerminesController.text = journal.travaux ?? '';
notesFluxTravailController.text = journal.observations ?? '';
  }

  void clearForm() {
    dateController.clear();
    meteoController.clear();
    accidentsController.clear();
    materiauxController.clear();
    essaisController.clear();
    experienceController.clear();
    observationsController.clear();
    ressourcesController.clear();
    approvisionnementController.clear();
    travauxController.clear();

    listeAssistantsController.clear();
    listeEquipementsController.clear();
    travauxTerminesController.clear();
    notesFluxTravailController.clear();
  }

  String? _clean(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  Map<String, dynamic> buildCreatePayload() {
    final payload = <String, dynamic>{};

    final dt = DateFormat('dd/MM/yyyy').parse(dateController.text);

    payload['jour'] = dt.day;
    payload['mois'] = dt.month;
    payload['annee'] = dt.year;

    payload['accidents'] = _clean(accidentsController.text);
    payload['materiaux'] = _clean(materiauxController.text);
    payload['essaisControle'] = _clean(essaisController.text);
    payload['experience'] = _clean(experienceController.text);
    payload['observations'] = _clean(observationsController.text);
    payload['ressources'] = _clean(ressourcesController.text);
    payload['approvisionnement'] = _clean(approvisionnementController.text);
    payload['travaux'] = _clean(travauxController.text);

    payload['listeAssistants'] = _clean(listeAssistantsController.text);
    payload['listeEquipements'] = _clean(listeEquipementsController.text);
    payload['travauxTerminesOuEnCours'] = _clean(travauxTerminesController.text);
    payload['notesFluxTravail'] = _clean(notesFluxTravailController.text);

    payload.removeWhere((key, value) => value == null);

    return payload;
  }

  Map<String, dynamic> buildUpdatePayload() {
    final body = <String, dynamic>{};

    body['accidents'] = _clean(accidentsController.text);
    body['materiaux'] = _clean(materiauxController.text);
    body['essaisControle'] = _clean(essaisController.text);
    body['experience'] = _clean(experienceController.text);
    body['observations'] = _clean(observationsController.text);
    body['ressources'] = _clean(ressourcesController.text);
    body['approvisionnement'] = _clean(approvisionnementController.text);
    body['travaux'] = _clean(travauxController.text);

    body['listeAssistants'] = _clean(listeAssistantsController.text);
    body['listeEquipements'] = _clean(listeEquipementsController.text);
    body['travauxTerminesOuEnCours'] = _clean(travauxTerminesController.text);
    body['notesFluxTravail'] = _clean(notesFluxTravailController.text);

    body.removeWhere((key, value) => value == null);

    return body;
  }

  bool _validateCreate(BuildContext context) {
    if (dateController.text.isEmpty) {
      Helper.showSnackBar(
        'Veuillez sélectionner une date',
        context,
        SnackBarType.error,
      );
      return false;
    }

    return true;
  }

  Future<bool> createJournal(BuildContext context) async {
    isSubmitting.value = true;
    errorMessage.value = '';

    try {
      if (!_validateCreate(context)) return false;

      final payload = buildCreatePayload();

      final result = await injector<JournalRepository>()
          .addJournalPayload(payload, projectId.value);

      return result.fold(
        (failure) {
          errorMessage.value = failure.message;
          Helper.showSnackBar('Erreur', context, SnackBarType.error);
          return false;
        },
        (_) async {
          await getAllJournals(force: true, source: 'createJournal');

          Helper.showSnackBar(
            'Journal créé avec succès',
            context,
            SnackBarType.success,
          );

          clearForm();
          return true;
        },
      );
    } catch (e) {
      errorMessage.value = 'Erreur lors de la création: ${e.toString()}';
      Helper.showSnackBar('Erreur', context, SnackBarType.error);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> updateJournal(BuildContext context, String journalId) async {
    isSubmitting.value = true;
    errorMessage.value = '';

    try {
      final payload = buildUpdatePayload();

      final result = await injector<JournalRepository>()
          .updateJournalPayload(journalId, payload);

      return result.fold(
        (failure) {
          errorMessage.value = failure.message;
          Helper.showSnackBar('Erreur', context, SnackBarType.error);
          return false;
        },
        (_) async {
          await getAllJournals(force: true, source: 'updateJournal');

          Helper.showSnackBar(
            'Journal mis à jour avec succès',
            context,
            SnackBarType.success,
          );

          return true;
        },
      );
    } catch (e) {
      errorMessage.value = 'Erreur lors de la mise à jour: ${e.toString()}';
      Helper.showSnackBar('Erreur', context, SnackBarType.error);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> deleteJournal(String journalId, BuildContext context) async {
    isSubmitting.value = true;
    errorMessage.value = '';

    try {
      final result = await injector<JournalRepository>().deleteJournal(journalId);

      return result.fold(
        (failure) {
          errorMessage.value = failure.message;

          Helper.showSnackBar(
            'Erreur lors de la suppression',
            context,
            SnackBarType.error,
          );

          return false;
        },
        (_) {
          journalList.removeWhere((j) => j.id == journalId);
          _filterJournals();

          Helper.showSnackBar(
            'Journal supprimé avec succès',
            context,
            SnackBarType.success,
          );

          return true;
        },
      );
    } catch (e) {
      errorMessage.value = 'Erreur lors de la suppression: ${e.toString()}';
      Helper.showSnackBar('Erreur', context, SnackBarType.error);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> selectDate(BuildContext context) async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('fr', 'FR'),
    );

    if (picked != null) {
      dateController.text = DateFormat('dd/MM/yyyy').format(picked);
    }
  }

  bool isJournalCreationAllowed() => true;

  void showCreationLockedMessage(BuildContext context) {
    Helper.showSnackBar(
      'La création de journal est impossible après 18h.',
      context,
      SnackBarType.error,
    );
  }
}