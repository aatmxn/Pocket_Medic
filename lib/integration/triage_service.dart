import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/triage_result.dart';

// This is the swappable part: mockInference (no network) vs realInference
// (calls A's FastAPI+Ollama server). Swap which one gets passed to
// runTriage — nothing else in this file needs to change either way.
typedef InferenceFunction = Future<String> Function({
  String? text,
  String? imagePath,
});

Future<String> mockInference({String? text, String? imagePath}) async {
  await Future.delayed(const Duration(seconds: 1));
  return '''
  {
    "severity": "mild",
    "likely_issue": "Minor cut",
    "immediate_steps": ["Clean with water", "Apply pressure", "Cover with bandage"],
    "seek_help": false,
    "disclaimer": "This is not medical advice. Seek professional care if unsure."
  }
  ''';
}

// Replace <LAPTOP_IP> with A's laptop's actual LAN IP (e.g. 192.168.1.42).
// Phone and laptop must be on the same wifi network.
Future<String> realInference({String? text, String? imagePath}) async {
  String? imageB64;
  if (imagePath != null) {
    final bytes = await File(imagePath).readAsBytes();
    imageB64 = base64Encode(bytes);
  }

  final response = await http.post(
    Uri.parse('http://10.181.244.125:8000/api/analyze'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'text_prompt': text ?? '',
      'image_b64': imageB64,
    }),
  );

  if (response.statusCode != 200) {
    throw Exception('Inference server returned ${response.statusCode}');
  }

  return response.body; // raw JSON string — parseWithFallback handles the rest
}

Future<TriageResult> runTriage({
  String? text,
  String? imagePath,
  InferenceFunction inference = mockInference, // swap to realInference when ready
}) async {
  final rawOutput = await inference(text: text, imagePath: imagePath);
  return parseWithFallback(rawOutput);
}

TriageResult parseWithFallback(String raw) {
  // 1. Try direct parse
  try {
    final jsonMap = jsonDecode(raw) as Map<String, dynamic>;
    return _safeFromJson(jsonMap);
  } catch (_) {
    // 2. Try extracting a {...} block from messy/prose-wrapped output
    final match = RegExp(r'\{[\s\S]*\}').firstMatch(raw);
    if (match != null) {
      try {
        final jsonMap = jsonDecode(match.group(0)!) as Map<String, dynamic>;
        return _safeFromJson(jsonMap);
      } catch (_) {
        // fall through to default
      }
    }
  }

  // 3. Safe default — never let the app crash or show nothing
  return TriageResult(
    severity: 'emergency',
    likelyIssue: 'Unable to parse response',
    immediateSteps: ['Unable to parse response — seek professional care immediately.'],
    seekHelp: true,
    disclaimer: 'This is not medical advice. Seek professional care if unsure.',
  );
}

// Fills in safe defaults for any missing individual fields instead of crashing
TriageResult _safeFromJson(Map<String, dynamic> json) {
  return TriageResult(
    severity: json['severity'] as String? ?? 'emergency',
    likelyIssue: json['likely_issue'] as String? ?? 'Unknown',
    immediateSteps: json['immediate_steps'] != null
        ? List<String>.from(json['immediate_steps'] as List)
        : ['Seek professional care.'],
    seekHelp: json['seek_help'] as bool? ?? true,
    disclaimer: json['disclaimer'] as String? ??
        'This is not medical advice. Seek professional care if unsure.',
  );
}