import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../../../../config/app_text_styles.dart';
import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../../../../core/helpers/helpers.dart';
import '../../../../core/routes/app_routes.dart';
import '../../../../core/widgets/pdf_view_widget.dart';
import '../../data/models/journal_model.dart';
import '../manager/controllers/journal_controller.dart';
import '../widgets/download_journal_dialog.dart';
import '../widgets/journal_pdf_builder.dart';

class JournalsScreen extends StatefulWidget {
  final bool isStandalone;

  const JournalsScreen({
    super.key,
    this.isStandalone = false,
  });

  @override
  State<JournalsScreen> createState() => _JournalsScreenState();
}

class _JournalsScreenState extends State<JournalsScreen> {
  final JournalController controller = Get.find<JournalController>();
  final TextEditingController _searchController = TextEditingController();

  bool _didLoad = false;

  @override
  void initState() {
    super.initState();

    _searchController.addListener(() {
      controller.updateSearchText(_searchController.text);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadJournalsOnce();
    });
  }

  Future<void> _loadJournalsOnce() async {
    if (_didLoad) return;
    _didLoad = true;

    final bool hasData = controller.filteredJournalList.isNotEmpty;

    try {
      if (!hasData) {
        controller.isLoading.value = true;
      }

      await controller.getAllJournals(source: 'JournalsScreen');
    } catch (e, st) {
      print('Erreur lors du chargement des journaux: $e');
      print(st);

      if (mounted) {
        Helper.showSnackBar(
          'Erreur lors du chargement des journaux',
          context,
          SnackBarType.error,
        );
      }
    } finally {
      if (!hasData) {
        controller.isLoading.value = false;
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _isClosedJournal(JournalModel journal) {
    return !journal.canEditMobile;
  }

  void _openJournalForm(JournalModel journal) async {
    if (journal.id == null) return;

    HapticFeedback.lightImpact();

    controller.selectedJournal.value = journal;
    controller.loadJournalToForm(journal);

    await Get.toNamed(
      AppRoutes.JOURNAL_FORM,
      arguments: {
        'journalId': journal.id!,
        'isEditing': true,
      },
    );
  }

  void _showDownloadDialog(JournalModel journal) {
    showDialog(
      context: context,
      builder: (_) => DownloadJournalDialog(
        onDownload: () async {
          if (journal.id == null) return;

          controller.selectedJournal.value = journal;
          await exportJournalAsPdf(journal);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isStandalone) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'Journal de Chantier',
            style: AppTextStyles.settingsStyle.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          backgroundColor: AppColors.constructionGrey,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black),
        ),
        backgroundColor: AppColors.constructionGrey,
        body: Column(
          children: [
            _buildSearchAndFilterBar(),
            Expanded(child: _buildJournalList(isEmbedded: false)),
          ],
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildSearchAndFilterBar(),
        _buildJournalList(isEmbedded: true),
      ],
    );
  }

  Widget _buildJournalList({required bool isEmbedded}) {
    return Obx(() {
      if (controller.isLoading.value &&
          controller.filteredJournalList.isEmpty) {
        return const Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: CircularProgressIndicator(
              color: AppColors.primaryColor,
              strokeWidth: 3,
            ),
          ),
        );
      }

      if (controller.filteredJournalList.isEmpty) {
        return controller.searchText.value.isEmpty
            ? _buildEmptyState()
            : _buildNoResultsState();
      }

      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: controller.filteredJournalList.length,
        shrinkWrap: isEmbedded,
        physics: isEmbedded
            ? const NeverScrollableScrollPhysics()
            : const AlwaysScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          final journal = controller.filteredJournalList[index];
          return _buildJournalCard(journal);
        },
      );
    });
  }

  Widget _buildSearchAndFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: AppColors.constructionGrey,
      child: Column(
        children: [
          Container(
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderGrey),
            ),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Rechercher un journal...',
                prefixIcon: const Icon(Icons.search, color: AppColors.grey600),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Rechercher par date',
                      icon: const Icon(Icons.calendar_today,
                          color: AppColors.grey600, size: 20),
                      onPressed: () async {
                        // Open date picker and set search text to selected date
                        final now = DateTime.now();
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: now,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2030),
                          locale: const Locale('fr', 'FR'),
                        );

                        if (picked != null) {
                          final formatted =
                              DateFormat('dd/MM/yyyy', 'fr_FR').format(picked);
                          _searchController.text = formatted;
                          controller.updateSearchText(formatted);
                        }
                      },
                    ),
                    IconButton(
                      tooltip: 'Effacer',
                      icon: const Icon(Icons.close,
                          color: AppColors.grey600, size: 20),
                      onPressed: () {
                        _searchController.clear();
                        controller.updateSearchText('');
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Obx(
                  () => Text(
                    controller.searchText.value.isEmpty
                        ? 'Tous les journaux'
                        : '${controller.filteredJournalList.length} résultats',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.settingsStyle.copyWith(
                      fontSize: 14,
                      color: AppColors.grey700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  controller.toggleSortOrder();
                  HapticFeedback.lightImpact();
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Obx(
                      () => Icon(
                        controller.sortAscending.value
                            ? Icons.arrow_upward
                            : Icons.arrow_downward,
                        size: 16,
                        color: AppColors.primaryColor,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Trier par date',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.settingsStyle.copyWith(
                        fontSize: 14,
                        color: AppColors.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildJournalCard(JournalModel journal) {
    String formattedDate = 'Date non disponible';

    if (journal.jour != null && journal.mois != null && journal.annee != null) {
      final date = DateTime(
        journal.annee!,
        journal.mois!,
        journal.jour!,
      );

      formattedDate = DateFormat('dd/MM/yyyy', 'fr_FR').format(date);
    }

    final bool isClosed = _isClosedJournal(journal);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.borderGrey),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.calendar_today_rounded,
                  color: AppColors.primaryColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  formattedDate,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.settingsStyle.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (!isClosed)
                IconButton(
                  tooltip: 'Modifier',
                  onPressed: () => _openJournalForm(journal),
                  icon: const Icon(
                    Icons.edit_rounded,
                    size: 22,
                    color: AppColors.primaryColor,
                  ),
                ),
              IconButton(
                tooltip: 'Télécharger',
                onPressed: () {
                  HapticFeedback.lightImpact();
                  _showDownloadDialog(journal);
                },
                icon: const Icon(
                  Icons.download_rounded,
                  size: 22,
                  color: AppColors.primaryColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.book_outlined,
            size: 64,
            color: AppColors.primaryColor,
          ),
          const SizedBox(height: 24),
          Text(
            'Aucun journal de chantier',
            style: AppTextStyles.settingsStyle.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.grey800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    return const Center(
      child: Text('Aucun résultat trouvé'),
    );
  }

  Future<void> exportJournalAsPdf(JournalModel journal) async {
    final pdf = buildJournalPdfDocument(journal);

    try {
      final bytes = await pdf.save();

      final dir = await getTemporaryDirectory();
      final filePath =
          '${dir.path}/journal_${journal.id ?? DateTime.now().millisecondsSinceEpoch}.pdf';

      final file = File(filePath);
      await file.writeAsBytes(bytes, flush: true);

      if (!mounted) return;

      await Get.to(() => PDFViewer(localPath: filePath));
    } catch (e, st) {
      print('Erreur PDF: $e');
      print(st);

      if (mounted) {
        Helper.showSnackBar(
          'Erreur lors de l’ouverture du PDF',
          context,
          SnackBarType.error,
        );
      }
    }
  }
}
