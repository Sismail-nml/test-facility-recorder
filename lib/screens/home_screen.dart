import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/supabase_service.dart';
import 'new_recording_wizard.dart';
import 'recording_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Test Facility Recordings'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: SupabaseService.watchRecordings(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final recordings = snapshot.data ?? [];
          if (recordings.isEmpty) return const _EmptyState();
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: recordings.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) => _RecordingCard(
              recording: recordings[i],
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      RecordingDetailScreen(recording: recordings[i]),
                ),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const NewRecordingWizard()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('New Recording'),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.mic_none, size: 80, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            'No recordings yet',
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tap the button below to start a new recording',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _RecordingCard extends StatelessWidget {
  final Map<String, dynamic> recording;
  final VoidCallback onTap;

  const _RecordingCard({required this.recording, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final date = DateTime.parse(recording['recorded_at'] as String);
    final metadata =
        Map<String, dynamic>.from(recording['metadata'] as Map? ?? {});

    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child:
              Icon(Icons.mic, color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(
          recording['rig_name'] as String? ?? 'Unknown Rig',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(DateFormat('dd MMM yyyy, HH:mm').format(date)),
            if ((recording['operator_name'] as String?)?.isNotEmpty == true)
              Text(
                'By: ${recording['operator_name']}',
                style: const TextStyle(fontSize: 12),
              ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${metadata.length}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const Text('fields',
                style: TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
        isThreeLine: true,
      ),
    );
  }
}
