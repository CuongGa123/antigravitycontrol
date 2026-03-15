import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/ide_provider.dart';

class FileExplorer extends StatelessWidget {
  const FileExplorer({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<IdeProvider>(
      builder: (context, ide, child) {
        if (!ide.isConnected) {
          return _buildDisconnected(context);
        }

        return Column(
          children: [
            // Path bar
            _buildPathBar(context, ide),

            // File list
            Expanded(
              child: ide.files.isEmpty
                  ? const Center(
                      child: Text(
                        'Thư mục trống',
                        style: TextStyle(color: Colors.white38),
                      ),
                    )
                  : ListView.builder(
                      itemCount: ide.files.length,
                      itemBuilder: (context, index) {
                        final file = ide.files[index];
                        return _buildFileItem(context, ide, file);
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPathBar(BuildContext context, IdeProvider ide) {
    final pathLabel = ide.currentPath == '.'
        ? 'Máy tính'
        : '/${ide.currentPath}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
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
          // Back button
          if (ide.currentPath != '.')
            GestureDetector(
              onTap: () => ide.navigateBack(),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A2E),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new,
                  color: Color(0xFF00E5FF),
                  size: 14,
                ),
              ),
            ),
          if (ide.currentPath != '.') const SizedBox(width: 6),

          // Home button
          GestureDetector(
            onTap: () => ide.navigateToRoot(),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A2E),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.home_rounded,
                color: Color(0xFF00E5FF),
                size: 14,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Current path
          Expanded(
            child: Text(
              pathLabel,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 12,
                fontFamily: 'monospace',
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),

          // Refresh
          GestureDetector(
            onTap: () => ide.listFiles(),
            child: const Icon(Icons.refresh, color: Colors.white38, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildFileItem(BuildContext context, IdeProvider ide, dynamic file) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          if (file.isDirectory) {
            ide.navigateTo(file.path);
          } else {
            ide.openFile(file.path);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
            ),
          ),
          child: Row(
            children: [
              Text(file.icon, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.name,
                      style: TextStyle(
                        color: file.isDirectory
                            ? const Color(0xFF00E5FF)
                            : Colors.white.withValues(alpha: 0.9),
                        fontSize: 14,
                        fontWeight: file.isDirectory
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                    if (!file.isDirectory && file.language != null)
                      Text(
                        '${file.language} · ${file.sizeFormatted}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.3),
                          fontSize: 11,
                        ),
                      ),
                    if (file.isDirectory && file.childCount != null)
                      Text(
                        '${file.childCount} items',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.3),
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                file.isDirectory
                    ? Icons.chevron_right
                    : Icons.open_in_new_rounded,
                color: Colors.white24,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDisconnected(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.cloud_off_rounded,
            color: Colors.white.withValues(alpha: 0.3),
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(
            'Chưa kết nối server',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.5),
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Nhấn ⚙️ để cấu hình kết nối',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.3),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
