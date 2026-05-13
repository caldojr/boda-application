import 'report_file_saver_stub.dart'
    if (dart.library.io) 'report_file_saver_io.dart' as saver;

Future<String?> saveTextFile({
  required String suggestedFileName,
  required String content,
}) {
  return saver.saveTextFile(
    suggestedFileName: suggestedFileName,
    content: content,
  );
}
