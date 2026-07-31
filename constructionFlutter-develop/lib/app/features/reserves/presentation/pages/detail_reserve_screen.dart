import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_slideshow/flutter_image_slideshow.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../../../config/app_colors.dart';
import '../../../../config/app_raduis.dart';
import '../../../../config/app_text_styles.dart';
import '../../../../config/base_url_config.dart';
import '../../../../core/widgets/custom_drawer.dart';
import '../../../../core/widgets/custom_loading_widget.dart';
import '../../../../core/widgets/empty_data_widget.dart';
import '../../../../core/widgets/scroll_menu.dart';
import '../../../events/data/models/event_model.dart';
import '../../../home/presentation/manager/controllers/home_controller.dart';
import '../../data/models/reserve_model.dart';
import '../manager/controllers/reserve_controller.dart';
import '../widgets/reserve_card_widget.dart';
import '../widgets/web_pdf_viewer_detail.dart';
import 'view_location_screen.dart';
import '../../../../core/services/injector.dart';
import '../../data/repositories/reserve_repo.dart';
import '../../../../core/widgets/pdf_view_widget.dart';

class ReserveDetailScreen extends StatelessWidget {
  const ReserveDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ReserveController controller = Get.find<ReserveController>();

    final Map<String, dynamic> args = Get.arguments ?? {};
    final ReserveModel initialReserve = args['reserveModel'];

