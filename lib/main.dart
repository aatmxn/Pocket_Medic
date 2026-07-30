import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'integration/triage_service.dart';
import 'models/hospital.dart';
import 'services/hospital_service.dart';
import 'services/location_service.dart';
import 'storage/database_helper.dart';
import 'storage/hospital_repository.dart';

void main() {
  runApp(const PocketMedicApp());
}

class PocketMedicApp extends StatelessWidget {
  const PocketMedicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pocket Medic',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          surface: const Color(0xFFF8FAFC),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
          titleLarge: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w600,
            color: Color(0xFF0F172A),
          ),
          bodyLarge: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w500,
            color: Color(0xFF0F172A),
          ),
          bodyMedium: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w400,
            color: Color(0xFF0F172A),
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          color: const Color(0xFFFFFFFF),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFF1F5F9), width: 1),
          ),
        ),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  Widget _buildPage(int index) {
    switch (index) {
      case 0:
        return const DashboardScreen();
      case 1:
        return const TriageInputScreen();
      case 2:
        return const FirstAidGuidesScreen();
      case 3:
        return HistoryScreen(key: UniqueKey()); // forces reload from DB every visit
      case 4:
        return const SettingsScreen();
      default:
        return const DashboardScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildPage(_index),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.medical_services_outlined), label: 'Triage'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'Guides'),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
        ],
      ),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _modelLoading = true;
  final List<String> _recentCases = const [];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 16),
          const Text(
            'Pocket Medic',
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontWeight: FontWeight.w700,
              fontSize: 28,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Offline first-aid triage assistant',
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w500,
              fontSize: 14,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.wifi_off, color: Color(0xFF0F766E)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Offline Mode Active: No internet required in this demo flow.',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TriageInputStandalone()),
                );
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text(
                'Start Triage',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFF1F5F9), width: 1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const EmergencyScreen()),
                      );
                    },
                    icon: const Icon(Icons.call, color: Color(0xFF0F172A)),
                    label: const Text(
                      'Emergency',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFF1F5F9), width: 1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const HospitalLocatorScreen()),
                      );
                    },
                    icon: const Icon(Icons.place_outlined, color: Color(0xFF0F172A)),
                    label: const Text(
                      'Hospitals',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Model status',
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontWeight: FontWeight.w600,
              fontSize: 16,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _modelLoading
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Preparing offline model...',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const LinearProgressIndicator(
                          minHeight: 6,
                          color: Color(0xFF0F766E),
                          backgroundColor: Color(0xFFF1F5F9),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () => setState(() => _modelLoading = false),
                            child: const Text(
                              'Mark ready',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F766E),
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  : const Row(
                      children: [
                        Icon(Icons.check_circle_outline, color: Color(0xFF0F766E)),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Model ready for on-device triage',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Recent triage',
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontWeight: FontWeight.w600,
              fontSize: 16,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          if (_recentCases.isEmpty)
            Card(
              child: const Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.inbox_outlined, color: Color(0xFF0F172A)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No triage history yet. Run your first case from Triage.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 24),
          const Text(
            'Quick guides',
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontWeight: FontWeight.w600,
              fontSize: 16,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 8),
          _guideRow(icon: Icons.bloodtype_outlined, title: 'Bleeding control'),
          const SizedBox(height: 8),
          _guideRow(icon: Icons.local_fire_department_outlined, title: 'Burn first aid'),
          const SizedBox(height: 8),
          _guideRow(icon: Icons.sports_handball_outlined, title: 'Sprain care'),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _guideRow({required IconData icon, required String title}) {
    return Card(
      child: SizedBox(
        height: 56,
        child: Row(
          children: [
            const SizedBox(width: 16),
            Icon(icon, color: const Color(0xFF0F766E)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFF0F172A)),
            const SizedBox(width: 16),
          ],
        ),
      ),
    );
  }
}

class TriageInputScreen extends StatelessWidget {
  const TriageInputScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(child: TriageFormBody(embedInShell: true));
  }
}

class TriageInputStandalone extends StatelessWidget {
  const TriageInputStandalone({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Run Triage')),
      body: const SafeArea(child: TriageFormBody(embedInShell: false)),
    );
  }
}

class TriageFormBody extends StatefulWidget {
  final bool embedInShell;
  const TriageFormBody({super.key, required this.embedInShell});

  @override
  State<TriageFormBody> createState() => _TriageFormBodyState();
}

