// AntiGravity AI Agent
// Manages system state and generates intelligent responses

const { parseCommand, getAvailableCommands } = require('./commands');

const DIRECTIONS_VI = {
  'bắc': 'Bắc', 'nam': 'Nam', 'đông': 'Đông', 'tây': 'Tây',
  'đông bắc': 'Đông Bắc', 'đông nam': 'Đông Nam',
  'tây bắc': 'Tây Bắc', 'tây nam': 'Tây Nam',
  'north': 'Bắc', 'south': 'Nam', 'east': 'Đông', 'west': 'Tây',
  'northeast': 'Đông Bắc', 'northwest': 'Tây Bắc',
  'southeast': 'Đông Nam', 'southwest': 'Tây Nam',
  'trái': null, 'phải': null, 'left': null, 'right': null
};

class AntiGravityAgent {
  constructor() {
    this.state = {
      power: false,
      powerLevel: 0,        // 0-100
      altitude: 0,          // meters
      targetAltitude: 0,
      speed: 0,             // km/h
      maxSpeed: 500,
      direction: 'Bắc',
      heading: 0,           // degrees
      shield: false,
      shieldStrength: 100,
      mode: 'manual',       // manual, auto, stealth, combat
      fuel: 100,            // percentage
      hull: 100,            // percentage
      temperature: 22,      // celsius
      gravity: 9.81,        // m/s²
      antiGravityField: 0,  // percentage
      thrusterOutput: 0,    // percentage
      systemStatus: 'offline',
      lastCommand: null,
      uptime: 0
    };

    this.logs = [];
    this.startTime = Date.now();
  }

  getState() {
    return {
      ...this.state,
      uptime: Math.floor((Date.now() - this.startTime) / 1000)
    };
  }

  addLog(message, type = 'info') {
    const entry = {
      timestamp: new Date().toISOString(),
      message,
      type
    };
    this.logs.push(entry);
    if (this.logs.length > 100) this.logs.shift();
    return entry;
  }

  processMessage(text) {
    const command = parseCommand(text);
    this.state.lastCommand = command.id;

    const handler = this.commandHandlers[command.id];
    if (handler) {
      return handler.call(this, command);
    }

    return this.handleChat(text);
  }

  get commandHandlers() {
    return {
      'POWER_ON': (cmd) => this.handlePowerOn(),
      'POWER_OFF': (cmd) => this.handlePowerOff(),
      'POWER_INCREASE': (cmd) => this.handlePowerChange(10),
      'POWER_DECREASE': (cmd) => this.handlePowerChange(-10),
      'SET_POWER': (cmd) => this.handleSetPower(parseInt(cmd.param)),
      'SET_ALTITUDE': (cmd) => this.handleSetAltitude(parseInt(cmd.param)),
      'ALTITUDE_UP': (cmd) => this.handleAltitudeChange(100),
      'ALTITUDE_DOWN': (cmd) => this.handleAltitudeChange(-100),
      'SET_DIRECTION': (cmd) => this.handleSetDirection(cmd.param),
      'SET_SPEED': (cmd) => this.handleSetSpeed(parseInt(cmd.param)),
      'SPEED_UP': (cmd) => this.handleSpeedChange(50),
      'SPEED_DOWN': (cmd) => this.handleSpeedChange(-50),
      'SHIELD_ON': (cmd) => this.handleShield(true),
      'SHIELD_OFF': (cmd) => this.handleShield(false),
      'AUTO_MODE': (cmd) => this.handleMode('auto'),
      'MANUAL_MODE': (cmd) => this.handleMode('manual'),
      'STEALTH_MODE': (cmd) => this.handleMode('stealth'),
      'COMBAT_MODE': (cmd) => this.handleMode('combat'),
      'STATUS': (cmd) => this.handleStatus(),
      'HELP': (cmd) => this.handleHelp(),
      'EMERGENCY_STOP': (cmd) => this.handleEmergency(),
      'CHAT': (cmd) => this.handleChat(cmd.raw)
    };
  }