    final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: AppColors.constructionGrey,
      endDrawer: CustomDrawer(isMainDrawer: false, title: initialReserve.nom),
      body: FutureBuilder(
        future: injector<ReserveRepoImpl>().getReserveById(initialReserve.id!),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final result = snapshot.data!;

          return result.fold(
            (failure) => Center(child: Text(failure.message)),
            (reserveModel) {
              if (reserveModel == null) {
                return const Center(child: Text('Réserve introuvable'));
              }

              return SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildProjectHeader(scaffoldKey),
                    _buildMenu(controller, reserveModel),
                    _buildSelectedScreen(controller, context, reserveModel),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildProjectHeader(GlobalKey<ScaffoldState> scaffoldKey) {
    final project = Get.find<HomeController>().projectModel.value;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.borderGrey),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            InkWell(
              onTap: () => scaffoldKey.currentState?.openEndDrawer(),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.menu_rounded,
                  color: AppColors.primaryColor,
                  size: 22,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    project.name ?? 'Chantier',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.cardStyle.copyWith(
                      color: AppColors.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 13,
                        color: AppColors.primaryColor,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          project.localisation ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardStyle.copyWith(
                            color: AppColors.grey700,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            _buildStatusChip(project.isActive == true),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChip(bool isActive) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: isActive ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      isActive ? 'Actif' : 'Archive',
      style: AppTextStyles.cardStyle.copyWith(
        color: isActive ? AppColors.success : AppColors.danger,
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Widget _buildMenu(ReserveController controller, ReserveModel reserveModel) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MenuScrollWidget(
            menuItems: const ['Détail', 'Zone'],
            onItemSelected: (selectedIndex) {
              controller.selectedItem.value = selectedIndex;
            },
          ),
        ],
      );

  Widget _buildSelectedScreen(
    ReserveController controller,
    BuildContext context,
    ReserveModel reserveModel,
  ) => Obx(() {
    switch (controller.selectedItem.value) {
      case 0:
        return _buildDetailsWidget(context, reserveModel);
      case 1:
        return Expanded(
          child: SizedBox.expand(
            child: WebPDFViewer(
              initialMarkers: reserveModel.markers,
              pdfUrl:
                  '${BaseUrlConfig.getBaseUrl}/${reserveModel.filePlan?.path ?? ''}',
              showAppBar: false,
              enableMarkerEditing: false,
            ),
          ),
        );

      default:
        return const SizedBox.shrink(); // Handle default case
    }
  });
}

Widget _buildDetailsWidget(BuildContext context, ReserveModel reserveModel) =>
    Expanded(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            _sliderImage(context, reserveModel),
            const SizedBox(height: 12),
            _detailWidget(context, reserveModel),
            const SizedBox(height: 24), // Add some bottom padding for scrolling
          ],
        ),
      ),
    );
Widget _sliderImage(BuildContext context, ReserveModel reserveModel) => Padding(
  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
  child: Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: AppColors.grey300.withOpacity(0.5),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              const Icon(
                Icons.photo_library_rounded,
                color: AppColors.primaryColor,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                "Images",
                style: AppTextStyles.detailProjectStyle.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (reserveModel.imagesPath?.isNotEmpty == true)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "${reserveModel.imagesPath!.length} photo${reserveModel.imagesPath!.length > 1 ? 's' : ''}",
                    style: AppTextStyles.reserveCardStyle.copyWith(
                      color: AppColors.primaryColor,
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Stack(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(16),
              ),
              child: ImageSlideshow(
                height: MediaQuery.of(context).size.height * 0.3,
                initialPage: 0,
                indicatorColor: AppColors.primaryColor,
                indicatorBackgroundColor: Colors.white.withOpacity(0.5),
                indicatorRadius: 4,
                autoPlayInterval: 0,
                isLoop: true,
                onPageChanged: (value) {},
                children: reserveModel.imagesPath?.isNotEmpty == true
                    ? reserveModel.imagesPath!
                          .map(
                            (imagePath) => Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.network(
                                  '${BaseUrlConfig.getBaseUrl}/$imagePath',
                                  fit: BoxFit.cover,
                                  loadingBuilder:
                                      (context, child, loadingProgress) {
                                        if (loadingProgress == null)
                                          return child;
                                        return Container(
                                          color: AppColors.grey200,
                                          child: Center(
                                            child: CircularProgressIndicator(
                                              value:
                                                  loadingProgress
                                                          .expectedTotalBytes !=
                                                      null
                                                  ? loadingProgress
                                                            .cumulativeBytesLoaded /
                                                        loadingProgress
                                                            .expectedTotalBytes!
                                                  : null,
                                              valueColor:
                                                  const AlwaysStoppedAnimation<
                                                    Color
                                                  >(AppColors.primaryColor),
                                            ),
                                          ),
                                        );
                                      },
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                        color: AppColors.grey200,
                                        child: const Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.error_outline,
                                                color: AppColors.danger,
                                                size: 32,
                                              ),
                                              SizedBox(height: 8),
                                              Text(
                                                "Erreur de chargement",
                                                style: TextStyle(
                                                  color: AppColors.danger,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                ),
                              ],
                            ),
                          )
                          .toList()
                    : [
                        Container(
                          color: AppColors.grey200,
                          child: const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.image_not_supported,
                                  color: AppColors.grey600,
                                  size: 48,
                                ),
                                SizedBox(height: 16),
                                Text(
                                  "Aucune image disponible",
                                  style: TextStyle(
                                    color: AppColors.grey700,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
              ),
            ),
            // Image counter badge
            if (reserveModel.imagesPath?.length != null &&
                reserveModel.imagesPath!.length > 1)
              Positioned(
                top: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(AppBorderRadius.small),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.photo_library,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "${reserveModel.imagesPath!.length}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  ),
);

Widget _detailWidget(BuildContext context, ReserveModel reserveModel) =>
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Container(
        width: MediaQuery.of(context).size.width,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.grey300.withOpacity(0.5),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDataRow('Nom', reserveModel.nom ?? 'Non spécifié'),
            const SizedBox(height: 16),
            _buildDataRow(
              'Description',
              reserveModel.declaration ?? 'Aucune description',
            ),
            if (reserveModel.localisation != null) ...[
              const SizedBox(height: 16),
              _buildLocationCard(
                context,
                reserveModel.localisation ?? 'Non spécifiée',
              ),
            ],
            const SizedBox(height: 16),
            _buildDataPriorityRow(
              'Priorité',
              reserveModel.priority ?? 'Non définie',
            ),
            const SizedBox(height: 16),
            _buildDataStatusRow('Statut', reserveModel.status ?? 'En cours'),
            if (reserveModel.aiDefectLabel != null &&
                reserveModel.aiDefectLabel!.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildDataRow(
                'Défaut détecté',
                reserveModel.aiDefectLabel!,
              ),
              const SizedBox(height: 16),
              _buildDataRow(
                'Confiance IA',
                '${reserveModel.aiConfidence?.toStringAsFixed(2) ?? '0'}%',
              ),
              if (reserveModel.aiResolution != null &&
                  reserveModel.aiResolution!.steps.isNotEmpty) ...[
                const SizedBox(height: 24),
                _buildDataRow(
                  'Étapes de résolution',
                  reserveModel.aiResolution!.steps
                      .asMap()
                      .entries
                      .map((entry) => '${entry.key + 1}. ${entry.value}')
                      .join('\n'),
                ),
              ],
              if (reserveModel.aiResolution?.pdf != null &&
                  reserveModel.aiResolution!.pdf!.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildPdfButtons(context, reserveModel),
              ],
            ],
          ],
        ),
      ),
    );

Widget _buildDataRow(
  String label,
  String value, {
  bool underline = false,
  VoidCallback? onTap,
}) => GestureDetector(
  onTap: onTap,
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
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
            label,
            style: AppTextStyles.detailProjectStyle.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.grey800,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 8),
            const Icon(Icons.map, color: AppColors.primaryColor, size: 16),
          ],
        ],
      ),
      const SizedBox(height: 8),
      Padding(
        padding: const EdgeInsets.only(left: 12.0),
        child: Text(
          value,
          style: AppTextStyles.detailProjectStyle.copyWith(
            fontSize: 14,
            color: AppColors.grey700,
            fontWeight: FontWeight.w400,
            height: 1.4,
            decoration: underline ? TextDecoration.underline : null,
          ),
        ),
      ),
    ],
  ),
);
Widget _buildDataPriorityRow(
  String label,
  String priority, {
  bool underline = false,
}) =>
    _buildDataRow(label, _formatPriorityLabel(priority), underline: underline);

