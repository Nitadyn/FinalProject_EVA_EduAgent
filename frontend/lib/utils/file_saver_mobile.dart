import 'dart:io';
import 'package:file_picker/file_picker.dart';

Future<void> saveTextFile(String text, String filename) async {
  final String? outputPath = await FilePicker.platform.saveFile(
    dialogTitle: 'Pilih lokasi untuk menyimpan ringkasan:',
    fileName: filename,
  );

  if (outputPath != null) {
    final file = File(outputPath);
    await file.writeAsString(text);
  }
}