  handlePowerOn() {
    if (this.state.power) {
      return this.reply('⚡ Hệ thống đã được bật sẵn. Công suất hiện tại: ' + this.state.powerLevel + '%', 'warning');
    }
    this.state.power = true;
    this.state.powerLevel = 20;
    this.state.systemStatus = 'online';
    this.state.antiGravityField = 15;
    this.state.thrusterOutput = 10;
    this.addLog('System powered on', 'system');
    return this.reply(
      '🟢 **HỆ THỐNG KHỞI ĐỘNG THÀNH CÔNG**\n\n' +
      '```\n' +
      '┌─────────────────────────┐\n' +
      '│ ⚡ Nguồn:      BẬT     │\n' +
      '│ 📊 Công suất:  20%     │\n' +
      '│ 🔋 Nhiên liệu: 100%   │\n' +
      '│ 🌡️  Nhiệt độ:  22°C    │\n' +
      '│ 🛡️  Khiên:      TẮT    │\n' +
      '└─────────────────────────┘\n' +
      '```\n\n' +
      'Tất cả hệ thống phụ đã sẵn sàng. Chờ lệnh điều khiển.',
      'success'
    );
  }

  handlePowerOff() {
    if (!this.state.power) {
      return this.reply('⚫ Hệ thống đã tắt.', 'warning');
    }
    this.state.power = false;
    this.state.powerLevel = 0;
    this.state.altitude = 0;
    this.state.speed = 0;
    this.state.shield = false;
    this.state.antiGravityField = 0;
    this.state.thrusterOutput = 0;
    this.state.systemStatus = 'offline';
    this.state.mode = 'manual';
    this.addLog('System powered off', 'system');
    return this.reply(
      '🔴 **HỆ THỐNG ĐÃ TẮT**\n\n' +
      'Trường phản trọng lực đã ngắt. Tất cả hệ thống đã dừng hoạt động.\n' +
      'Gửi lệnh "bật nguồn" để khởi động lại.',
      'info'
    );
  }

  handlePowerChange(delta) {
    if (!this.state.power) {
      return this.reply('⚠️ Hệ thống chưa được bật. Gửi "bật nguồn" trước.', 'error');
    }
    const oldLevel = this.state.powerLevel;
    this.state.powerLevel = Math.max(0, Math.min(100, this.state.powerLevel + delta));
    this.state.antiGravityField = Math.round(this.state.powerLevel * 0.85);
    this.state.thrusterOutput = Math.round(this.state.powerLevel * 0.7);

    if (this.state.powerLevel === 0) {
      return this.handlePowerOff();
    }

    const direction = delta > 0 ? '📈 TĂNG' : '📉 GIẢM';
    this.addLog(`Power changed: ${oldLevel}% → ${this.state.powerLevel}%`, 'system');
    return this.reply(
      `${direction} **Công suất: ${oldLevel}% → ${this.state.powerLevel}%**\n\n` +
      `• Trường AntiGravity: ${this.state.antiGravityField}%\n` +
      `• Đầu ra Thruster: ${this.state.thrusterOutput}%`,
      'success'
    );
  }

  handleSetPower(level) {
    if (!this.state.power) {
      return this.reply('⚠️ Hệ thống chưa được bật. Gửi "bật nguồn" trước.', 'error');
    }
    if (isNaN(level) || level < 0 || level > 100) {
      return this.reply('⚠️ Mức công suất phải từ 0 đến 100.', 'error');
    }
    const oldLevel = this.state.powerLevel;
    this.state.powerLevel = level;
    this.state.antiGravityField = Math.round(level * 0.85);
    this.state.thrusterOutput = Math.round(level * 0.7);
    this.addLog(`Power set to ${level}%`, 'system');
    return this.reply(
      `⚡ **Công suất đặt: ${level}%** (trước: ${oldLevel}%)\n\n` +
      `• Trường AntiGravity: ${this.state.antiGravityField}%\n` +
      `• Đầu ra Thruster: ${this.state.thrusterOutput}%`,
      'success'
    );
  }

  handleSetAltitude(alt) {
    if (!this.state.power) {
      return this.reply('⚠️ Hệ thống chưa được bật. Gửi "bật nguồn" trước.', 'error');
    }
    if (isNaN(alt) || alt < 0 || alt > 50000) {
      return this.reply('⚠️ Độ cao phải từ 0 đến 50,000m.', 'error');
    }
    const oldAlt = this.state.altitude;
    this.state.altitude = alt;
    this.state.targetAltitude = alt;

    // Auto-adjust power based on altitude
    if (alt > 10000) {
      this.state.powerLevel = Math.max(this.state.powerLevel, 70);
    } else if (alt > 5000) {
      this.state.powerLevel = Math.max(this.state.powerLevel, 50);
    }

    this.addLog(`Altitude set to ${alt}m`, 'navigation');
    const emoji = alt > oldAlt ? '🚀' : '🪂';
    return this.reply(
      `${emoji} **Độ cao: ${oldAlt}m → ${alt}m**\n\n` +
      `• Công suất tự điều chỉnh: ${this.state.powerLevel}%\n` +
      `• Trọng lực hiệu dụng: ${(this.state.gravity * (1 - this.state.antiGravityField/100)).toFixed(2)} m/s²`,
      'success'
    );
  }

