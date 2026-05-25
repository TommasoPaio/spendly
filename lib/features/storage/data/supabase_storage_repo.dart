import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:spendly/features/storage/domain/storage_repo.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseStorageRepo implements StorageRepo {
  final SupabaseStorageClient storage = Supabase.instance.client.storage;

  //mobile platform
  @override
  Future<String?> uploadProfileImageMobile(String path, String fileName) {
    return _uploadFile(path, fileName, 'images');
  }

  //web platform
  @override
  Future<String?> uploadProfileImageWeb(
    Uint8List fileBytes,
    String fileName,
  ) async {
    return _uploadFileBytes(fileBytes, fileName, 'images');
  }

  /*

      HELPER METHODS - to upload files to storage

   */

  //mobile platforms (file)
  Future<String?> _uploadFile(
    String path,
    String fileName,
    String folder,
  ) async {
    try {
      final file = File(path);

      final response = await storage.from(folder).upload(fileName, file);

      if (response.isNotEmpty) {
        return storage.from(folder).getPublicUrl(fileName);
      }
      return null;
    } catch (e) {
      debugPrint("Errore durante l'upload del file: $e");
      return null;
    }
  }

  // wep platforms (bytes)
  Future<String?> _uploadFileBytes(
    Uint8List fileBytes,
    String fileName,
    String folder,
  ) async {
    try {
      final response = await storage
          .from(folder)
          .updateBinary(fileName, fileBytes);

      if (response.isNotEmpty) {
        return storage.from(folder).getPublicUrl(fileName);
      }

      return null;
    } catch (e) {
      debugPrint("Errore durante l'upload del file: $e");
      return null;
    }
  }
}
