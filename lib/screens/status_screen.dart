import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/chat_provider.dart';
import '../widgets/status_card.dart';

class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ChatProvider>(
      builder: (context, provider, child) {
        final s = provider.status;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // System Status Header
              _buildSystemHeader(s, provider.isConnected),
              const SizedBox(height: 20),

              // Power & Energy Section
              _sectionTitle('⚡ Nguồn & Năng lượng'),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.5,
                children: [
                  StatusCard(
                    emoji: '⚡',
                    label: 'NGUỒN',
                    value: s.power ? 'BẬT' : 'TẮT',
                    color: s.power
                        ? const Color(0xFF00E676)
                        : const Color(0xFFFF5252),
                  ),
                  StatusCard(
                    emoji: '📊',
                    label: 'CÔNG SUẤT',
                    value: '${s.powerLevel}%',
                    color: const Color(0xFF00E5FF),
                    progress: s.powerLevel / 100,
                  ),
                  StatusCard(
                    emoji: '🔋',
                    label: 'NHIÊN LIỆU',
                    value: '${s.fuel}%',
                    color: s.fuel > 30
                        ? const Color(0xFF00E676)
                        : const Color(0xFFFF5252),
                    progress: s.fuel / 100,
                  ),
                  StatusCard(
                    emoji: '🌡️',
                    label: 'NHIỆT ĐỘ',
                    value: '${s.temperature}°C',
                    color: const Color(0xFFFFD740),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Navigation Section
              _sectionTitle('🧭 Điều hướng'),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.5,
                children: [
                  StatusCard(
                    emoji: '🏔️',
                    label: 'ĐỘ CAO',
                    value: '${s.altitude}m',
                    color: const Color(0xFF82B1FF),
                  ),
                  StatusCard(
                    emoji: '🏎️',
                    label: 'TỐC ĐỘ',
                    value: '${s.speed} km/h',
                    color: const Color(0xFFB388FF),
                  ),
                  StatusCard(
                    emoji: '🧭',
                    label: 'HƯỚNG',
                    value: '${s.direction} (${s.heading}°)',
                    color: const Color(0xFF80CBC4),
                  ),
                  StatusCard(
                    emoji: s.modeEmoji,
                    label: 'CHẾ ĐỘ',
                    value: s.modeDisplayName,
                    color: const Color(0xFFCE93D8),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // AntiGravity Section
              _sectionTitle('🌀 Hệ thống AntiGravity'),
              const SizedBox(height: 10),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.5,
                children: [
                  StatusCard(
                    emoji: '🌀',
                    label: 'TRƯỜNG AG',
                    value: '${s.antiGravityField}%',
                    color: const Color(0xFF6C63FF),
                    progress: s.antiGravityField / 100,
                  ),
                  StatusCard(
                    emoji: '🚀',
                    label: 'THRUSTER',
                    value: '${s.thrusterOutput}%',
                    color: const Color(0xFFFF6E40),
                    progress: s.thrusterOutput / 100,
                  ),
                  StatusCard(
                    emoji: '🛡️',
                    label: 'KHIÊN',
                    value: s.shield ? '${s.shieldStrength}%' : 'TẮT',
                    color: s.shield
                        ? const Color(0xFF00E5FF)
                        : const Color(0xFFFF5252),
                    progress: s.shield ? s.shieldStrength / 100 : null,
                  ),
                  StatusCard(
                    emoji: '🏗️',
                    label: 'THÂN VỎ',
                    value: '${s.hull}%',
                    color: s.hull > 50
                        ? const Color(0xFF00E676)
                        : const Color(0xFFFFD740),
                    progress: s.hull / 100,
                  ),
                ],
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSystemHeader(dynamic s, bool connected) {
    final statusColor = !connected
        ? const Color(0xFFFF5252)
        : s.power
        ? const Color(0xFF00E676)
        : const Color(0xFFFFD740);
    final statusText = !connected
        ? 'Mất kết nối'
        : s.power
        ? 'Đang hoạt động'
        : 'Chờ khởi động';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFF1A1A2E), statusColor.withValues(alpha: 0.1)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: statusColor.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [
                  statusColor.withValues(alpha: 0.3),
                  statusColor.withValues(alpha: 0.1),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: statusColor.withValues(alpha: 0.3),
                  blurRadius: 16,
                ),
              ],
            ),
            child: Icon(
              Icons.rocket_launch_rounded,
              color: statusColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AntiGravity System',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Uptime: ${s.uptimeFormatted}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: Colors.white.withValues(alpha: 0.7),
        fontSize: 15,
        fontWeight: FontWeight.bold,
        letterSpacing: 0.5,
      ),
    );
  }
}
