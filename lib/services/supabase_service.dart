import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class SupabaseService {
  static final _db = Supabase.instance.client;
  static const _table = 'Recordings';
  static const _bucket = 'audio-recordings';

  /// Live stream of all recordings, newest first.
  static Stream<List<Map<String, dynamic>>> watchRecordings() {
    return _db
        .from(_table)
        .stream(primaryKey: ['id'])
        .order('recorded_at', ascending: false);
  }

  /// Insert a new recording row and upload audio if present.
  static Future<void> saveRecording({
    required String rigName,
    required String operatorName,
    required String? audioPath,
    required Map<String, String> metadata,
  }) async {
    String? audioUrl;
    if (audioPath != null) {
      audioUrl = await _uploadAudio(audioPath);
    }

    await _db.from(_table).insert({
      'rig_name': rigName,
      'operator_name': operatorName,
      'recorded_at': DateTime.now().toIso8601String(),
      'audio_url': audioUrl,
      'metadata': metadata,
      'sync': true,
    });
  }

  /// Upload audio file/blob to Supabase Storage and return the public URL.
  static Future<String?> _uploadAudio(String path) async {
    final fileName = '${const Uuid().v4()}.m4a';
    try {
      if (kIsWeb || path.startsWith('blob:')) {
        final response = await http.get(Uri.parse(path));
        await _db.storage.from(_bucket).uploadBinary(
              fileName,
              response.bodyBytes,
              fileOptions: const FileOptions(contentType: 'audio/m4a'),
            );
      } else {
        await _db.storage.from(_bucket).upload(
              fileName,
              File(path),
              fileOptions: const FileOptions(contentType: 'audio/m4a'),
            );
      }
      return _db.storage.from(_bucket).getPublicUrl(fileName);
    } catch (e) {
      // Return null if upload fails — recording is still saved without audio
      return null;
    }
  }

  /// Delete a recording row and its audio file from storage.
  static Future<void> deleteRecording(String id, String? audioUrl) async {
    if (audioUrl != null) {
      final fileName = Uri.parse(audioUrl).pathSegments.last;
      await _db.storage.from(_bucket).remove([fileName]);
    }
    await _db.from(_table).delete().eq('id', id);
  }
}
