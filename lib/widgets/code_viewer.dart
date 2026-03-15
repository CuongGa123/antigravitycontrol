import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/ide_provider.dart';

class CodeViewer extends StatelessWidget {
  const CodeViewer({super.key});

  // Simple syntax color mapping
  static const Map<String, Color> _keywordColors = {
    'import': Color(0xFFC792EA),
    'class': Color(0xFFC792EA),
    'extends': Color(0xFFC792EA),
    'implements': Color(0xFFC792EA),
    'abstract': Color(0xFFC792EA),
    'final': Color(0xFFC792EA),
    'const': Color(0xFFC792EA),
    'var': Color(0xFFC792EA),
    'void': Color(0xFFC792EA),
    'return': Color(0xFFC792EA),
    'if': Color(0xFFC792EA),
    'else': Color(0xFFC792EA),
    'for': Color(0xFFC792EA),
    'while': Color(0xFFC792EA),
    'switch': Color(0xFFC792EA),
    'case': Color(0xFFC792EA),
    'break': Color(0xFFC792EA),
    'new': Color(0xFFC792EA),
    'this': Color(0xFFFF5370),
    'super': Color(0xFFFF5370),
    'true': Color(0xFFFF5370),
    'false': Color(0xFFFF5370),
    'null': Color(0xFFFF5370),
    'async': Color(0xFFC792EA),
    'await': Color(0xFFC792EA),
    'static': Color(0xFFC792EA),
    'override': Color(0xFFC792EA),
    'required': Color(0xFFC792EA),
    'int': Color(0xFFFFCB6B),
    'double': Color(0xFFFFCB6B),
    'String': Color(0xFFFFCB6B),
    'bool': Color(0xFFFFCB6B),
    'List': Color(0xFFFFCB6B),
    'Map': Color(0xFFFFCB6B),
    'dynamic': Color(0xFFFFCB6B),
    'Widget': Color(0xFFFFCB6B),
    'BuildContext': Color(0xFFFFCB6B),
    'State': Color(0xFFFFCB6B),
    'Future': Color(0xFFFFCB6B),
    'function': Color(0xFFC792EA),
    'let': Color(0xFFC792EA),
    'module': Color(0xFFC792EA),
    'exports': Color(0xFFC792EA),
    'require': Color(0xFF82AAFF),
    'def': Color(0xFFC792EA),
    'self': Color(0xFFFF5370),
  };

  @override
  Widget build(BuildContext context) {
    return Consumer<IdeProvider>(
      builder: (context, ide, child) {
        if (ide.currentFileContent == null) {
          return _buildEmpty();
        }

        final lines = ide.currentFileContent!.split('\n');

        return Column(
          children: [
            // File header
            _buildFileHeader(ide),

            // Code content
            Expanded(
              child: SingleChildScrollView(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: List.generate(lines.length, (index) {
                        return _buildCodeLine(index + 1, lines[index]);
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFileHeader(IdeProvider ide) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D1A),
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: Color(0xFF00E5FF),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              ide.currentFilePath ?? 'Untitled',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFF6C63FF).withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              ide.currentFileLanguage?.toUpperCase() ?? 'TEXT',
              style: const TextStyle(
                color: Color(0xFF6C63FF),
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${ide.currentFileContent?.split('\n').length ?? 0} lines',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.3),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCodeLine(int lineNumber, String content) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Line number
        SizedBox(
          width: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
            child: Text(
              lineNumber.toString(),
              textAlign: TextAlign.right,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.2),
                fontSize: 12,
                fontFamily: 'monospace',
                height: 1.6,
              ),
            ),
          ),
        ),

        // Separator
        Container(
          width: 1,
          height: 20,
          color: Colors.white.withValues(alpha: 0.05),
        ),

        // Code content
        Padding(
          padding: const EdgeInsets.only(left: 8, top: 1, bottom: 1),
          child: _buildSyntaxHighlightedLine(content),
        ),
      ],
    );
  }

  Widget _buildSyntaxHighlightedLine(String line) {
    if (line.trim().isEmpty) {
      return const SizedBox(
        height: 20,
        child: Text(' ', style: TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.6)),
      );
    }

    // Simple comment detection
    final trimmed = line.trimLeft();
    if (trimmed.startsWith('//') || trimmed.startsWith('#')) {
      return Text(
        line,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.3),
          fontSize: 12,
          fontFamily: 'monospace',
          fontStyle: FontStyle.italic,
          height: 1.6,
        ),
      );
    }

    // Tokenize and color
    final spans = <TextSpan>[];
    final regex = RegExp(r'''('[^']*'|"[^"]*"|[a-zA-Z_]\w*|\d+\.?\d*|[^\s])''');
    int lastEnd = 0;

    for (final match in regex.allMatches(line)) {
      // Add any whitespace before this match
      if (match.start > lastEnd) {
        spans.add(TextSpan(text: line.substring(lastEnd, match.start)));
      }

      final token = match.group(0)!;

      // String literals
      if ((token.startsWith("'") && token.endsWith("'")) ||
          (token.startsWith('"') && token.endsWith('"'))) {
        spans.add(TextSpan(
          text: token,
          style: const TextStyle(color: Color(0xFFC3E88D)),
        ));
      }
      // Numbers
      else if (RegExp(r'^\d+\.?\d*$').hasMatch(token)) {
        spans.add(TextSpan(
          text: token,
          style: const TextStyle(color: Color(0xFFF78C6C)),
        ));
      }
      // Keywords
      else if (_keywordColors.containsKey(token)) {
        spans.add(TextSpan(
          text: token,
          style: TextStyle(color: _keywordColors[token]),
        ));
      }
      // Annotations
      else if (token.startsWith('@')) {
        spans.add(TextSpan(
          text: token,
          style: const TextStyle(color: Color(0xFFC792EA)),
        ));
      }
      // Default
      else {
        spans.add(TextSpan(text: token));
      }

      lastEnd = match.end;
    }

    // Add remaining whitespace
    if (lastEnd < line.length) {
      spans.add(TextSpan(text: line.substring(lastEnd)));
    }

    return RichText(
      text: TextSpan(
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.85),
          fontSize: 12,
          fontFamily: 'monospace',
          height: 1.6,
        ),
        children: spans,
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.code_rounded,
              color: Colors.white.withValues(alpha: 0.2), size: 48),
          const SizedBox(height: 12),
          Text(
            'Chọn file để xem code',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4), fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap vào file trong tab 📂',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.25), fontSize: 12),
          ),
        ],
      ),
    );
  }
}
