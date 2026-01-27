import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseStorageService {
  static final SupabaseStorageService _instance =
      SupabaseStorageService._internal();
  factory SupabaseStorageService() => _instance;

  SupabaseStorageService._internal() {
    _initializeSupabase();
  }

  late final SupabaseClient _supabase;

  void _initializeSupabase() {
    _supabase = Supabase.instance.client;
  }

  Future<File> downloadFile({
    required String bucketName,
    required String fileName,
    String? localPath,
    bool forceRefresh = true,
  }) async {
    try {
      debugPrint('⬇Downloading $fileName from $bucketName...');

      final tempDir = await getTemporaryDirectory();
      final filePath = localPath ?? '${tempDir.path}/$fileName';
      final file = File(filePath);

      if (!forceRefresh && await file.exists()) {
        final lastModified = await file.lastModified();
        final oneDayAgo = DateTime.now().subtract(const Duration(days: 1));

        if (lastModified.isAfter(oneDayAgo)) {
          debugPrint('Using cached file: $fileName');
          return file;
        }
      }

      final response = await _supabase.storage
          .from(bucketName)
          .download(fileName)
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () {
              throw TimeoutException('Download timed out for $fileName');
            },
          );

      await file.writeAsBytes(response);
      debugPrint('File downloaded: $fileName (${response.length} bytes)');

      return file;
    } on SocketException catch (e) {
      debugPrint('Network error downloading $fileName: $e');
      throw Exception('No internet connection. Please check your network.');
    } on TimeoutException catch (e) {
      debugPrint('Timeout downloading $fileName: $e');
      throw Exception('Connection timed out. Please try again.');
    } on StorageException catch (e) {
      debugPrint('Supabase storage error downloading $fileName: $e');
      throw Exception('Failed to download from storage: ${e.message}');
    } catch (e) {
      debugPrint('Error downloading $fileName: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> downloadJsonParams({
    required String bucketName,
    required String fileName,
    bool forceRefresh = true,
  }) async {
    try {
      final file = await downloadFile(
        bucketName: bucketName,
        fileName: fileName,
        forceRefresh: forceRefresh,
      );

      final content = await file.readAsString();
      return jsonDecode(content);
    } on SocketException catch (e) {
      debugPrint('Network error downloading JSON params: $e');
      throw Exception('No internet connection. Please check your network.');
    } catch (e) {
      debugPrint('Error downloading JSON params: $e');
      rethrow;
    }
  }

  Future<String> downloadTrainingImage({
    required String bucketName,
    required String fileName,
    bool forceRefresh = true,
  }) async {
    try {
      final file = await downloadFile(
        bucketName: bucketName,
        fileName: fileName,
        forceRefresh: forceRefresh,
      );
      return file.path;
    } on SocketException catch (e) {
      debugPrint('Network error downloading training image: $e');
      throw Exception('No internet connection. Please check your network.');
    } catch (e) {
      debugPrint('Error downloading training image: $e');
      rethrow;
    }
  }

  /// Deletes all cached model files for a specific bucket/sensor
  Future<void> clearCachedFiles(String bucketName) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final files = [
        '${bucketName}_anomaly_detector.tflite',
        '${bucketName}_params.json',
        '${bucketName}_training_history.png',
        'params.json', // Also try generic names
      ];

      for (final fileName in files) {
        final file = File('${tempDir.path}/$fileName');
        if (await file.exists()) {
          await file.delete();
          debugPrint('🗑️ Deleted cached file: $fileName');
        }
      }
    } catch (e) {
      debugPrint('Error clearing cached files for $bucketName: $e');
    }
  }

  /// Clears all cached models and params for all sensors
  Future<void> clearAllCachedModels() async {
    try {
      final tempDir = await getTemporaryDirectory();
      final dir = Directory(tempDir.path);

      await for (final entity in dir.list()) {
        if (entity is File) {
          final name = entity.path.split('/').last;
          if (name.endsWith('.tflite') ||
              name.endsWith('_params.json') ||
              name.endsWith('_training_history.png')) {
            await entity.delete();
            debugPrint('🗑️ Deleted: $name');
          }
        }
      }
      debugPrint('✅ All cached models cleared');
    } catch (e) {
      debugPrint('Error clearing all cached models: $e');
    }
  }

  Future<void> refreshAllModels() async {
    debugPrint('Refreshing all models from Supabase...');
    await clearAllCachedModels();
  }

  String getFileUrl({required String bucketName, required String fileName}) {
    return _supabase.storage.from(bucketName).getPublicUrl(fileName);
  }
}
