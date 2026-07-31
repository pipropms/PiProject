import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../../config/app_colors.dart';
import '../../../../../core/widgets/custom_appbar.dart';
import '../../../../../core/widgets/custom_avatar_widget.dart';
import '../../../../login/data/models/user.dart';
import '../../manager/controllers/rapport_event_controller.dart';

class SelectUsersListControlRapport extends StatelessWidget {
  const SelectUsersListControlRapport({super.key});

  @override
  Widget build(BuildContext context) {
    final scaffoldKey = GlobalKey<ScaffoldState>();
    final controller = Get.find<RapportEventController>();
    final participants =
        controller.usersList?.whereType<User>().toList() ?? <User>[];

    return SafeArea(
      child: Scaffold(
        key: scaffoldKey,
        appBar: CustomAppBar(
          scaffoldKey: scaffoldKey,
          title: 'Statut des participants',
        ),
        backgroundColor: AppColors.constructionGrey,
        body: participants.isEmpty
            ? const Center(child: Text('Aucun participant'))
            : Obx(
                () => ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: participants.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final participant = participants[index];
                    final participantId = participant.id;
                    final statusEntry = controller.usersDataList.firstWhereOrNull(
                      (entry) => entry['id'] == participantId,
                    );
                    final status = statusEntry?['status'] == 'present'
                        ? 'present'
                        : 'absent';

                    return Card(
                      elevation: 0,
                      margin: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.borderGrey),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            CustomAvatar(
                              firstname: participant.firstname,
                              lastname: participant.lastname,
                              path: participant.image?.path,
                              radius: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                '${participant.firstname ?? ''} ${participant.lastname ?? ''}'
                                    .trim(),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: status,
                                borderRadius: BorderRadius.circular(12),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'present',
                                    child: Text('Présent'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'absent',
                                    child: Text('Absent'),
                                  ),
                                ],
                                onChanged: participantId == null
                                    ? null
                                    : (value) {
                                        if (value != null) {
                                          controller.setUserStatus(
                                            participantId,
                                            value,
                                          );
                                        }
                                      },
                              ),
                            ),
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
}
