import 'package:cached_network_image/cached_network_image.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:flutter_advanced_avatar/flutter_advanced_avatar.dart';

import '../../config/config.dart';
import '../../features/login/data/models/user.dart';

class UserListWidget extends StatelessWidget {
  final List<User?> userList;
  final Function onTap;
  final bool hasAddButton;
  final bool isCard;

  const UserListWidget({
    required this.userList,
    required this.onTap,
    this.hasAddButton = true,
    this.isCard = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8, left: 8, bottom: 5),
        child: Row(
          children: [
            if (hasAddButton) ...[
              _buildInviteButton(),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (int i = 0; i < userList.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 5.0),
                        child: SizedBox(
                          height: 40,
                          width: 40,
                          child: userList[i]?.image?.path != null
                              ? CachedNetworkImage(
                                  imageBuilder: (context, imageProvider) =>
                                      CircleAvatar(
                                    radius: 50,
                                    backgroundImage: imageProvider,
                                  ),
                                  fit: BoxFit.cover,
                                  imageUrl:
                                      '${BaseUrlConfig.getBaseUrl}/${userList[i]?.image?.path ?? ''}',
                                  placeholder: (context, url) =>
                                      const CircularProgressIndicator(
                                    strokeWidth: 1,
                                  ),
                                  errorWidget: (context, url, error) =>
                                      const Icon(Icons.error),
                                )
                              : AdvancedAvatar(
                                  style: TextStyle(fontSize: isCard ? 10 : 15),
                                  statusSize: isCard ? 10 : 15,
                                  size: isCard ? 20 : 40,
                                  name:
                                      '${userList[i]?.firstname} ${userList[i]?.lastname}',
                                  decoration: const BoxDecoration(
                                    color: AppColors.primaryColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildInviteButton() => InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () => onTap(),
        child: Container(
          height: isCard ? 32 : 40,
          padding: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: AppColors.primaryColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DottedBorder(
                borderType: BorderType.Circle,
                padding: const EdgeInsets.all(7),
                color: AppColors.primaryColor,
                child: const Center(
                  child: Icon(
                    Icons.add_rounded,
                    size: 18,
                    color: AppColors.primaryColor,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Inviter',
                style: AppTextStyles.cardStyle.copyWith(
                  color: AppColors.primaryColor,
                  fontSize: isCard ? 10 : 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      );
}