class _TriageFormBodyState extends State<TriageFormBody> {
  final TextEditingController _symptomController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  File? _imageFile;
  bool _isAnalyzing = false;

  @override
  void dispose() {
    _symptomController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 80);
    if (picked != null) {
      setState(() => _imageFile = File(picked.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (widget.embedInShell) ...[
          const Text(
            'AI Triage',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
        ],
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Describe symptom', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                TextField(
                  controller: _symptomController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'Example: deep cut on palm with steady bleeding.',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _sampleChip('Minor burn from hot pan'),
                    _sampleChip('Heavy bleeding after deep cut'),
                    _sampleChip('Ankle twist with swelling'),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Image input', style: TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 150,
                    width: double.infinity,
                    color: const Color(0xFFE2E8F0),
                    child: _imageFile != null
                        ? Image.file(_imageFile!, fit: BoxFit.cover)
                        : const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.camera_alt_outlined, size: 34, color: Color(0xFF475569)),
                                SizedBox(height: 8),
                                Text('No image selected'),
                              ],
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Camera'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Gallery'),
                      ),
                    ),
                    if (_imageFile != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Remove image',
                        onPressed: () => setState(() => _imageFile = null),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          color: const Color(0xFFF1F5F9),
          child: ListTile(
            leading: const Icon(Icons.mic_none_outlined),
            title: const Text('Voice input (UI stub)'),
            subtitle: const Text('Local speech-to-text will be connected later'),
            trailing: TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Voice capture is mocked for now.')),
                );
              },
              child: const Text('Try'),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _isAnalyzing ? null : _runTriage,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: _isAnalyzing
                ? const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 10),
                      Text('Analyzing offline...'),
                    ],
                  )
                : const Text('Run Offline Triage'),
          ),
        ),
      ],
    );
  }

  Future<void> _runTriage() async {
    final symptom = _symptomController.text.trim().isEmpty
        ? 'Minor burn on left hand while cooking'
        : _symptomController.text.trim();
    setState(() => _isAnalyzing = true);

    try {
      final result = await runTriage(
        text: symptom,
        imagePath: _imageFile?.path,
        inference: realInference, // swap to mockInference if testing without A's server running
      );
      if (!mounted) return;

      final response = MockTriageResponse(
        severity: result.severity,
        likelyIssue: result.likelyIssue,
        steps: result.immediateSteps,
        seekHelp: result.seekHelp,
        disclaimer: result.disclaimer,
      );

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TriageResultScreen(
            response: response,
            inputType: _imageFile != null ? 'image' : 'text',
            summary: symptom.length <= 65 ? symptom : '${symptom.substring(0, 65)}...',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Triage failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isAnalyzing = false);
    }
  }

  Widget _sampleChip(String text) {
    return ActionChip(label: Text(text), onPressed: () => _symptomController.text = text);
  }
}

class TriageResultScreen extends StatelessWidget {
  final MockTriageResponse response;
  final String inputType;
  final String summary;

  const TriageResultScreen({
    super.key,
    required this.response,
    required this.inputType,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final color = _severityColor(response.severity);
    return Scaffold(
      appBar: AppBar(title: const Text('Triage Result')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Severity: ${response.severity.toUpperCase()}',
                      style: TextStyle(color: color, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(response.likelyIssue,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  response.seekHelp
                      ? _alertBox(
                          bg: const Color(0xFFB91C1C).withOpacity(0.12),
                          border: const Color(0xFFB91C1C).withOpacity(0.35),
                          icon: Icons.warning_amber_outlined,
                          text: 'Seek professional help now (urgent signs detected).',
                          textColor: const Color(0xFF991B1B),
                        )
                      : _alertBox(
                          bg: const Color(0xFF0F766E).withOpacity(0.12),
                          border: const Color(0xFF0F766E).withOpacity(0.35),
                          icon: Icons.check_circle_outline,
                          text: 'Home care may be sufficient. Keep monitoring.',
                          textColor: const Color(0xFF0F766E),
                        ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Immediate steps', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  for (var i = 0; i < response.steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('${i + 1}. ${response.steps[i]}'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            elevation: 0,
            color: const Color(0xFFFFF7ED),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                response.disclaimer,
                style: const TextStyle(color: Color(0xFF9A3412), fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () {
              DatabaseHelper.instance.insertLog(
                inputType: inputType,
                severity: response.severity,
                summary: summary,
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Saved to local symptom history.')),
              );
            },
            icon: const Icon(Icons.save),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Text('Save to History'),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HospitalLocatorScreen()),
              );
            },
            icon: const Icon(Icons.place_outlined),
            label: const Text('Find Hospital (Stub)'),
          ),
        ],
      ),
    );
  }

