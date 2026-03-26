import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/audio_service.dart';
import '../services/supabase_service.dart';

class RecordingDetailScreen extends StatefulWidget {
  final Map<String, dynamic> recording;
  const RecordingDetailScreen({super.key, required this.recording});

  @override
  State<RecordingDetailScreen> createState() =>
      _RecordingDetailScreenState();
}

class _RecordingDetailScreenState extends State<RecordingDetailScreen> {
  final _audioService = AudioService();
  bool _isPlaying = false;

  @override
  void dispose() {
    _audioService.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    final url = widget.recording['audio_url'] as String?;
    if (url == null) return;
    if (_isPlaying) {
      await _audioService.stopPlayback();
    } else {
      await _audioService.play(url);
    }
    setState(() => _isPlaying = !_isPlaying);
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Recording'),
        content: const Text(
            'Are you sure? This will permanently delete the recording and its audio file.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await SupabaseService.deleteRecording(
        widget.recording['id'] as String,
        widget.recording['audio_url'] as String?,
      );
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rec = widget.recording;
    final date = DateTime.parse(rec['recorded_at'] as String);
    final metadata =
        Map<String, dynamic>.from(rec['metadata'] as Map? ?? {});
    final hasAudio = rec['audio_url'] != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(rec['rig_name'] as String? ?? 'Recording'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _confirmDelete,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete recording',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header card ──────────────────────────────────────────────
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor:
                          Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(Icons.precision_manufacturing,
                          color: Theme.of(context).colorScheme.primary,
                          size: 28),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rec['rig_name'] as String? ?? '',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('EEEE, d MMM yyyy — HH:mm')
                                .format(date),
                            style: const TextStyle(color: Colors.grey),
                          ),
                          if ((rec['operator_name'] as String?)
                                  ?.isNotEmpty ==
                              true)
                            Text(
                              'Operator: ${rec['operator_name']}',
                              style: const TextStyle(color: Colors.grey),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ── Audio player ─────────────────────────────────────────────
            Card(
              child: ListTile(
                leading: Icon(Icons.audiotrack,
                    color: Theme.of(context).colorScheme.primary),
                title: const Text('Audio Recording'),
                subtitle: Text(hasAudio
                    ? (_isPlaying ? 'Playing…' : 'Tap to play')
                    : 'No audio recorded'),
                trailing: hasAudio
                    ? IconButton(
                        onPressed: _togglePlay,
                        icon: Icon(
                            _isPlaying ? Icons.stop : Icons.play_arrow),
                        color: Theme.of(context).colorScheme.primary,
                      )
                    : const Icon(Icons.mic_off, color: Colors.grey),
              ),
            ),

            const SizedBox(height: 12),

            // ── Metadata ─────────────────────────────────────────────────
            if (metadata.isNotEmpty) ...[
              Text(
                'Metadata',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: metadata.entries
                        .map(
                          (e) => Padding(
                            padding:
                                const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 160,
                                  child: Text(e.key,
                                      style: const TextStyle(
                                          color: Colors.grey)),
                                ),
                                Expanded(
                                  child: Text(
                                    e.value.toString(),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ] else
              const Card(
                child: ListTile(
                  leading:
                      Icon(Icons.info_outline, color: Colors.grey),
                  title: Text('No metadata entered',
                      style: TextStyle(color: Colors.grey)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
