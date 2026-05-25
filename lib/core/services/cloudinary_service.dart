import 'package:flutter/foundation.dart';
import 'package:cloudinary_public/cloudinary_public.dart';

class CloudinaryService {
  final cloudinary = CloudinaryPublic(
    'dhkqhtcax',
    'curriculum_preset',
    cache: false,
  );

  Future<String?> uploadFile(
    String filePath, {
    String resourceType = 'auto',
  }) async {
    try {
      CloudinaryResponse response = await cloudinary.uploadFile(
        CloudinaryFile.fromFile(
          filePath,
          resourceType: _getResourceType(resourceType),
        ),
      );

      return response.secureUrl;
    } catch (e) {
      debugPrint('Upload Error: $e');
      return null;
    }
  }

  Future<String?> uploadPDF(String filePath) async {
    return await uploadFile(filePath, resourceType: 'raw');
  }

  Future<String?> uploadImage(String filePath) async {
    return await uploadFile(filePath, resourceType: 'image');
  }

  CloudinaryResourceType _getResourceType(String type) {
    switch (type.toLowerCase()) {
      case 'pdf':
      case 'docx':
      case 'ppt':
      case 'zip':
        return CloudinaryResourceType.Raw;
      case 'png':
      case 'jpg':
      case 'jpeg':
        return CloudinaryResourceType.Image;
      default:
        return CloudinaryResourceType.Auto;
    }
  }

  String getFileTypeFromPath(String filePath) {
    final extension = filePath.toLowerCase().split('.').last;
    switch (extension) {
      case 'pdf':
        return 'pdf';
      case 'docx':
        return 'docx';
      case 'ppt':
        return 'ppt';
      case 'zip':
        return 'zip';
      case 'png':
        return 'png';
      case 'jpg':
      case 'jpeg':
        return 'jpg';
      default:
        return extension;
    }
  }
}
