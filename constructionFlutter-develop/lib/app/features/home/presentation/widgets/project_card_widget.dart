import 'package:flutter/material.dart';

import '../../../../config/config.dart';
import '../../../../core/widgets/custom_avatar_widget.dart';
import '../../../../core/widgets/custom_avatars_list.dart';
import '../../../../core/widgets/detail_project_widget.dart';
import '../../../../core/widgets/reserve_count_widget.dart';
import '../../data/models/project.dart';

class ProjectCardWidget extends StatelessWidget {
  final ProjectModel project;

  const ProjectCardWidget({
    required this.project,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22.0),
          border: Border.all(color: AppColors.borderGrey),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 22,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DetailsProjectWidget(
              projectModel: project,

            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: _buildReserveWidget(),
            ),
          ],
        ),
      );

  Widget _buildReserveWidget() => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ReserveCountWidget(countOfReserve: project.countofReserve ?? 0),
          _buildAvatarStack(),
        ],
      );

  Widget _buildAvatarStack() {
    final avatars = project.userProjects?.where((role) => role.user != null).map((role) {
          final user = role.user;

          return CustomAvatar(
            firstname: user?.firstname,
            lastname: user?.lastname,
            path: user?.image?.path,
            radius: 10,
          );
        }).toList() ??
        [];

    return AvatarRow(avatars: avatars);
  }
}