Widget _buildDataStatusRow(
  String label,
  String status, {
  bool underline = false,
}) => _buildDataRow(label, _formatStatusLabel(status), underline: underline);

String _formatStatusLabel(String status) {
  switch (status.toLowerCase().trim()) {
    case 'corrigée':
    case 'corrigee':
    case 'fixed':
    case 'done':
      return 'Corrigée';
    case 'en cours':
    case 'encours':
    case 'in progress':
    default:
      return 'En cours';
  }
}

String _formatPriorityLabel(String priority) {
  switch (priority.toLowerCase()) {
    case 'urgent':
    case 'élevée':
    case 'eleve':
    case 'high':
      return 'Urgent';
    case 'moyenne':
    case 'medium':
      return 'Moyenne';
    case 'faible':
    case 'low':
      return 'Faible';
    default:
      return 'Normal';
  }
}

Widget _buildRowDataRow(
  String label,
  List<TaskClass> tasks, {
  bool underline = false,
}) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Row(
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
          label,
          style: AppTextStyles.detailProjectStyle.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.grey800,
          ),
        ),
      ],
    ),
    const SizedBox(height: 8),
    Padding(
      padding: const EdgeInsets.only(left: 12.0),
      child: tasks.isEmpty
          ? Text(
              'Aucune tâche associée',
              style: AppTextStyles.detailProjectStyle.copyWith(
                fontSize: 14,
                color: AppColors.grey600,
                fontStyle: FontStyle.italic,
              ),
            )
          : Column(
              children: tasks
                  .map(
                    (task) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.grey100,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.grey300, width: 1),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.task_alt,
                            size: 16,
                            color: AppColors.primaryColor,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              task.name ?? 'Tâche sans nom',
                              style: AppTextStyles.detailProjectStyle.copyWith(
                                fontSize: 14,
                                color: AppColors.grey800,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (task.status != null) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _getStatusColor(task.status),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                task.status!,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
    ),
  ],
);

Color _getStatusColor(String? status) {
  if (status == null) return AppColors.grey600;

  switch (status.toLowerCase()) {
    case 'completed':
    case 'terminé':
    case 'termine':
    case 'complété':
    case 'complete':
      return AppColors.success;
    case 'in progress':
    case 'en cours':
    case 'encours':
      return AppColors.warning;
    case 'not started':
    case 'non commencé':
    case 'non commence':
      return AppColors.grey600;
    case 'blocked':
    case 'bloqué':
    case 'bloque':
      return AppColors.danger;
    default:
      return AppColors.primaryColor;
  }
}

