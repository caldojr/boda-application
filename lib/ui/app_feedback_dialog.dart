import 'package:flutter/material.dart';

enum FeedbackDialogType { success, error, info }

Future<void> showAppFeedbackDialog({
  required BuildContext context,
  required String title,
  required String message,
  FeedbackDialogType type = FeedbackDialogType.info,
}) {
  final dialogColor = switch (type) {
    FeedbackDialogType.success => const Color(0xFF2F9E6D),
    FeedbackDialogType.error => const Color(0xFFD95C5C),
    FeedbackDialogType.info => const Color(0xFF4DA8DA),
  };

  final dialogIcon = switch (type) {
    FeedbackDialogType.success => Icons.check_circle_outline,
    FeedbackDialogType.error => Icons.error_outline,
    FeedbackDialogType.info => Icons.info_outline,
  };

  return showDialog<void>(
    context: context,
    builder: (context) {
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        backgroundColor: Colors.white,
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
        contentPadding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: dialogColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                dialogIcon,
                color: dialogColor,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF24516A),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          message,
          style: const TextStyle(
            color: Color(0xFF5C8EAD),
            height: 1.5,
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            style: FilledButton.styleFrom(
              backgroundColor: dialogColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text('OK'),
          ),
        ],
      );
    },
  );
}
