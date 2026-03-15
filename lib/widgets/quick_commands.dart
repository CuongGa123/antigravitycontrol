import 'package:flutter/material.dart';

class QuickCommands extends StatelessWidget {
  final Function(String) onCommand;

  const QuickCommands({super.key, required this.onCommand});

  static const List<Map<String, String>> commands = [
    {'emoji': '⚡', 'label': 'Bật nguồn', 'cmd': 'bật nguồn'},
    {'emoji': '🔴', 'label': 'Tắt nguồn', 'cmd': 'tắt nguồn'},
    {'emoji': '📊', 'label': 'Trạng thái', 'cmd': 'trạng thái'},
    {'emoji': '📈', 'label': 'Tăng CS', 'cmd': 'tăng công suất'},
    {'emoji': '📉', 'label': 'Giảm CS', 'cmd': 'giảm công suất'},
    {'emoji': '🚀', 'label': 'Bay lên', 'cmd': 'bay lên'},
    {'emoji': '🪂', 'label': 'Hạ xuống', 'cmd': 'hạ xuống'},
    {'emoji': '🛡️', 'label': 'Khiên', 'cmd': 'kích hoạt khiên'},
    {'emoji': '🤖', 'label': 'Tự động', 'cmd': 'chế độ tự động'},
    {'emoji': '⚔️', 'label': 'Chiến đấu', 'cmd': 'chế độ chiến đấu'},
    {'emoji': '👻', 'label': 'Tàng hình', 'cmd': 'chế độ tàng hình'},
    {'emoji': '🚨', 'label': 'SOS', 'cmd': 'khẩn cấp'},
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      margin: const EdgeInsets.only(bottom: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemCount: commands.length,
        itemBuilder: (context, index) {
          final cmd = commands[index];
          final isEmergency = cmd['cmd'] == 'khẩn cấp';

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onCommand(cmd['cmd']!),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: isEmergency
                        ? const LinearGradient(
                            colors: [Color(0xFFFF1744), Color(0xFFD50000)],
                          )
                        : null,
                    color: isEmergency ? null : const Color(0xFF1A1A2E),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isEmergency
                          ? const Color(0xFFFF1744)
                          : const Color(0xFF00E5FF).withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(cmd['emoji']!, style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 4),
                      Text(
                        cmd['label']!,
                        style: TextStyle(
                          color: isEmergency
                              ? Colors.white
                              : const Color(0xFF00E5FF),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