  handleAltitudeChange(delta) {
    if (!this.state.power) {
      return this.reply('⚠️ Hệ thống chưa được bật. Gửi "bật nguồn" trước.', 'error');
    }
    const newAlt = Math.max(0, Math.min(50000, this.state.altitude + delta));
    return this.handleSetAltitude(newAlt);
  }

  handleSetDirection(dir) {
    if (!this.state.power) {
      return this.reply('⚠️ Hệ thống chưa được bật. Gửi "bật nguồn" trước.', 'error');
    }
    const dirLower = dir.toLowerCase();
    
    // Handle turn left/right
    if (['trái', 'left'].includes(dirLower)) {
      this.state.heading = (this.state.heading - 45 + 360) % 360;
      this.addLog(`Turned left, heading: ${this.state.heading}°`, 'navigation');
      return this.reply(`↩️ **Quay trái** — Hướng: ${this.state.heading}°`, 'success');
    }
    if (['phải', 'right'].includes(dirLower)) {
      this.state.heading = (this.state.heading + 45) % 360;
      this.addLog(`Turned right, heading: ${this.state.heading}°`, 'navigation');
      return this.reply(`↪️ **Quay phải** — Hướng: ${this.state.heading}°`, 'success');
    }

    const dirName = DIRECTIONS_VI[dirLower] || dir;
    const headings = {
      'Bắc': 0, 'Đông Bắc': 45, 'Đông': 90, 'Đông Nam': 135,
      'Nam': 180, 'Tây Nam': 225, 'Tây': 270, 'Tây Bắc': 315
    };
    this.state.direction = dirName;
    this.state.heading = headings[dirName] || 0;
    this.addLog(`Direction set to ${dirName}`, 'navigation');
    return this.reply(`🧭 **Hướng: ${dirName}** (${this.state.heading}°)`, 'success');
  }

  handleSetSpeed(spd) {
    if (!this.state.power) {
      return this.reply('⚠️ Hệ thống chưa được bật. Gửi "bật nguồn" trước.', 'error');
    }
    if (isNaN(spd) || spd < 0 || spd > this.state.maxSpeed) {
      return this.reply(`⚠️ Tốc độ phải từ 0 đến ${this.state.maxSpeed} km/h.`, 'error');
    }
    const oldSpeed = this.state.speed;
    this.state.speed = spd;
    this.addLog(`Speed set to ${spd} km/h`, 'navigation');
    return this.reply(`🏎️ **Tốc độ: ${oldSpeed} → ${spd} km/h**`, 'success');
  }

  handleSpeedChange(delta) {
    if (!this.state.power) {
      return this.reply('⚠️ Hệ thống chưa được bật. Gửi "bật nguồn" trước.', 'error');
    }
    const newSpeed = Math.max(0, Math.min(this.state.maxSpeed, this.state.speed + delta));
    return this.handleSetSpeed(newSpeed);
  }

  handleShield(on) {
    if (!this.state.power) {
      return this.reply('⚠️ Hệ thống chưa được bật. Gửi "bật nguồn" trước.', 'error');
    }
    if (on && this.state.shield) {
      return this.reply('🛡️ Khiên bảo vệ đã được kích hoạt sẵn. Sức mạnh: ' + this.state.shieldStrength + '%', 'warning');
    }
    if (!on && !this.state.shield) {
      return this.reply('🛡️ Khiên bảo vệ đã tắt.', 'warning');
    }
    this.state.shield = on;
    if (on) {
      this.state.shieldStrength = 100;
      this.state.powerLevel = Math.min(100, this.state.powerLevel + 10);
      this.addLog('Shield activated', 'defense');
      return this.reply(
        '🛡️ **KHIÊN BẢO VỆ KÍCH HOẠT**\n\n' +
        `• Sức mạnh khiên: ${this.state.shieldStrength}%\n` +
        `• Công suất tăng lên: ${this.state.powerLevel}%\n` +
        '• Trạng thái: Đang bảo vệ toàn diện',
        'success'
      );
    } else {
      this.addLog('Shield deactivated', 'defense');
      return this.reply('🔓 Khiên bảo vệ đã **tắt**. Hệ thống không được bảo vệ.', 'warning');
    }
  }

