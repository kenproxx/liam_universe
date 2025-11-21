import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/apod_model.dart';

class StorageService {
  static const String _imagesKey = 'saved_apod_images';

  /// Get the directory where images will be stored
  Future<Directory> _getImageDirectory() async {
    final appDir = await getApplicationDocumentsDirectory();
    final imageDir = Directory('${appDir.path}/apod_images');
    if (!await imageDir.exists()) {
      await imageDir.create(recursive: true);
    }
    return imageDir;
  }

  /// Download and save an image from URL
  Future<String?> downloadAndSaveImage(String imageUrl, String date) async {
    const maxRetries = 3;
    const timeout = Duration(seconds: 30);

    for (int attempt = 0; attempt < maxRetries; attempt++) {
      try {
        print(
          'Downloading image (attempt ${attempt + 1}/$maxRetries): $imageUrl',
        );

        final response = await http.get(Uri.parse(imageUrl)).timeout(timeout);

        print(response.statusCode);
        if (response.statusCode == 200) {
          final imageDir = await _getImageDirectory();
          final extension = imageUrl.split('.').last.split('?').first;
          final fileName = 'apod_$date.$extension';
          final filePath = '${imageDir.path}/$fileName';

          final file = File(filePath);
          await file.writeAsBytes(response.bodyBytes);

          print('Image saved successfully: $filePath');
          return filePath;
        } else {
          print('Failed to download image: ${response.statusCode}');
          if (attempt < maxRetries - 1) {
            await Future.delayed(Duration(seconds: attempt + 1));
            continue;
          }
          return null;
        }
      } catch (e) {
        print('Error downloading image (attempt ${attempt + 1}): $e');
        if (attempt < maxRetries - 1) {
          await Future.delayed(Duration(seconds: attempt + 1));
          continue;
        }
        return null;
      }
    }

    return null;
  }

  /// Save APOD metadata to SharedPreferences
  Future<bool> saveApodData(ApodModel apod, String localImagePath) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedImages = await getSavedImages();

      // Check if this date already exists
      savedImages.removeWhere((item) => item['date'] == apod.date);

      // Add new entry
      savedImages.add({
        'date': apod.date,
        'title': apod.title,
        'explanation': apod.explanation,
        'hdurl': apod.hdurl,
        'localPath': localImagePath,
        'mediaType': apod.mediaType,
      });

      // Sort by date (newest first)
      savedImages.sort((a, b) => b['date'].compareTo(a['date']));

      final jsonString = json.encode(savedImages);
      return await prefs.setString(_imagesKey, jsonString);
    } catch (e) {
      print('Error saving APOD data: $e');
      return false;
    }
  }

  /// Get all saved images metadata
  Future<List<Map<String, dynamic>>> getSavedImages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_imagesKey);

      if (jsonString != null) {
        final List<dynamic> decoded = json.decode(jsonString);
        return decoded.cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      print('Error getting saved images: $e');
      return [];
    }
  }

  /// Download and save APOD image and metadata
  Future<bool> saveApod(ApodModel apod) async {
    try {
      if (apod.mediaType != 'image') {
        print('Only images are supported');
        return false;
      }

      final localPath = await downloadAndSaveImage(apod.hdurl, apod.date);

      if (localPath != null) {
        return await saveApodData(apod, localPath);
      }
      return false;
    } catch (e) {
      print('Error saving APOD: $e');
      return false;
    }
  }

  /// Check if an image for a specific date already exists
  Future<bool> hasImageForDate(String date) async {
    final savedImages = await getSavedImages();
    return savedImages.any((item) => item['date'] == date);
  }

  /// Delete all saved images
  Future<bool> clearAllImages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final imageDir = await _getImageDirectory();

      // Delete all files in the directory
      if (await imageDir.exists()) {
        await imageDir.delete(recursive: true);
      }

      // Clear SharedPreferences
      return await prefs.remove(_imagesKey);
    } catch (e) {
      print('Error clearing images: $e');
      return false;
    }
  }
}