Widget _buildPdfButtons(BuildContext context, ReserveModel reserveModel) {
  final String? pdfPath = reserveModel.aiResolution?.pdf;
  print('reserveModel.aiResolution?.pdf = $pdfPath');

  if (pdfPath == null || pdfPath.isEmpty) {
    return const SizedBox.shrink();
  }

  return Row(
    children: [
      Expanded(
        child: ElevatedButton.icon(
          onPressed: () => _openPdf(context, pdfPath),
          icon: const Icon(Icons.visibility),
          label: const Text('Voir le guide PDF'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryColor,
            foregroundColor: Colors.white,
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: ElevatedButton.icon(
          onPressed: () => _downloadPdf(context, pdfPath),
          icon: const Icon(Icons.download),
          label: const Text('Télécharger le PDF'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryColor,
            foregroundColor: Colors.white,
          ),
        ),
      ),
    ],
  );
}

void _openPdf(BuildContext context, String? pdfPath) async {
  print('Opening PDF: $pdfPath');
  if (pdfPath == null || pdfPath.isEmpty) {
    _showPdfNotFound(context);
    return;
  }

  if (pdfPath.startsWith('http')) {
    print('PDF direct URL: $pdfPath');
    Get.to(() => PDFViewer(pdfUrl: pdfPath));
    return;
  }

  // Try to detect if it's a real Flutter local asset
  try {
    await rootBundle.load(pdfPath);
    // It's a local Flutter asset
    print('PDF is local Flutter asset: $pdfPath');
    Get.to(
      () => Scaffold(
        appBar: AppBar(
          title: const Text('Guide PDF'),
          backgroundColor: AppColors.primaryColor,
          foregroundColor: Colors.white,
        ),
        body: SfPdfViewer.asset(pdfPath),
      ),
    );
    return;
  } catch (_) {
    // Not a local asset → it's a backend file
  }

  final String url = '${BaseUrlConfig.getBaseUrl}/$pdfPath';
  print('PDF backend URL: $url');
  Get.to(() => PDFViewer(pdfUrl: url));
}

Future<void> _downloadPdf(BuildContext context, String? pdfPath) async {
  print('Downloading PDF: $pdfPath');
  if (pdfPath == null || pdfPath.isEmpty) {
    _showPdfNotFound(context);
    return;
  }

  try {
    final String fileName = pdfPath.split('/').last;
    final tempDir = await getTemporaryDirectory();
    final tempFilePath = '${tempDir.path}/$fileName';

    Uint8List? bytes;

    if (pdfPath.startsWith('http')) {
      print('Download PDF direct URL: $pdfPath');
      final response = await http.get(Uri.parse(pdfPath));
      if (response.statusCode == 200) {
        bytes = response.bodyBytes;
      } else {
        throw Exception('Failed to download PDF: ${response.statusCode}');
      }
    } else {
      // Try local Flutter asset first
      try {
        final byteData = await rootBundle.load(pdfPath);
        bytes = byteData.buffer.asUint8List();
        print('Downloaded PDF from local asset: $pdfPath');
      } catch (_) {
        // Backend file
        final String url = '${BaseUrlConfig.getBaseUrl}/$pdfPath';
        print('Download PDF backend URL: $url');
        final response = await http.get(Uri.parse(url));
        if (response.statusCode == 200) {
          bytes = response.bodyBytes;
        } else {
          throw Exception('Failed to download PDF: ${response.statusCode}');
        }
      }
    }

    final file = File(tempFilePath);
    await file.writeAsBytes(bytes);

    final String? outputDir = await FilePicker.getDirectoryPath();
    if (outputDir != null) {
      final savePath = '$outputDir/$fileName';
      await File(tempFilePath).copy(savePath);
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('PDF téléchargé : $savePath')));
      }
    }
  } catch (e) {
    print('Error downloading PDF: $e');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Échec du téléchargement du PDF')),
      );
    }
  }
}

Widget _buildLocationCard(BuildContext context, String localisation) {
  return GestureDetector(
    onTap: () {
      final loc = localisation;
      if (loc.isEmpty) return;
      final parts = loc.split(',');
      if (parts.length == 2) {
        final lat = double.tryParse(parts[0].trim());
        final lng = double.tryParse(parts[1].trim());
        if (lat != null && lng != null) {
          Get.to(() => ViewLocationScreen(latitude: lat, longitude: lng));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Coordonnées invalides')),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Format de localisation invalide')),
        );
      }
    },
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderGrey),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.map_rounded,
              color: AppColors.primaryColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Localisation',
                  style: AppTextStyles.detailProjectStyle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.grey800,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_rounded,
                      color: AppColors.primaryColor,
                      size: 12,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        localisation,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.detailProjectStyle.copyWith(
                          fontSize: 12,
                          color: AppColors.grey700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            height: 40,
            width: 40,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.arrow_forward_ios_rounded,
              color: AppColors.primaryColor,
              size: 16,
            ),
          ),
        ],
      ),
    ),
  );
}

void _showPdfNotFound(BuildContext context) {
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('PDF introuvable')));
}