  handleMode(mode) {
    if (!this.state.power) {
      return this.reply('⚠️ Hệ thống chưa được bật. Gửi "bật nguồn" trước.', 'error');
    }
    const modeNames = {
      'auto': { vi: 'Tự động', emoji: '🤖', desc: 'AI điều khiển hoàn toàn. Hệ thống sẽ tự tối ưu tất cả thông số.' },
      'manual': { vi: 'Thủ công', emoji: '🎮', desc: 'Bạn điều khiển trực tiếp tất cả thông số.' },
      'stealth': { vi: 'Tàng hình', emoji: '👻', desc: 'Giảm phát xạ nhiệt, tín hiệu radar tối thiểu, công suất giảm 30%.' },
      'combat': { vi: 'Chiến đấu', emoji: '⚔️', desc: 'Công suất tối đa, khiên tự động, phản ứng nhanh.' }
    };
    const m = modeNames[mode];
    this.state.mode = mode;

    if (mode === 'stealth') {
      this.state.powerLevel = Math.round(this.state.powerLevel * 0.7);
    } else if (mode === 'combat') {
      this.state.powerLevel = Math.min(100, this.state.powerLevel + 30);
      this.state.shield = true;
      this.state.shieldStrength = 100;
    }

    this.addLog(`Mode changed to ${mode}`, 'system');
    return this.reply(
      `${m.emoji} **Chế độ: ${m.vi}**\n\n${m.desc}\n\nCông suất hiện tại: ${this.state.powerLevel}%`,
      'success'
    );
  }

  handleStatus() {
    const uptime = Math.floor((Date.now() - this.startTime) / 1000);
    const h = Math.floor(uptime / 3600);
    const min = Math.floor((uptime % 3600) / 60);
    const sec = uptime % 60;

    const modeEmoji = { manual: '🎮', auto: '🤖', stealth: '👻', combat: '⚔️' };
    const modeVI = { manual: 'Thủ công', auto: 'Tự động', stealth: 'Tàng hình', combat: 'Chiến đấu' };

    return this.reply(
      '📊 **BÁO CÁO TRẠNG THÁI HỆ THỐNG**\n\n' +
      '```\n' +
      '╔══════════════════════════════╗\n' +
      `║ ⚡ Nguồn:       ${this.state.power ? '🟢 BẬT' : '🔴 TẮT'}       ║\n` +
      `║ 📊 Công suất:   ${String(this.state.powerLevel).padStart(3)}%        ║\n` +
      `║ 🔋 Nhiên liệu:  ${String(this.state.fuel).padStart(3)}%        ║\n` +
      `║ 🛡️  Khiên:       ${this.state.shield ? '🟢 BẬT ' + this.state.shieldStrength + '%' : '🔴 TẮT'}   ║\n` +
      '╠══════════════════════════════╣\n' +
      `║ 🏔️  Độ cao:      ${String(this.state.altitude).padStart(5)}m     ║\n` +
      `║ 🏎️  Tốc độ:      ${String(this.state.speed).padStart(3)} km/h   ║\n` +
      `║ 🧭 Hướng:       ${this.state.direction.padEnd(10)}   ║\n` +
      `║ 📐 Heading:     ${String(this.state.heading).padStart(3)}°        ║\n` +
      '╠══════════════════════════════╣\n' +
      `║ ${modeEmoji[this.state.mode]} Chế độ:     ${modeVI[this.state.mode].padEnd(10)}   ║\n` +
      `║ 🌡️  Nhiệt độ:    ${String(this.state.temperature).padStart(3)}°C       ║\n` +
      `║ 🌀 AntiGravity:  ${String(this.state.antiGravityField).padStart(3)}%       ║\n` +
      `║ 🚀 Thruster:     ${String(this.state.thrusterOutput).padStart(3)}%       ║\n` +
      `║ ⏱️  Thời gian: ${String(h).padStart(2,'0')}:${String(min).padStart(2,'0')}:${String(sec).padStart(2,'0')}      ║\n` +
      '╚══════════════════════════════╝\n' +
      '```',
      'info'
    );
  }

