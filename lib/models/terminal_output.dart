class TerminalOutput {
  final String text;
  final String type; // stdout, stderr, system
  final DateTime timestamp;

  TerminalOutput({
    required this.text,
    this.type = 'stdout',
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}