  Widget _alertBox({
    required Color bg,
    required Color border,
    required IconData icon,
    required String text,
    required Color textColor,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: textColor, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Color _severityColor(String severity) {
    switch (severity) {
      case 'mild':
        return const Color(0xFF15803D);
      case 'moderate':
        return const Color(0xFFB45309);
      default:
        return const Color(0xFFB91C1C);
    }
  }
}

class FirstAidGuidesScreen extends StatelessWidget {
  const FirstAidGuidesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('First-Aid Guides',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          const Text(
            'Offline static guides for common situations.',
            style: TextStyle(color: Color(0xFF475569), fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          _guideCard('Cuts and bleeding', [
            'Apply clean direct pressure for 10 minutes.',
            'Raise injured area above heart if possible.',
            'If bleeding is heavy or not stopping, seek emergency help.',
          ]),
          _guideCard('Burns', [
            'Cool burn under running water for 20 minutes.',
            'Do not apply ice or toothpaste.',
            'Cover with sterile, non-stick dressing.',
          ]),
          _guideCard('Sprain', [
            'Rest the injured area.',
            'Apply ice packs in short intervals.',
            'Use compression and elevation.',
          ]),
          _guideCard('Fever', [
            'Hydrate and rest.',
            'Monitor temperature every few hours.',
            'Escalate if persistent high fever or confusion.',
          ]),
        ],
      ),
    );
  }

  Widget _guideCard(String title, List<String> points) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 8),
            for (var i = 0; i < points.length; i++) Text('${i + 1}. ${points[i]}'),
          ],
        ),
      ),
    );
  }
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String? _filter;
  List<HistoryEntry> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    final rows = await DatabaseHelper.instance.getAllLogs();
    if (!mounted) return;
    setState(() {
      _entries = rows
          .map((row) => HistoryEntry(
                id: row['id'] as int,
                timestamp: DateTime.parse(row['timestamp'] as String),
                inputType: row['input_type'] as String,
                severity: row['severity'] as String,
                summary: row['summary'] as String,
              ))
          .toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = _filter == null
        ? _entries
        : _entries.where((e) => e.severity == _filter).toList(growable: false);

    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Symptom History',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Wrap(
              spacing: 8,
              children: [
                _chip('All', null),
                _chip('Mild', 'mild'),
                _chip('Moderate', 'moderate'),
                _chip('Emergency', 'emergency'),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                    ? const Center(child: Text('No entries yet. Save from Triage result page.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: items.length,
                        itemBuilder: (_, index) {
                          final e = items[index];
                          final color = _severityColor(e.severity);
                          return Card(
                            elevation: 0,
                            child: ListTile(
                              title: Text(e.summary,
                                  style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text(
                                  '${e.inputType} input • ${e.timestamp.hour.toString().padLeft(2, '0')}:${e.timestamp.minute.toString().padLeft(2, '0')}'),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  e.severity.toUpperCase(),
                                  style: TextStyle(color: color, fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
          if (_entries.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: OutlinedButton.icon(
                onPressed: () async {
                  await DatabaseHelper.instance.clearLogs();
                  _loadEntries();
                  setState(() => _filter = null);
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Clear History'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip(String label, String? value) {
    return ActionChip(
      label: Text(label),
      backgroundColor: _filter == value ? const Color(0xFF99F6E4) : null,
      onPressed: () => setState(() => _filter = value),
    );
  }

  Color _severityColor(String severity) {
    switch (severity) {
      case 'mild':
        return const Color(0xFF15803D);
      case 'moderate':
        return const Color(0xFFB45309);
      default:
        return const Color(0xFFB91C1C);
    }
  }
}

class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Emergency Actions')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _emergencyTile(
            context,
            icon: Icons.call,
            title: 'Call Emergency Helpline',
            subtitle: 'Tap to simulate emergency call action',
          ),
          _emergencyTile(
            context,
            icon: Icons.local_hospital_outlined,
            title: 'Nearest Hospital',
            subtitle: 'Offline regional data + online cache when connected',
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HospitalLocatorScreen()),
              );
            },
          ),
          _emergencyTile(
            context,
            icon: Icons.sms_outlined,
            title: 'Alert Emergency Contact',
            subtitle: 'Share location and symptom summary (planned)',
          ),
        ],
      ),
    );
  }

  Widget _emergencyTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return Card(
      elevation: 0,
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFFB91C1C)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(subtitle),
        onTap: onTap ??
            () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('$title tapped (UI stub).')),
              );
            },
      ),
    );
  }
}

