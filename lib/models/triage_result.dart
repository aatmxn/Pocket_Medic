class TriageResult {
  final String severity;
  final String likelyIssue;
  final List<String> immediateSteps;
  final bool seekHelp;
  final String disclaimer;

  TriageResult({
    required this.severity,
    required this.likelyIssue,
    required this.immediateSteps,
    required this.seekHelp,
    required this.disclaimer,
  });

  factory TriageResult.fromJson(Map<String, dynamic> json) {
    return TriageResult(
      severity: json['severity'] as String,
      likelyIssue: json['likely_issue'] as String,
      immediateSteps: List<String>.from(json['immediate_steps'] as List),
      seekHelp: json['seek_help'] as bool,
      disclaimer: json['disclaimer'] as String,
    );
  }
}