  handleHelp() {
    return this.reply(
      '📖 **LỆNH ĐIỀU KHIỂN ANTIGRAVITY**\n\n' +
      '**⚡ Nguồn:**\n' +
      '• `bật nguồn` / `tắt nguồn`\n' +
      '• `tăng công suất` / `giảm công suất`\n' +
      '• `đặt công suất 80`\n\n' +
      '**🏔️ Độ cao:**\n' +
      '• `bay lên` / `hạ xuống`\n' +
      '• `đặt độ cao 1000m`\n\n' +
      '**🧭 Di chuyển:**\n' +
      '• `hướng bắc/nam/đông/tây`\n' +
      '• `tăng tốc` / `giảm tốc`\n' +
      '• `đặt tốc độ 200`\n\n' +
      '**🛡️ Phòng thủ:**\n' +
      '• `kích hoạt khiên` / `tắt khiên`\n\n' +
      '**🎮 Chế độ:**\n' +
      '• `chế độ tự động` / `thủ công`\n' +
      '• `chế độ tàng hình` / `chiến đấu`\n\n' +
      '**📊 Thông tin:**\n' +
      '• `trạng thái` — Xem tất cả thông số\n' +
      '• `trợ giúp` — Hiển thị menu này\n\n' +
      '**🚨 Khẩn cấp:**\n' +
      '• `khẩn cấp` / `sos` — Dừng mọi thứ',
      'info'
    );
  }

  handleEmergency() {
    this.state.power = false;
    this.state.powerLevel = 0;
    this.state.speed = 0;
    this.state.shield = false;
    this.state.antiGravityField = 0;
    this.state.thrusterOutput = 0;
    this.state.systemStatus = 'emergency';
    this.state.mode = 'manual';
    // Gentle descent instead of crash
    this.state.altitude = Math.max(0, this.state.altitude - 50);
    this.addLog('EMERGENCY STOP ACTIVATED', 'emergency');
    return this.reply(
      '🚨🚨🚨 **DỪNG KHẨN CẤP** 🚨🚨🚨\n\n' +
      '```\n' +
      '⚠️  TẤT CẢ HỆ THỐNG ĐÃ DỪNG\n' +
      '⚠️  TRƯỜNG ANTIGRAVITY: TẮT\n' +
      '⚠️  KHIÊN: TẮT\n' +
      '⚠️  CHẾ ĐỘ: HẠ CÁNH KHẨN CẤP\n' +
      '```\n\n' +
      'Hệ thống đang thực hiện hạ cánh khẩn cấp.\nGửi "bật nguồn" để khởi động lại sau khi an toàn.',
      'emergency'
    );
  }

  handleChat(text) {
    const greetings = [/xin chào/i, /hello/i, /hi/i, /chào/i, /hey/i];
    const thanks = [/cảm ơn/i, /thank/i, /thanks/i];
    const whoAreYou = [/bạn là ai/i, /who are you/i, /tên gì/i, /giới thiệu/i];

    for (const p of greetings) {
      if (p.test(text)) {
        return this.reply(
          '👋 Xin chào! Tôi là **AG-AI**, trợ lý điều khiển hệ thống AntiGravity.\n\n' +
          'Tôi có thể giúp bạn:\n' +
          '• Điều khiển nguồn, công suất, độ cao\n' +
          '• Di chuyển và định hướng\n' +
          '• Quản lý khiên bảo vệ\n' +
          '• Chuyển đổi chế độ hoạt động\n\n' +
          'Gửi "trợ giúp" để xem danh sách đầy đủ các lệnh!',
          'info'
        );
      }
    }

    for (const p of thanks) {
      if (p.test(text)) {
        return this.reply('🤝 Rất vui được hỗ trợ! Luôn sẵn sàng nhận lệnh tiếp theo.', 'info');
      }
    }

    for (const p of whoAreYou) {
      if (p.test(text)) {
        return this.reply(
          '🤖 Tôi là **AG-AI (AntiGravity Artificial Intelligence)**\n\n' +
          '• **Phiên bản:** v2.0\n' +
          '• **Nhiệm vụ:** Điều khiển hệ thống AntiGravity\n' +
          '• **Khả năng:** Xử lý lệnh tiếng Việt & English\n' +
          '• **Trạng thái:** ' + (this.state.power ? '🟢 Đang hoạt động' : '🔴 Chờ khởi động'),
          'info'
        );
      }
    }

    // Default contextual response
    const status = this.state.power ? 'đang hoạt động' : 'đang tắt';
    return this.reply(
      `💬 Tôi hiểu tin nhắn của bạn, nhưng đó không phải là lệnh điều khiển.\n\n` +
      `Hệ thống hiện ${status}. Gửi "trợ giúp" để xem các lệnh có sẵn, ` +
      `hoặc gửi "trạng thái" để kiểm tra hệ thống.`,
      'info'
    );
  }

  reply(message, type = 'info') {
    return {
      type: 'agent_response',
      message,
      messageType: type,
      state: this.getState(),
      timestamp: new Date().toISOString()
    };
  }
}

module.exports = AntiGravityAgent;
