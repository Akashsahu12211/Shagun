import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shagun/core/network/api_client.dart';

Future<String?> chooseAndUploadPhoto(ApiClient api) async {
  final image = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, maxHeight: 1200, imageQuality: 80);
  if (image == null) return null;
  final bytes = await image.readAsBytes();
  if (bytes.length > 3 * 1024 * 1024) throw const FormatException('Photo must be 3 MB or smaller.');
  final form = FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: image.name)});
  final response = await api.dio.post('/uploads', data: form);
  return response.data['url'] as String;
}