class HospitalLocatorScreen extends StatefulWidget {
  const HospitalLocatorScreen({super.key});

  @override
  State<HospitalLocatorScreen> createState() => _HospitalLocatorScreenState();
}

class _HospitalLocatorScreenState extends State<HospitalLocatorScreen> {
  List<Hospital> _hospitals = [];
  bool _loading = true;
  bool _syncing = false;
  bool _isOnline = false;
  String? _error;
  String? _region;
  HospitalDataMode _dataMode = HospitalDataMode.bundledOnly;
  double _radiusKm = 10.0;
  String _sourceFilter = 'all';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  Map<String, int> _dbStats = {'total': 0, 'bundled': 0, 'online': 0};

  @override
  void initState() {
    super.initState();
    _initAndLoad();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initAndLoad() async {
    final online = await checkOnlineConnectivity();
    if (mounted) {
      setState(() {
        _isOnline = online;
      });
    }
    await _loadNearbyHospitals();
    await _loadDbStats();
  }

  Future<void> _loadDbStats() async {
    final stats = await HospitalRepository.instance.getHospitalStats();
    if (mounted) {
      setState(() {
        _dbStats = stats;
      });
    }
  }

  Future<void> _loadNearbyHospitals({bool tryOnline = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final pos = await getCurrentPosition();
    if (!mounted) return;
    if (pos == null) {
      setState(() {
        _loading = false;
        _error = 'Location unavailable. Enable GPS and grant permission.';
      });
      return;
    }

    if (_searchQuery.trim().isNotEmpty) {
      final results = await HospitalRepository.instance.searchLocalByName(
        query: _searchQuery.trim(),
        userLat: pos.latitude,
        userLon: pos.longitude,
      );
      if (!mounted) return;
      setState(() {
        _hospitals = results;
        _loading = false;
        if (results.isEmpty) {
          _error = 'No hospitals matching "$_searchQuery" in local SQLite DB.';
        }
      });
      return;
    }

    final result = await lookupNearbyHospitals(
      lat: pos.latitude,
      lon: pos.longitude,
      radiusKm: _radiusKm,
      sourceFilter: _sourceFilter,
      tryOnlineRefresh: tryOnline,
      onPartialResult: (partial) {
        if (!mounted || partial.hospitals.isEmpty) return;
        setState(() {
          _hospitals = partial.hospitals;
          _region = partial.region;
          _dataMode = partial.mode;
          _loading = false;
          _error = null;
        });
      },
    );

    if (!mounted) return;
    setState(() {
      _hospitals = result.hospitals;
      _region = result.region;
      _dataMode = result.mode;
      _loading = false;
      if (result.hospitals.isEmpty) {
        _error =
            'No hospitals found within ${_radiusKm.toInt()} km in local SQLite DB. Connect online once to download area hospitals.';
      }
    });
    await _loadDbStats();
  }

  Future<void> _downloadAreaNow() async {
    if (!_isOnline) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot download while offline. Please connect to the internet.'),
        ),
      );
      return;
    }
    setState(() => _syncing = true);
    final pos = await getCurrentPosition();
    if (pos == null || !mounted) {
      setState(() => _syncing = false);
      return;
    }
    try {
      final count = await downloadAreaHospitals(
        lat: pos.latitude,
        lon: pos.longitude,
        radiusM: (_radiusKm * 1000).toInt().clamp(10000, 50000),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Downloaded $count hospitals for this area and saved to local SQLite DB!',
          ),
          backgroundColor: const Color(0xFF0F766E),
        ),
      );
      await _loadNearbyHospitals();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Download failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  String _dataModeLabel() {
    switch (_dataMode) {
      case HospitalDataMode.onlineRefresh:
        return 'Updated online — saved to local SQLite DB (fetched-at timestamp)';
      case HospitalDataMode.localCache:
        return 'Offline cache — querying local DB within ${_radiusKm.toInt()} km';
      case HospitalDataMode.bundledOnly:
        return 'Regional OSM extract — bundled offline searchable DB';
    }
  }

  IconData _dataModeIcon() {
    switch (_dataMode) {
      case HospitalDataMode.onlineRefresh:
        return Icons.cloud_done_outlined;
      case HospitalDataMode.localCache:
        return Icons.offline_pin_outlined;
      case HospitalDataMode.bundledOnly:
        return Icons.map_outlined;
    }
  }

  String _formatEta(double distanceKm) {
    final minutes = (distanceKm / 30 * 60).ceil();
    return minutes < 1 ? '< 1 min' : '$minutes min';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hospital Locator (Offline-First)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Local Query',
            onPressed: _loading ? null : () => _loadNearbyHospitals(tryOnline: _isOnline),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _loadNearbyHospitals(tryOnline: _isOnline),
        child: ListView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _buildArchitectureHeader(),
            const SizedBox(height: 12),
            _buildSearchAndFilterSection(),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Card(
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: Color(0xFFB91C1C),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () => _loadNearbyHospitals(),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Retry Query'),
                          ),
                          if (_isOnline) ...[
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF0F766E),
                              ),
                              onPressed: _syncing ? null : _downloadAreaNow,
                              icon: const Icon(Icons.download),
                              label: const Text('Download While Online'),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Card(
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_region != null) ...[
                        Row(
                          children: [
                            const Icon(Icons.location_on, size: 18, color: Color(0xFF0F766E)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _region!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                      ],
                      Text(
                        'Found ${_hospitals.length} hospitals within ${_radiusKm.toInt()} km of current GPS, sorted by distance.',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            _dataModeIcon(),
                            size: 18,
                            color: const Color(0xFF0F766E),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _dataModeLabel(),
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ..._hospitals.map(
                (hospital) => _HospitalCard(
                  hospital: hospital,
                  distance: '${hospital.distanceKm.toStringAsFixed(1)} km',
                  eta: _formatEta(hospital.distanceKm),
                  isOnline: _isOnline,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildArchitectureHeader() {
    return Card(
      elevation: 0,
      color: const Color(0xFFF0FDFA),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFCCFBF1), width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _isOnline ? Icons.wifi : Icons.wifi_off,
                  color: _isOnline ? const Color(0xFF0F766E) : const Color(0xFFB45309),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _isOnline ? 'ONLINE • HYBRID READY' : 'OFFLINE MODE ACTIVE',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: _isOnline ? const Color(0xFF0F766E) : const Color(0xFFB45309),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F766E).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_dbStats['total']} in DB',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F766E),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'SQLite local DB contains bundled Regional OSM Extract + downloaded online cache. Works 100% offline; stale if you travel.',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFF0F172A),
                height: 1.3,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Bundled: ${_dbStats['bundled']} • Cached: ${_dbStats['online']}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF475569),
                    ),
                  ),
                ),
                if (_isOnline)
                  SizedBox(
                    height: 36,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: _syncing ? null : _downloadAreaNow,
                      icon: _syncing
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.download, size: 16),
                      label: Text(
                        _syncing ? 'Downloading...' : 'Download Area Online',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilterSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search local DB by hospital name...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                      _loadNearbyHospitals();
                    },
                  )
                : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          onChanged: (val) {
            setState(() => _searchQuery = val);
            _loadNearbyHospitals();
          },
        ),
        const SizedBox(height: 10),
        const Text(
          'Query radius (within X km of GPS)',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _radiusChip(5.0, '5 km'),
              const SizedBox(width: 8),
              _radiusChip(10.0, '10 km'),
              const SizedBox(width: 8),
              _radiusChip(25.0, '25 km'),
              const SizedBox(width: 8),
              _radiusChip(50.0, '50 km'),
            ],
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Data source filter',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _sourceChip('all', 'All Sources'),
              const SizedBox(width: 8),
              _sourceChip('bundled', 'Regional OSM Extract'),
              const SizedBox(width: 8),
              _sourceChip('online', 'Downloaded Online'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _radiusChip(double value, String label) {
    final selected = _radiusKm == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: const Color(0xFF99F6E4),
      onSelected: (_) {
        setState(() => _radiusKm = value);
        _loadNearbyHospitals();
      },
    );
  }

  Widget _sourceChip(String value, String label) {
    final selected = _sourceFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: const Color(0xFF99F6E4),
      onSelected: (_) {
        setState(() => _sourceFilter = value);
        _loadNearbyHospitals();
      },
    );
  }
}

