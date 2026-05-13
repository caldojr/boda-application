import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';

Future<String?> saveTextFile({
  required String suggestedFileName,
  required String content,
}) async {
  final selectedPath = await FilePicker.platform.saveFile(
    dialogTitle: 'Save report file',
    fileName: suggestedFileName,
    type: FileType.custom,
    allowedExtensions: const ['csv'],
  );

  if (selectedPath == null) {
    return null;
  }

  final outputPath = selectedPath.toLowerCase().endsWith('.csv')
      ? selectedPath
      : '$selectedPath.csv';
  final file = File(outputPath);
  await file.writeAsString(content, encoding: utf8);
  return outputPath;
}
