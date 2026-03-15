import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/ide_provider.dart';

class TerminalPanel extends StatefulWidget {
  const TerminalPanel({super.key});

  @override
  State<TerminalPanel> createState() => _TerminalPanelState();
}

class _TerminalPanelState extends State<TerminalPanel> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  static const List<Map<String, String>> quickCmds = [
    {'label': 'flutter analyze', 'cmd': 'flutter analyze'},
    {'label': 'flutter test', 'cmd': 'flutter test'},
    {'label': 'flutter build', 'cmd': 'flutter build web'},
    {'label': 'git status', 'cmd': 'git status'},
    {'label': 'git log', 'cmd': 'git log -5 --oneline'},
    {'label': 'ls', 'cmd': 'ls -la'},
    {'label': 'tree', 'cmd': 'find . -maxdepth 2 -not -path "*/node_modules/*" -not -path "*/.git/*" -not -path "*/.dart_tool/*" | head -40'},
  ];

  void _runCommand(String cmd) {
    if (cmd.trim().isEmpty) return;
    context.read<IdeProvider>().runCommand(cmd);
    _controller.clear();
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<IdeProvider>(
      builder: (context, ide, child) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

        return Column(
          children: [
            // Quick commands
            _buildQuickCmds(ide),

            // Terminal output
            Expanded(
              child: Container(
                color: const Color(0xFF0A0A0F),
                child: ide.terminalOutputs.isEmpty
                    ? _buildEmpty()
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(8),
                        itemCount: ide.terminalOutputs.length,
                        itemBuilder: (context, index) {
                          final output = ide.terminalOutputs[index];
                          return _buildOutputLine(output);
                        },
                      ),
              ),
            ),

            // Input
            _buildInput(ide),
          ],
        );
      },
    );
  }

  Widget _buildQuickCmds(IdeProvider ide) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D1A),
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFF00E676).withValues(alpha: 0.15),
          ),
        ),
      ),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        itemCount: quickCmds.length,
        itemBuilder: (context, index) {
          final cmd = quickCmds[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: GestureDetector(
              onTap: ide.isConnected ? () => _runCommand(cmd['cmd']!) : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A2E),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF00E676).withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  cmd['label']!,
                  style: const TextStyle(
                    color: Color(0xFF00E676),
                    fontSize: 11,
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildOutputLine(dynamic output) {
    Color textColor;
    switch (output.type) {
      case 'stderr':
        textColor = const Color(0xFFFF5252);
        break;
      case 'system':
        textColor = const Color(0xFF00E5FF);
        break;
      default:
        textColor = const Color(0xFFE0E0E0);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 0.5),
      child: SelectableText(
        output.text,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontFamily: 'monospace',
          height: 1.5,
        ),
      ),
    );
  }

  Widget _buildInput(IdeProvider ide) {
    return Container(
      padding: EdgeInsets.only(
        left: 8, right: 8, top: 6,
        bottom: MediaQuery.of(context).padding.bottom + 6,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D1A),
        border: Border(
          top: BorderSide(color: const Color(0xFF00E676).withValues(alpha: 0.15)),
        ),
      ),
      child: Row(
        children: [
          // Clear button
          GestureDetector(
            onTap: () => ide.clearTerminal(),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A2E),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.clear_all, color: Colors.white38, size: 18),
            ),
          ),
          const SizedBox(width: 6),

          // Command input
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0A0A0F),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF00E676).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(
                      '\$',
                      style: TextStyle(
                        color: const Color(0xFF00E676).withValues(alpha: 0.6),
                        fontSize: 14,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontFamily: 'monospace',
                      ),
                      decoration: InputDecoration(
                        hintText: ide.isRunning ? 'Đang chạy...' : 'Nhập lệnh...',
                        hintStyle: TextStyle(
                          color: Colors.white.withValues(alpha: 0.2),
                          fontSize: 13,
                          fontFamily: 'monospace',
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                      ),
                      enabled: ide.isConnected && !ide.isRunning,
                      onSubmitted: _runCommand,
                      textInputAction: TextInputAction.send,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),

          // Run button
          GestureDetector(
            onTap: ide.isConnected && !ide.isRunning
                ? () => _runCommand(_controller.text)
                : null,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: ide.isRunning
                    ? const Color(0xFFFF5252).withValues(alpha: 0.2)
                    : const Color(0xFF00E676).withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                ide.isRunning ? Icons.stop : Icons.play_arrow_rounded,
                color: ide.isRunning ? const Color(0xFFFF5252) : const Color(0xFF00E676),
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.terminal_rounded,
              color: Colors.white.withValues(alpha: 0.2), size: 48),
          const SizedBox(height: 12),
          Text(
            'Terminal',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4), fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            'Chạy lệnh trực tiếp trên máy tính',
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.25), fontSize: 12),
          ),
        ],
      ),
    );
  }
}
