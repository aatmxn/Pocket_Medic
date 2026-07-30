import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/triage_result.dart';

// ─────────────────────────────────────────────────────────────────────────────
// 🔧 CONFIGURATION — change this to your machine's LAN IP before building APK.
//    Your phone and laptop must be on the same Wi-Fi network.
//    Run `ipconfig` (Windows) or `ifconfig` (Mac/Linux) to find your LAN IP.
//    Example: 'http://192.168.1.42:8000'
// ─────────────────────────────────────────────────────────────────────────────
const String kBackendBaseUrl = 'http://10.181.244.125:8000';

typedef InferenceFunction = Future<String> Function({
  String? text,
  String? imagePath,
});

/// Calls the local Python FastAPI + Ollama AI backend.
Future<String> realInference({String? text, String? imagePath}) async {
  String? imageB64;
  if (imagePath != null) {
    final bytes = await File(imagePath).readAsBytes();
    imageB64 = base64Encode(bytes);
  }

  final response = await http.post(
    Uri.parse('$kBackendBaseUrl/api/analyze'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'text_prompt': text ?? '',
      'images_b64': imageB64 != null ? [imageB64] : null,
    }),
  ).timeout(
    const Duration(seconds: 60),
    onTimeout: () => throw Exception('Backend timed out — is the server running?'),
  );

  if (response.statusCode != 200) {
    throw Exception('Backend returned HTTP ${response.statusCode}');
  }

  return response.body;
}

Future<TriageResult> runTriage({
  String? text,
  String? imagePath,
  InferenceFunction inference = realInference,
}) async {
  final rawOutput = await inference(text: text, imagePath: imagePath);
  return parseWithFallback(rawOutput);
}

TriageResult parseWithFallback(String raw) {
  // 1. Try direct JSON parse
  try {
    final jsonMap = jsonDecode(raw) as Map<String, dynamic>;
    return _safeFromJson(jsonMap);
  } catch (_) {
    // 2. Extract a {...} block from prose-wrapped output
    final match = RegExp(r'\{[\s\S]*\}').firstMatch(raw);
    if (match != null) {
      try {
        final jsonMap = jsonDecode(match.group(0)!) as Map<String, dynamic>;
        return _safeFromJson(jsonMap);
      } catch (_) {}
    }
  }

  // 3. Safe fallback — never crash
  return TriageResult(
    severity: 'emergency',
    likelyIssue: 'Unable to parse AI response',
    immediateSteps: ['Could not interpret AI output — seek professional care immediately.'],
    seekHelp: true,
    disclaimer: 'This is not medical advice. Seek professional care if unsure.',
  );
}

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