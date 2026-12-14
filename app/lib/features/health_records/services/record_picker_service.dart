import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../models/health_record_models.dart';

class PickedRecordFile {
  const PickedRecordFile({
    required this.fileName,
    required this.sourceType,
    required this.isMockFallback,
  });

  final String fileName;
  final UploadSourceType sourceType;
  final bool isMockFallback;
}

class RecordPickerService {
  const RecordPickerService();

  Future<PickedRecordFile?> pickFile(UploadSourceType sourceType) async {
    switch (sourceType) {
      case UploadSourceType.pdfOrFile:
        return _pickDocument();
      case UploadSourceType.scanPaper:
        return _pickImage(ImageSource.camera, UploadSourceType.scanPaper);
      case UploadSourceType.photoGallery:
        return _pickImage(ImageSource.gallery, UploadSourceType.photoGallery);
      case UploadSourceType.regionalSync:
        return const PickedRecordFile(
          fileName: 'regional_fhir_bundle.json',
          sourceType: UploadSourceType.regionalSync,
          isMockFallback: true,
        );
      case UploadSourceType.videoLabCapture:
        return const PickedRecordFile(
          fileName: 'visual_lab_capture.png',
          sourceType: UploadSourceType.videoLabCapture,
          isMockFallback: true,
        );
    }
  }

  Future<PickedRecordFile> _pickDocument() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'json'],
      );
      if (files.isNotEmpty) {
        return PickedRecordFile(
          fileName: files.first.name,
          sourceType: UploadSourceType.pdfOrFile,
          isMockFallback: false,
        );
      }
    } catch (e) {
      debugPrint('FilePicker fallback used: $e');
    }
    return const PickedRecordFile(
      fileName: 'metabolic_lipid_panel_2026.pdf',
      sourceType: UploadSourceType.pdfOrFile,
      isMockFallback: true,
    );
  }

  Future<PickedRecordFile> _pickImage(
    ImageSource source,
    UploadSourceType sourceType,
  ) async {
    try {
      final picker = ImagePicker();
      final xFile = await picker.pickImage(source: source);
      if (xFile != null) {
        return PickedRecordFile(
          fileName: xFile.name,
          sourceType: sourceType,
          isMockFallback: false,
        );
      }
    } catch (e) {
      debugPrint('ImagePicker fallback used: $e');
    }
    return PickedRecordFile(
      fileName: source == ImageSource.camera
          ? 'scanned_lab_report.jpg'
          : 'gallery_prescription.jpg',
      sourceType: sourceType,
      isMockFallback: true,
    );
  }
}

final recordPickerServiceProvider = Provider<RecordPickerService>(
  (ref) => const RecordPickerService(),
);
