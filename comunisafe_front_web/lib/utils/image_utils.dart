import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class ImageUtils {
  /// Compresses the image at [filePath] to make sure it is under 150KB.
  /// Returns the path of the compressed image file.
  static Future<String> compressImage(String filePath) async {
    try {
      final file = File(filePath);
      final int originalLength = await file.length();
      
      // If it is already under 150KB, return the same file
      if (originalLength <= 150 * 1024) {
        debugPrint('Imagen ya está bajo el límite de 150KB: ${originalLength / 1024} KB');
        return filePath;
      }
      
      debugPrint('Comprimiendo imagen de ${originalLength / 1024} KB...');
      final bytes = await file.readAsBytes();
      
      // Run decoding in compute or directly (pure Dart decoding)
      img.Image? image = img.decodeImage(bytes);
      if (image == null) {
        debugPrint('No se pudo decodificar la imagen para compresión.');
        return filePath;
      }
      
      // Step 1: Resize if the image is too large (max 1024 width/height)
      int maxDimension = 1024;
      if (image.width > maxDimension || image.height > maxDimension) {
        if (image.width > image.height) {
          image = img.copyResize(image, width: maxDimension);
        } else {
          image = img.copyResize(image, height: maxDimension);
        }
      }
      
      // Step 2: Compress iteratively by reducing quality
      int quality = 80;
      List<int> compressedBytes = img.encodeJpg(image, quality: quality);
      
      while (compressedBytes.length > 150 * 1024 && quality > 10) {
        quality -= 10;
        compressedBytes = img.encodeJpg(image, quality: quality);
        debugPrint('Intentando calidad JPEG = $quality, tamaño = ${compressedBytes.length / 1024} KB');
      }
      
      // Step 3: If still over 150KB, aggressively resize dimensions further
      int scalePercent = 80;
      while (compressedBytes.length > 150 * 1024 && scalePercent > 30) {
        final int targetWidth = (image.width * (scalePercent / 100)).round();
        final int targetHeight = (image.height * (scalePercent / 100)).round();
        final resizedImage = img.copyResize(image, width: targetWidth, height: targetHeight);
        
        compressedBytes = img.encodeJpg(resizedImage, quality: 20); // Keep low quality
        debugPrint('Dimensiones reducidas al $scalePercent%, tamaño = ${compressedBytes.length / 1024} KB');
        scalePercent -= 15;
      }
      
      // Save compressed bytes to a temporary file
      final tempDir = await getTemporaryDirectory();
      final tempPath = '${tempDir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final compressedFile = File(tempPath);
      await compressedFile.writeAsBytes(compressedBytes);
      
      debugPrint('Compresión finalizada. Tamaño final: ${compressedBytes.length / 1024} KB');
      return tempPath;
    } catch (e) {
      debugPrint('Error durante la compresión de imagen: $e');
      return filePath; // Fallback to original if anything fails
    }
  }
}
