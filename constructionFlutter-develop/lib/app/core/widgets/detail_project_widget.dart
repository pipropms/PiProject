import 'package:constructionflutter/app/config/app_text_styles.dart';
import 'package:constructionflutter/app/core/helpers/helpers.dart';
import 'package:constructionflutter/app/features/home/data/models/project.dart';
import 'package:constructionflutter/app/features/lots/data/models/lot_model.dart';
import 'package:flutter/material.dart';

import '../../config/app_colors.dart';
import '../../config/app_raduis.dart';

class DetailsProjectWidget extends StatelessWidget {
  final ProjectModel? projectModel;
  final LotModel? lotModel;
  const DetailsProjectWidget({
    this.projectModel,
    this.lotModel,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
          listTileTheme: ListTileTheme.of(context).copyWith(
            dense: true,
            minVerticalPadding: 0,
            iconColor: AppColors.greyColor400,
          ),
        ),
        child: Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: AppColors.borderGrey),
          ),
          clipBehavior: Clip.antiAlias,
          margin: EdgeInsets.zero,
          child: ExpansionTile(
            leading: Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.info_outline_rounded,
                color: AppColors.primaryColor,
                size: 20,
              ),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    'Aperçu',
                    style: AppTextStyles.cardStyle.copyWith(
                      color: AppColors.ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
            subtitle: Text(
              'Informations principales du chantier',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.cardStyle.copyWith(
                color: AppColors.grey700,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
            collapsedBackgroundColor: Colors.white,
            backgroundColor: Colors.white,
            childrenPadding: EdgeInsets.zero,
            tilePadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 8,
            ),
            iconColor: AppColors.greyColor400,
            collapsedIconColor: AppColors.greyColor400,
            children: <Widget>[
              Container(
                width: MediaQuery.of(context).size.width,
                decoration: const BoxDecoration(
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppBorderRadius.medium),
                  ),
                  color: Colors.white,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    _buildData(
                      'Nom :',
                      lotModel?.name ?? projectModel?.name ?? '',
                      MediaQuery.of(context).size.width,
                    ),
                    _buildData(
                      'Description :',
                      lotModel?.description ?? projectModel?.description ?? '',
                      MediaQuery.of(context).size.width,
                    ),
                    _buildData(
                      'Cout estimatif :',
                      '${Helper.formatWithPeriods((lotModel?.budget ?? projectModel?.budget).toString())} TND',
                      MediaQuery.of(context).size.width,
                    ),
                    _buildData(
                      'Localisation :',
                      lotModel?.localisation ??
                          projectModel?.localisation ??
                          '',
                      MediaQuery.of(context).size.width,
                      hasUnderLine: true,
                    ),
                    _buildData(
                      'Delais previsionnel :',
                      '${lotModel?.delai ?? projectModel?.delai}  ${lotModel?.delaiUnity ?? projectModel?.delaiUnity}s',
                      MediaQuery.of(context).size.width,
                    ),
                    _cardStartDate(
                      lotModel?.startDate ?? projectModel?.startDate,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildData(
    String title,
    String description,
    double width, {
    bool hasUnderLine = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12.0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16.0, right: 16.0),
          child: Text(
            title,
            style: AppTextStyles.detailProjectStyle.copyWith(
              fontSize: 12,
              color: AppColors.grey700,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(left: 16.0, right: 16.0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.detailProjectStyle.copyWith(
                    fontSize: 12,
                    color: AppColors.grey700,
                    fontWeight: FontWeight.w500,
                    decoration: hasUnderLine ? TextDecoration.underline : null,
                  ),
                ),
              ),
              if (hasUnderLine) ...[
                const SizedBox(width: 10),
                InkWell(
                  onTap: () => Helper.openGoogleMap(
                    lotModel?.latitude ?? projectModel?.latitude,
                    lotModel?.longitude ?? projectModel?.longitude,
                  ),
                  child: const Icon(
                    Icons.open_in_new_rounded,
                    color: AppColors.primaryColor,
                    size: 18,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  Widget _cardStartDate(String? title) => Padding(
    padding: const EdgeInsets.only(bottom: 14.0, left: 16.0),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppBorderRadius.large),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Date debut :',
            style: AppTextStyles.detailProjectStyle.copyWith(
              fontSize: 10,
              color: AppColors.primaryColor,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            (title != null && title.isNotEmpty)
                ? Helper.formatDate(DateTime.parse(title))
                : '',
            style: AppTextStyles.detailProjectStyle.copyWith(
              fontSize: 10,
              color: AppColors.grey700,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    ),
  );
}