class _HospitalCard extends StatelessWidget {
  final Hospital hospital;
  final String distance;
  final String eta;
  final bool isOnline;

  const _HospitalCard({
    required this.hospital,
    required this.distance,
    required this.eta,
    required this.isOnline,
  });

  void _copyAddressAndCoords(BuildContext context) {
    final text = formatCopyAddress(
      name: hospital.name,
      lat: hospital.lat,
      lon: hospital.lon,
      region: hospital.region,
    );
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Address & GPS coordinates copied for offline routing!'),
        backgroundColor: Color(0xFF0F766E),
      ),
    );
  }

  void _showOfflineRouteSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.navigation_outlined, color: Color(0xFF0F766E)),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Offline Route & Coordinates',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              hospital.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (hospital.region != null) ...[
              const SizedBox(height: 4),
              Text(
                hospital.region!,
                style: const TextStyle(color: Color(0xFF475569)),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'GPS Coordinates:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    formatCoordinates(hospital.lat, hospital.lon),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      fontFamily: 'monospace',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Source: ${hospital.sourceLabel} • ${hospital.staleStatus}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Practical offline routing: use "Copy Address & GPS" to navigate with offline maps or share location without needing Google Maps.',
              style: TextStyle(fontSize: 13, color: Color(0xFF334155)),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0F766E),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _copyAddressAndCoords(context);
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copy Address & Coordinates'),
              ),
            ),
            if (isOnline) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    openDirections(hospital.lat, hospital.lon);
                  },
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Open in Google Maps (Online Deep-Link)'),
                ),
              ),
            ],
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.local_hospital, color: Color(0xFF0F766E)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hospital.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Distance: $distance • ETA: $eta',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF334155),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  hospital.isOnlineCached ? Icons.cloud_done : Icons.map,
                  size: 14,
                  color: const Color(0xFF475569),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${hospital.sourceLabel} • ${hospital.staleStatus}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Coordinates: ${formatCoordinates(hospital.lat, hospital.lon)}',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF64748B),
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      side: const BorderSide(color: Color(0xFFCBD5E1)),
                    ),
                    onPressed: () => _copyAddressAndCoords(context),
                    icon: const Icon(Icons.copy, size: 16, color: Color(0xFF0F766E)),
                    label: const Text(
                      'Copy GPS',
                      style: TextStyle(fontSize: 13, color: Color(0xFF0F766E)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F766E),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    onPressed: () => _showOfflineRouteSheet(context),
                    icon: const Icon(Icons.navigation_outlined, size: 16),
                    label: const Text(
                      'Route Offline',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ),
                if (isOnline) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Google Maps (Online Deep-Link)',
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFE2E8F0),
                    ),
                    onPressed: () => openDirections(hospital.lat, hospital.lon),
                    icon: const Icon(Icons.open_in_new, size: 18, color: Color(0xFF0F172A)),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Settings', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          Card(
            elevation: 0,
            child: SwitchListTile(
              value: true,
              onChanged: (_) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Offline lock is always ON in demo mode.')),
                );
              },
              title: const Text('Offline-only mode'),
              subtitle: const Text('Blocks network use in final app architecture'),
            ),
          ),
          Card(
            elevation: 0,
            child: ListTile(
              leading: const Icon(Icons.language_outlined),
              title: const Text('Language'),
              subtitle: const Text('English (multi-language planned)'),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Language selector planned.')),
                );
              },
            ),
          ),
          Card(
            elevation: 0,
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Safety disclaimer'),
              subtitle: const Text('Always shown in triage results'),
              onTap: () {
                showDialog<void>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Safety Notice'),
                    content: const Text(
                      'Pocket Medic provides first-aid guidance only. It is not a substitute for professional medical care.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('OK'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const EmergencyScreen()),
              );
            },
            icon: const Icon(Icons.sos),
            label: const Text('Open Emergency Actions'),
          ),
        ],
      ),
    );
  }
}

class MockTriageResponse {
  final String severity;
  final String likelyIssue;
  final List<String> steps;
  final bool seekHelp;
  final String disclaimer;

  const MockTriageResponse({
    required this.severity,
    required this.likelyIssue,
    required this.steps,
    required this.seekHelp,
    required this.disclaimer,
  });
}

class HistoryEntry {
  final int id;
  final DateTime timestamp;
  final String inputType;
  final String severity;
  final String summary;

  const HistoryEntry({
    required this.id,
    required this.timestamp,
    required this.inputType,
    required this.severity,
    required this.summary,
  });
}