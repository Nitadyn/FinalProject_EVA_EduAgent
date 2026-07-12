import 'file_saver_stub.dart'
    if (dart.library.html) 'file_saver_web.dart'
    if (dart.library.io) 'file_saver_mobile.dart';

Future<void> saveSummaryFile(String text, String filename) async {
  await saveTextFile(text, filename);
}
