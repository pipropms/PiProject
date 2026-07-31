import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:collection/collection.dart';
import 'package:path_provider/path_provider.dart';
import 'package:printing/printing.dart';

import '../../../../config/app_text_styles.dart';
import '../../../../config/config.dart';
import '../../../../core/core.dart';
import '../../../../core/helpers/helpers.dart';
import '../../../../core/widgets/pdf_view_widget.dart';
import '../../data/models/journal_model.dart';
import '../manager/controllers/journal_controller.dart';
import '../widgets/journal_pdf_builder.dart';

class JournalDetailScreen extends StatefulWidget {
  const JournalDetailScreen({Key? key}) : super(key: key);

  @override
  State<JournalDetailScreen> createState() => _JournalDetailScreenState();
}

class _JournalDetailScreenState extends State<JournalDetailScreen>
    with SingleTickerProviderStateMixin {
  final JournalController controller = Get.find<JournalController>();

  late String journalId;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // TEST: bouton télécharger toujours visible
  bool _isOldJournal(JournalModel? journal) {
    return true;
  }

  bool _effectiveEditable(JournalModel? journal) {
    if (journal == null) return false;
    return journal.canEditMobile;
  }

  String _effectiveLockedReason(JournalModel? journal) {
    if (journal == null) return 'Lecture seule.';
    return journal.mobileLockedReason;
  }

  bool _isAllowedField(String key) {
    if (key == 'date') return true;

    final fields = controller.allowedFields;
    if (fields.isEmpty) return true;

    return fields.contains(key);
  }

  Widget _sectionIfAllowed({
    required String key,
    required String title,
    required String? content,
    required IconData icon,
    required Color color,
  }) {
    if (!_isAllowedField(key)) return const SizedBox.shrink();
    return _buildSection(title, content, icon, color);
  }

  @override
  void initState() {
    super.initState();

    final Map<String, dynamic> args = Get.arguments ?? {};
    journalId = (args['journalId'] ?? '').toString();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final found = controller.journalList.firstWhereOrNull(
        (j) => j.id?.toString() == journalId,
      );

      if (found != null) {
        controller.selectedJournal.value = found;

        await controller.fetchAllowedFieldsLocal(
          fallbackOrganismeType: found.organismeType?.toString(),
        );
      } else {
        await controller.fetchAllowedFieldsLocal();
      }
    });

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutQuint),
    );

    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) _animationController.forward();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  JournalModel? _currentJournal() {
    return controller.journalList.firstWhereOrNull(
          (x) => x.id?.toString() == journalId,
        ) ??
        controller.selectedJournal.value;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.grey200.withOpacity(0.3),
        appBar: AppBar(
          elevation: 0,
          backgroundColor: AppColors.constructionGrey,
          title: Text(
            'Journal de Chantier',
            style: AppTextStyles.settingsStyle.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.grey800,
            ),
          ),
          actions: [
            Obx(() {
              final journal = _currentJournal();
              final editable = _effectiveEditable(journal);

              return Row(
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.edit,
                      color:
                          editable ? AppColors.primaryColor : AppColors.grey500,
                    ),
                    onPressed: editable
                        ? () {
                            HapticFeedback.lightImpact();

                            if (journal != null) {
                              controller.selectedJournal.value = journal;
                              controller.loadJournalToForm(journal);

                              Get.toNamed(
                                AppRoutes.JOURNAL_FORM,
                                arguments: {
                                  'journalId': journalId,
                                  'isEditing': true,
                                },
                              );
                            }
                          }
                        : () {
                            HapticFeedback.lightImpact();
                            Helper.showSnackBar(
                              _effectiveLockedReason(journal),
                              context,
                              SnackBarType.warning,
                            );
                          },
                  ),
                  if (journal != null)
                    IconButton(
                      icon: const Icon(
                        Icons.visibility,
                        color: AppColors.primaryColor,
                      ),
                      tooltip: 'Voir PDF',
                      onPressed: () => viewJournalPdf(journal),
                    ),
                  if (_isOldJournal(journal))
                    IconButton(
                      icon: const Icon(
                        Icons.download,
                        color: AppColors.primaryColor,
                      ),
                      tooltip: 'Télécharger PDF',
                      onPressed: () async {
                        if (journal != null) {
                          await downloadJournalPdf(journal);
                        }
                      },
                    ),
                ],
              );
            }),
          ],
        ),
        body: Obx(() {
          if (controller.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryColor,
                strokeWidth: 3,
              ),
            );
          }

          final journal = controller.selectedJournal.value;

          if (journal == null) {
            return Center(
              child: Text(
                'Journal non trouvé',
                style: AppTextStyles.settingsStyle.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.grey700,
                ),
              ),
            );
          }

          final isEditable = _effectiveEditable(journal);

          return FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(journal),
                    const SizedBox(height: 16),
                    if (!isEditable) ...[
                      _buildLockedBanner(_effectiveLockedReason(journal)),
                      const SizedBox(height: 16),
                    ],
                    _sectionIfAllowed(
                      key: 'meteo',
                      title: 'Météo',
                      content: journal.meteo,
                      icon: _getWeatherIcon(journal.meteo),
                      color: AppColors.primaryColor,
                    ),
                    _sectionIfAllowed(
                      key: 'accidents',
                      title: 'Accidents',
                      content: journal.accidents,
                      icon: Icons.warning_amber_rounded,
                      color: AppColors.danger,
                    ),
                    _sectionIfAllowed(
                      key: 'materiaux',
                      title: 'Matériaux/Équipements',
                      content: journal.materiaux,
                      icon: Icons.category,
                      color: AppColors.mediumBlue,
                    ),
                    _sectionIfAllowed(
                      key: 'ressources',
                      title: 'Ressources',
                      content: journal.ressources,
                      icon: Icons.groups_2,
                      color: AppColors.mediumBlue,
                    ),
                    _sectionIfAllowed(
                      key: 'approvisionnement',
                      title: 'Approvisionnement',
                      content: journal.approvisionnement,
                      icon: Icons.local_shipping_outlined,
                      color: AppColors.mediumGreen,
                    ),
                    _sectionIfAllowed(
                      key: 'travaux',
                      title: 'Travaux',
                      content: journal.travaux,
                      icon: Icons.construction,
                      color: AppColors.darkBlue,
                    ),
                    _sectionIfAllowed(
                      key: 'essaisControle',
                      title: 'Essais de contrôle',
                      content: journal.essaisControle,
                      icon: Icons.check_circle_outline,
                      color: AppColors.mediumGreen,
                    ),
                    _sectionIfAllowed(
                      key: 'experience',
                      title: 'Expérience',
                      content: journal.experience,
                      icon: Icons.psychology,
                      color: AppColors.mediumYellow,
                    ),
                    _sectionIfAllowed(
                      key: 'observations',
                      title: 'Observations',
                      content: journal.observations,
                      icon: Icons.visibility,
                      color: AppColors.darkBlue,
                    ),
                    const SizedBox(height: 16),
                    _buildActionButtons(journal, isEditable),
                  ],
                ),
              ),
            ),
          );
        }),
      );

  Widget _buildLockedBanner(String reason) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.mediumYellow.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.mediumYellow.withOpacity(0.35),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock, color: AppColors.mediumYellow),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              reason,
              style: AppTextStyles.settingsStyle.copyWith(
                fontSize: 13,
                color: AppColors.grey800,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _getWeatherIcon(String? meteo) {
    if (meteo == null) return Icons.wb_sunny;

    final m = meteo.toLowerCase();

    if (m.contains('pluie') || m.contains('pluvieux')) return Icons.water_drop;
    if (m.contains('nuage') || m.contains('couvert')) return Icons.cloud;
    if (m.contains('neige')) return Icons.ac_unit;
    if (m.contains('orage')) return Icons.flash_on;
    if (m.contains('vent')) return Icons.air;

    return Icons.wb_sunny;
  }

  Widget _buildActionButtons(JournalModel journal, bool isEditable) {
    if (!isEditable) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => viewJournalPdf(journal),
              icon: const Icon(Icons.visibility),
              label: const Text('Voir PDF'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryColor,
                side: const BorderSide(color: AppColors.primaryColor),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => downloadJournalPdf(journal),
              icon: const Icon(Icons.download),
              label: const Text('Télécharger PDF'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: isEditable
                ? () {
                    HapticFeedback.lightImpact();

                    final journal = _currentJournal();

                    if (journal != null) {
                      controller.selectedJournal.value = journal;
                      controller.loadJournalToForm(journal);

                      Get.toNamed(
                        AppRoutes.JOURNAL_FORM,
                        arguments: {
                          'journalId': journalId,
                          'isEditing': true,
                        },
                      );
                    }
                  }
                : null,
            icon: const Icon(Icons.edit),
            label: Text(isEditable ? 'Modifier' : 'Lecture seule'),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  isEditable ? AppColors.primaryColor : AppColors.grey500,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => Get.back(),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Retour'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.grey700,
              side: const BorderSide(color: AppColors.grey400),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(JournalModel journal) {
    String formattedDate = 'Date non disponible';

    if (journal.jour != null && journal.mois != null && journal.annee != null) {
      try {
        final date = DateTime(journal.annee!, journal.mois!, journal.jour!);
        formattedDate = DateFormat('dd MMMM yyyy', 'fr_FR').format(date);
      } catch (_) {
        formattedDate = 'Date invalide';
      }
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Date du journal',
            style: AppTextStyles.settingsStyle.copyWith(
              fontSize: 14,
              color: AppColors.grey600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            formattedDate,
            style: AppTextStyles.settingsStyle.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.grey800,
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.grey200),
          const SizedBox(height: 16),
          _buildInfoItem(
            Icons.info_outline,
            'Statut',
            journal.statusLabel,
          ),
          _buildInfoItem(
            journal.isLocked ? Icons.visibility : Icons.edit,
            'Accès',
            journal.accessLabel,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.grey600),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            '$label : $value',
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.settingsStyle.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppColors.grey700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSection(
    String title,
    String? content,
    IconData icon,
    Color color,
  ) {
    final value =
        (content == null || content.trim().isEmpty) ? 'N/A' : content.trim();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.settingsStyle.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.grey800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: AppTextStyles.settingsStyle.copyWith(
                    fontSize: 14,
                    color:
                        value == 'N/A' ? AppColors.grey500 : AppColors.grey700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _pdfFileName(JournalModel journal) {
    final date = [
      journal.annee?.toString() ?? 'journal',
      journal.mois?.toString().padLeft(2, '0') ?? '',
      journal.jour?.toString().padLeft(2, '0') ?? '',
    ].where((part) => part.isNotEmpty).join('-');

    return 'journal-chantier-$date.pdf';
  }

  Future<void> viewJournalPdf(JournalModel journal) async {
    final pdf = buildJournalPdfDocument(journal);
    final bytes = await pdf.save();
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${_pdfFileName(journal)}');

    await file.writeAsBytes(bytes, flush: true);

    if (!mounted) return;

    await Get.to(() => PDFViewer(localPath: file.path));
  }

  Future<void> downloadJournalPdf(JournalModel journal) async {
    final pdf = buildJournalPdfDocument(journal);

    await Printing.sharePdf(
      bytes: await pdf.save(),
      filename: _pdfFileName(journal),
    );
  }

  Future<void> exportJournalAsPdf(JournalModel journal) async {
    await downloadJournalPdf(journal);
  }
}
