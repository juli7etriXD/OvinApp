import 'dart:io';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';

class FeedbackService {
  static const String _cloudName = String.fromEnvironment(
    'CLOUDINARY_CLOUD_NAME',
  );
  static const String _uploadPreset = String.fromEnvironment(
    'CLOUDINARY_UPLOAD_PRESET',
  );

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static Future<void> submitFeedback({
    required String comment,
    File? image,
    bool educationalUseConsent = false,
  }) async {
    String? imageUrl;
    if (image != null) {
      imageUrl = await _uploadImage(image);
    }

    await _firestore.collection('feedback').add({
      'comment': comment.trim(),
      'imageUrl': imageUrl,
      'educationalUseConsent': educationalUseConsent,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<String> _uploadImage(File image) async {
    if (_cloudName.isEmpty || _uploadPreset.isEmpty) {
      throw Exception('Configuracion de Cloudinary no encontrada.');
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = _uploadPreset
      ..files.add(await http.MultipartFile.fromPath('file', image.path));

    final streamedResponse = await request.send().timeout(
      const Duration(seconds: 20),
    );

    final body = await streamedResponse.stream.bytesToString();

    if (streamedResponse.statusCode == 413) {
      throw Exception(
        'La imagen es demasiado grande. Por favor, selecciona una imagen más pequeña.',
      );
    } else if (streamedResponse.statusCode != 200) {
      throw Exception('No se pudo enviar tu aporte, intentá más tarde');
    }

    final data = jsonDecode(body) as Map<String, dynamic>;
    final secureUrl = data['secure_url'] as String?;
    if (secureUrl == null || secureUrl.isEmpty) {
      throw Exception('Cloudinary no devolvio una URL valida.');
    }

    return secureUrl;
  }
}
