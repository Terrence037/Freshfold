import 'dart:convert';

import 'package:http/http.dart' as http;

import 'config.dart';

/// Uploads a photo to Cloudinary with an unsigned preset and returns its
/// https link. No API secret is needed in the app.
Future<String> uploadImage(String path) async {
  if (!cloudinaryConfigured) {
    throw StateError('Cloudinary is not set up yet. Fill in lib/config.dart.');
  }
  final uri = Uri.parse(
    'https://api.cloudinary.com/v1_1/$cloudinaryCloudName/image/upload',
  );
  final request = http.MultipartRequest('POST', uri)
    ..fields['upload_preset'] = cloudinaryUploadPreset
    ..files.add(await http.MultipartFile.fromPath('file', path));
  final response = await http.Response.fromStream(await request.send());
  if (response.statusCode != 200) {
    throw StateError('Upload failed (${response.statusCode}).');
  }
  final data = jsonDecode(response.body) as Map<String, dynamic>;
  return data['secure_url'] as String;
}
