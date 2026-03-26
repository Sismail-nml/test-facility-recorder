import 'package:flutter/material.dart';
import '../services/supabase_service.dart';
import '../services/audio_service.dart';

class NewRecordingWizard extends StatefulWidget {
  const NewRecordingWizard({super.key});

  @override
  State<NewRecordingWizard> createState() => _NewRecordingWizardState();
}

class _NewRecordingWizardState extends State<NewRecordingWizard> {
  int _step = 0;
  bool _isSaving = false;
  final _audioService = AudioService();

  // Step 1
  final _rigNameController = TextEditingController();
  final _operatorController = TextEditingController();

  // Step 2
  bool _isRecording = false;
  Duration _recordDuration = Duration.zero;
  String? _audioPath;

  // Step 3
  final _lubricationController = TextEditingController();
  final _elongationController = TextEditingController();
  final _sprocketController = TextEditingController();
  final List<Map<String, TextEditingController>> _customFields = [];

  @override
  void dispose() {
    _audioService.dispose();
    _rigNameController.dispose();
    _operatorController.dispose();
    _lubricationController.dispose();
    _elongationController.dispose();
    _sprocketController.dispose();
    for (final f in _customFields) {
      f['key']!.dispose();
      f['value']!.dispose();
    }
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _startRecording() async {
    final ok = await _audioService.hasPermission();
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Microphone permission denied')),
      );
      return;
    }
    await _audioService.startRecording(
      (d) => setState(() => _recordDuration = d),
    );
    setState(() {
      _isRecording = true;
      _recordDuration = Duration.zero;
      _audioPath = null;
    });
  }

  Future<void> _stopRecording() async {
    final path = await _audioService.stopRecording();
    setState(() {
      _isRecording = false;
      _audioPath = path;
    });
  }

  Map<String, String> _buildMetadata() {
    final m = <String, String>{};
    if (_lubricationController.text.isNotEmpty) {
      m['Lubrication Status'] = _lubricationController.text;
    }
    if (_elongationController.text.isNotEmpty) {
      m['Elongation (%)'] = _elongationController.text;
    }
    if (_sprocketController.text.isNotEmpty) {
      m['Sprocket Type'] = _sprocketController.text;
    }
    for (final f in _customFields) {
      final k = f['key']!.text.trim();
      if (k.isNotEmpty) m[k] = f['value']!.text.trim();
    }
    return m;
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await SupabaseService.saveRecording(
        rigName: _rigNameController.text.trim(),
        operatorName: _operatorController.text.trim(),
        audioPath: _audioPath,
        metadata: _buildMetadata(),
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('New Recording — Step ${_step + 1} of 4'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          LinearProgressIndicator(value: (_step + 1) / 4),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: [
                _buildStep1(),
                _buildStep2(),
                _buildStep3(),
                _buildStep4(),
              ][_step],
            ),
          ),
          _buildNavBar(),
        ],
      ),
    );
  }

  // ── Step 1 ────────────────────────────────────────────────────────────────

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(Icons.factory, 'Rig Information',
            'Enter details about the test rig'),
        const SizedBox(height: 24),
        TextFormField(
          controller: _rigNameController,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Rig Name *',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.precision_manufacturing),
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _operatorController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Operator Name',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.person),
          ),
        ),
      ],
    );
  }

  // ── Step 2 ────────────────────────────────────────────────────────────────

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(Icons.mic, 'Record Audio',
            'Press the button to start recording'),
        const SizedBox(height: 48),
        Center(
          child: Column(
            children: [
              GestureDetector(
                onTap: _isRecording ? _stopRecording : _startRecording,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isRecording
                        ? Colors.red
                        : Theme.of(context).colorScheme.primary,
                    boxShadow: [
                      BoxShadow(
                        color: (_isRecording
                                ? Colors.red
                                : Theme.of(context).colorScheme.primary)
                            .withOpacity(0.4),
                        blurRadius: 20,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Icon(
                    _isRecording ? Icons.stop : Icons.mic,
                    size: 50,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (_isRecording) ...[
                Text(
                  _fmt(_recordDuration),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                const Text('Recording… tap to stop',
                    style: TextStyle(color: Colors.grey)),
              ] else if (_audioPath != null) ...[
                const Icon(Icons.check_circle, color: Colors.green, size: 36),
                const SizedBox(height: 8),
                const Text('Recording saved!',
                    style: TextStyle(color: Colors.green, fontSize: 16)),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => _audioService.play(_audioPath!),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('Play back'),
                ),
                TextButton.icon(
                  onPressed: _startRecording,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Re-record'),
                ),
              ] else
                const Text('Tap the button to start recording',
                    style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      ],
    );
  }

  // ── Step 3 ────────────────────────────────────────────────────────────────

  Widget _buildStep3() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(Icons.tune, 'Metadata',
            'Enter test parameters and measurements'),
        const SizedBox(height: 24),
        const Text('Preset Fields',
            style:
                TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 12),
        TextFormField(
          controller: _lubricationController,
          decoration: const InputDecoration(
            labelText: 'Lubrication Status',
            border: OutlineInputBorder(),
            hintText: 'e.g. Good, Low, None',
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _elongationController,
          keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Elongation (%)',
            border: OutlineInputBorder(),
            suffixText: '%',
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _sprocketController,
          decoration: const InputDecoration(
            labelText: 'Sprocket Type',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 24),
        if (_customFields.isNotEmpty) ...[
          const Text('Custom Fields',
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 12),
          ..._customFields.asMap().entries.map((entry) {
            final i = entry.key;
            final f = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      controller: f['key'],
                      decoration: const InputDecoration(
                        labelText: 'Field name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: f['value'],
                      decoration: const InputDecoration(
                        labelText: 'Value',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() {
                      f['key']!.dispose();
                      f['value']!.dispose();
                      _customFields.removeAt(i);
                    }),
                    icon: const Icon(Icons.remove_circle,
                        color: Colors.red),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
        ],
        OutlinedButton.icon(
          onPressed: () => setState(() {
            _customFields.add({
              'key': TextEditingController(),
              'value': TextEditingController(),
            });
          }),
          icon: const Icon(Icons.add),
          label: const Text('Add Custom Field'),
        ),
      ],
    );
  }

  // ── Step 4 ────────────────────────────────────────────────────────────────

  Widget _buildStep4() {
    final metadata = _buildMetadata();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(Icons.check_circle_outline, 'Review',
            'Confirm details before saving'),
        const SizedBox(height: 24),
        _reviewCard('Rig Information', {
          'Rig Name': _rigNameController.text.isEmpty
              ? '(not set)'
              : _rigNameController.text,
          if (_operatorController.text.isNotEmpty)
            'Operator': _operatorController.text,
        }),
        const SizedBox(height: 12),
        _reviewCard('Audio', {
          'Status': _audioPath != null ? 'Recorded' : 'No recording',
        }),
        if (metadata.isNotEmpty) ...[
          const SizedBox(height: 12),
          _reviewCard('Metadata', metadata),
        ],
      ],
    );
  }

  // ── Shared widgets ────────────────────────────────────────────────────────

  Widget _header(IconData icon, String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 8),
        Text(title,
            style: Theme.of(context)
                .textTheme
                .headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        Text(subtitle, style: const TextStyle(color: Colors.grey)),
      ],
    );
  }

  Widget _reviewCard(String title, Map<String, String> fields) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16)),
            const Divider(),
            ...fields.entries.map(
              (e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 140,
                      child: Text(e.key,
                          style: const TextStyle(color: Colors.grey)),
                    ),
                    Expanded(
                      child: Text(e.value,
                          style: const TextStyle(
                              fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavBar() {
    final canNext =
        _step == 0 ? _rigNameController.text.trim().isNotEmpty : true;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: Offset(0, -2))
        ],
      ),
      child: Row(
        children: [
          if (_step > 0)
            OutlinedButton(
              onPressed: () => setState(() => _step--),
              child: const Text('Back'),
            ),
          const Spacer(),
          if (_step < 3)
            FilledButton(
              onPressed: canNext ? () => setState(() => _step++) : null,
              child: const Text('Next'),
            )
          else
            FilledButton.icon(
              onPressed: _isSaving ? null : _save,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.cloud_upload),
              label: Text(_isSaving ? 'Uploading…' : 'Save & Upload'),
            ),
        ],
      ),
    );
  }
}
