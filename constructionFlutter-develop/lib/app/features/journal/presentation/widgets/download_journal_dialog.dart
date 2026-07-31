import 'package:flutter/material.dart';
import '../../../../config/config.dart';

class DownloadJournalDialog extends StatelessWidget {
  final VoidCallback onDownload;

  const DownloadJournalDialog({
    super.key,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Télécharger'),
      content: const Text('Voulez-vous ouvrir ce journal en PDF ?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            onDownload();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryColor,
            foregroundColor: Colors.white,
          ),
          child: const Text('Télécharger'),
        ),
      ],
    );
  }
}