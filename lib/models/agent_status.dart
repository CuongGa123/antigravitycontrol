class AgentStatus {
  final bool power;
  final int powerLevel;
  final int altitude;
  final int speed;
  final String direction;
  final int heading;
  final bool shield;
  final int shieldStrength;
  final String mode;
  final int fuel;
  final int hull;
  final int temperature;
  final double gravity;
  final int antiGravityField;
  final int thrusterOutput;
  final String systemStatus;
  final int uptime;

  AgentStatus({
    this.power = false,
    this.powerLevel = 0,
    this.altitude = 0,
    this.speed = 0,
    this.direction = 'Bắc',
    this.heading = 0,
    this.shield = false,
    this.shieldStrength = 100,
    this.mode = 'manual',
    this.fuel = 100,
    this.hull = 100,
    this.temperature = 22,
    this.gravity = 9.81,
    this.antiGravityField = 0,
    this.thrusterOutput = 0,
    this.systemStatus = 'offline',
    this.uptime = 0,
  });

  factory AgentStatus.fromJson(Map<String, dynamic> json) {
    return AgentStatus(
      power: json['power'] ?? false,
      powerLevel: (json['powerLevel'] ?? 0).toInt(),
      altitude: (json['altitude'] ?? 0).toInt(),
      speed: (json['speed'] ?? 0).toInt(),
      direction: json['direction'] ?? 'Bắc',
      heading: (json['heading'] ?? 0).toInt(),
      shield: json['shield'] ?? false,
      shieldStrength: (json['shieldStrength'] ?? 100).toInt(),
      mode: json['mode'] ?? 'manual',
      fuel: (json['fuel'] ?? 100).toInt(),
      hull: (json['hull'] ?? 100).toInt(),
      temperature: (json['temperature'] ?? 22).toInt(),
      gravity: (json['gravity'] ?? 9.81).toDouble(),
      antiGravityField: (json['antiGravityField'] ?? 0).toInt(),
      thrusterOutput: (json['thrusterOutput'] ?? 0).toInt(),
      systemStatus: json['systemStatus'] ?? 'offline',
      uptime: (json['uptime'] ?? 0).toInt(),
    );
  }

  String get modeDisplayName {
    switch (mode) {
      case 'auto':
        return 'Tự động';
      case 'stealth':
        return 'Tàng hình';
      case 'combat':
        return 'Chiến đấu';
      default:
        return 'Thủ công';
    }
  }

  String get modeEmoji {
    switch (mode) {
      case 'auto':
        return '🤖';
      case 'stealth':
        return '👻';
      case 'combat':
        return '⚔️';
      default:
        return '🎮';
    }
  }

  String get uptimeFormatted {
    final h = uptime ~/ 3600;
    final m = (uptime % 3600) ~/ 60;
    final s = uptime % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}
