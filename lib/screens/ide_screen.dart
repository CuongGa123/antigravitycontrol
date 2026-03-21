import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/ide_provider.dart';
import '../widgets/file_explorer.dart';
import '../widgets/code_viewer.dart';
import '../widgets/ai_chat_panel.dart';
import '../widgets/terminal_panel.dart';
import '../widgets/browser_panel.dart';

class IdeScreen extends StatefulWidget {
  const IdeScreen({super.key});

  @override
  State<IdeScreen> createState() => _IdeScreenState();
}

class _IdeScreenState extends State<IdeScreen> {
  final TextEditingController _ipController = TextEditingController();
  final TextEditingController _portController = TextEditingController();

  final _tabs = const [
    FileExplorer(),
    AiChatPanel(),
    CodeViewer(),
    TerminalPanel(),
    BrowserPanel(),
  ];

  @override
  void initState() {
    super.initState();
    final ide = context.read<IdeProvider>();
    _ipController.text = ide.serverIp;
    _portController.text = ide.serverPort.toString();
  }

  @override
  void dispose() {
    _ipController.dispose();
    _portController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<IdeProvider>(
      builder: (context, ide, child) {
        return Scaffold(
          backgroundColor: const Color(0xFF0A0A14),
          appBar: _buildAppBar(ide),
          body: _tabs[ide.currentTab],
          bottomNavigationBar: _buildBottomNav(ide),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(IdeProvider ide) {
    final workspaceInfo = ide.workspaceInfo;
    final workspaceName = workspaceInfo == null
        ? 'Agent AI Controller'
        : (workspaceInfo['name'] as String? ?? 'Agent AI Controller');
    final projectType = workspaceInfo == null
        ? 'connected'
        : (workspaceInfo['projectType'] as String? ?? 'connected');
    final fileCountValue = workspaceInfo == null
        ? null
        : workspaceInfo['fileCount'];
    final fileCount = switch (fileCountValue) {
      int value => value,
      num value => value.toInt(),
      _ => 0,
    };

    return AppBar(
      backgroundColor: const Color(0xFF0D0D1A),
      elevation: 0,
      titleSpacing: 12,
      title: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF00E5FF)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.4),
                  blurRadius: 6,
                ),
              ],
            ),
            child: const Icon(
              Icons.code_rounded,
              color: Colors.white,
              size: 16,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  workspaceName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: ide.isConnected
                            ? const Color(0xFF00E676)
                            : const Color(0xFFFF5252),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      ide.isConnected
                          ? '$projectType · $fileCount files'
                          : 'Chưa kết nối',
                      style: TextStyle(
                        color: ide.isConnected
                            ? const Color(0xFF00E676).withValues(alpha: 0.7)
                            : const Color(0xFFFF5252).withValues(alpha: 0.7),
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        // Build button
        if (ide.isConnected)
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6C63FF), Color(0xFF00E5FF)],
                ),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                Icons.rocket_launch_rounded,
                color: Colors.white,
                size: 16,
              ),
            ),
            onPressed: () => _showBuildSheet(context, ide),
          ),
        IconButton(
          icon: Icon(
            ide.isConnected ? Icons.link : Icons.link_off,
            color: ide.isConnected
                ? const Color(0xFF00E676)
                : const Color(0xFFFF5252),
            size: 20,
          ),
          onPressed: () => _showConnectionSheet(context, ide),
        ),
      ],
    );
  }

  Widget _buildBottomNav(IdeProvider ide) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D1A),
        border: Border(
          top: BorderSide(
            color: const Color(0xFF00E5FF).withValues(alpha: 0.1),
          ),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildTab(
                ide,
                0,
                Icons.folder_outlined,
                Icons.folder_rounded,
                '📂',
                'Files',
              ),
              _buildTab(
                ide,
                1,
                Icons.smart_toy_outlined,
                Icons.smart_toy_rounded,
                '🤖',
                'AI Chat',
              ),
              _buildTab(ide, 2, Icons.code, Icons.code_rounded, '📄', 'Code'),
              _buildTab(
                ide,
                3,
                Icons.terminal,
                Icons.terminal_rounded,
                '💻',
                'Terminal',
              ),
              _buildTab(
                ide,
                4,
                Icons.language_outlined,
                Icons.language_rounded,
                '🌐',
                'Browser',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(
    IdeProvider ide,
    int index,
    IconData icon,
    IconData activeIcon,
    String emoji,
    String label,
  ) {
    final isActive = ide.currentTab == index;
    final colors = [
      const Color(0xFF00E5FF), // Files - cyan
      const Color(0xFF6C63FF), // AI - purple
      const Color(0xFFFFCB6B), // Code - yellow
      const Color(0xFF00E676), // Terminal - green
      const Color(0xFFFF6E40), // Browser - orange
    ];
    final color = colors[index];

    return GestureDetector(
      onTap: () => ide.setTab(index),
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: isActive
            ? BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withValues(alpha: 0.3)),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? color : Colors.white38,
              size: 22,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: isActive ? color : Colors.white38,
                fontSize: 10,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showBuildSheet(BuildContext context, IdeProvider ide) {
    final buildOptions = [
      {
        'icon': Icons.phone_iphone_rounded,
        'label': '🚀 Run trên iOS',
        'cmd': 'flutter run --release',
        'color': const Color(0xFF00E5FF),
        'desc': 'Build và chạy bản release trên thiết bị iOS',
      },
      {
        'icon': Icons.phone_android_rounded,
        'label': '🤖 Run trên Android',
        'cmd': 'flutter run -d android --release',
        'color': const Color(0xFF00E676),
        'desc': 'Build và chạy bản release trên thiết bị Android',
      },
      {
        'icon': Icons.apple_rounded,
        'label': '📦 Build iOS (IPA)',
        'cmd': 'flutter build ipa --release',
        'color': const Color(0xFF6C63FF),
        'desc': 'Build file IPA để cài đặt / upload App Store',
      },
      {
        'icon': Icons.android_rounded,
        'label': '📦 Build Android (APK)',
        'cmd': 'flutter build apk --release',
        'color': const Color(0xFF00E676),
        'desc': 'Build file APK để cài đặt trực tiếp',
      },
      {
        'icon': Icons.web_rounded,
        'label': '🌐 Run trên Web',
        'cmd': '__open_browser__',
        'color': const Color(0xFFFFCB6B),
        'desc': 'Build web rồi mở trong Browser tab',
      },
      {
        'icon': Icons.web_rounded,
        'label': '🌐 Build Web',
        'cmd': 'flutter build web --release',
        'color': const Color(0xFFFFCB6B),
        'desc': 'Build phiên bản web',
      },
      {
        'icon': Icons.cleaning_services_rounded,
        'label': '🧹 Flutter Clean',
        'cmd': 'flutter clean && flutter pub get',
        'color': const Color(0xFFFF5252),
        'desc': 'Xóa cache build, tải lại dependencies',
      },
      {
        'icon': Icons.download_rounded,
        'label': '📥 Flutter Pub Get',
        'cmd': 'flutter pub get',
        'color': const Color(0xFF00E5FF),
        'desc': 'Tải / cập nhật dependencies',
      },
      {
        'icon': Icons.bug_report_rounded,
        'label': '🔍 Flutter Analyze',
        'cmd': 'flutter analyze',
        'color': const Color(0xFFFFCB6B),
        'desc': 'Kiểm tra lỗi code trong project',
      },
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      isScrollControlled: true,
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.55,
          maxChildSize: 0.8,
          minChildSize: 0.3,
          builder: (_, scrollController) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 8),
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  child: Row(
                    children: [
                      Icon(Icons.rocket_launch_rounded,
                          color: Color(0xFF6C63FF), size: 22),
                      SizedBox(width: 8),
                      Text(
                        'Build & Run',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    itemCount: buildOptions.length,
                    itemBuilder: (_, index) {
                      final opt = buildOptions[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              Navigator.pop(ctx);
                              final cmd = opt['cmd'] as String;
                              if (cmd == '__open_browser__') {
                                // Build web then open browser
                                ide.runTerminalCommand(
                                    'flutter build web --release && echo "BUILD_DONE"');
                                ide.openBrowser(
                                    'http://${ide.serverIp}:8080');
                              } else {
                                // Switch to Terminal tab and run command
                                ide.setTab(3);
                                ide.runTerminalCommand(cmd);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: (opt['color'] as Color)
                                    .withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: (opt['color'] as Color)
                                      .withValues(alpha: 0.15),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    opt['icon'] as IconData,
                                    color: opt['color'] as Color,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          opt['label'] as String,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          opt['desc'] as String,
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.4),
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.play_arrow_rounded,
                                    color: (opt['color'] as Color)
                                        .withValues(alpha: 0.6),
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showConnectionSheet(BuildContext context, IdeProvider ide) {
    _ipController.text = ide.serverIp;
    _portController.text = ide.serverPort.toString();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1A2E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '🔗 Server Connection',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              _buildField('IP', _ipController, 'localhost'),
              const SizedBox(height: 10),
              _buildField('Port', _portController, '3000'),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    final ip = _ipController.text.trim();
                    final port =
                        int.tryParse(_portController.text.trim()) ?? 3000;
                    ide.setServerConfig(ip, port);
                    ide.connect();
                    Navigator.pop(ctx);
                  },
                  icon: Icon(ide.isConnected ? Icons.refresh : Icons.link),
                  label: Text(ide.isConnected ? 'Kết nối lại' : 'Kết nối'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Chạy "node server/server.js" trên máy tính',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.35),
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildField(
    String label,
    TextEditingController controller,
    String hint,
  ) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF00E5FF), fontSize: 13),
        hintText: hint,
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.2)),
        filled: true,
        fillColor: const Color(0xFF0D0D1A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withValues(alpha: 0.2),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: const Color(0xFF00E5FF).withValues(alpha: 0.15),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF00E5FF)),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
      ),
    );
  }
}
