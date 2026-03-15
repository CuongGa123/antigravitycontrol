// AntiGravity Command Definitions & Parser
// Supports both Vietnamese and English commands

const COMMAND_PATTERNS = [
  // Power commands
  {
    id: 'POWER_ON',
    patterns: [/bật nguồn/i, /bật máy/i, /khởi động/i, /power on/i, /start/i, /turn on/i],
    description: 'Bật nguồn hệ thống',
    category: 'power'
  },
  {
    id: 'POWER_OFF',
    patterns: [/tắt nguồn/i, /tắt máy/i, /dừng/i, /power off/i, /stop/i, /turn off/i, /shutdown/i],
    description: 'Tắt nguồn hệ thống',
    category: 'power'
  },

  // Power level commands
  {
    id: 'POWER_INCREASE',
    patterns: [/tăng công suất/i, /tăng nguồn/i, /increase power/i, /power up/i, /more power/i],
    description: 'Tăng công suất',
    category: 'power'
  },
  {
    id: 'POWER_DECREASE',
    patterns: [/giảm công suất/i, /giảm nguồn/i, /decrease power/i, /power down/i, /less power/i],
    description: 'Giảm công suất',
    category: 'power'
  },
  {
    id: 'SET_POWER',
    patterns: [/(?:đặt|set)\s*(?:công suất|power)\s*(?:ở mức\s*)?(\d+)/i],
    description: 'Đặt mức công suất',
    category: 'power',
    hasParam: true
  },

  // Altitude commands
  {
    id: 'SET_ALTITUDE',
    patterns: [
      /(?:đặt|set)\s*(?:độ cao|altitude)\s*(?:ở\s*)?(\d+)\s*m?/i,
      /(?:bay|fly)\s*(?:lên|to)\s*(\d+)\s*m?/i,
      /(?:độ cao|altitude)\s*(\d+)\s*m?/i
    ],
    description: 'Đặt độ cao',
    category: 'altitude',
    hasParam: true
  },
  {
    id: 'ALTITUDE_UP',
    patterns: [/bay lên/i, /tăng độ cao/i, /lên cao/i, /ascend/i, /go up/i, /rise/i],
    description: 'Tăng độ cao',
    category: 'altitude'
  },
  {
    id: 'ALTITUDE_DOWN',
    patterns: [/hạ xuống/i, /giảm độ cao/i, /hạ cánh/i, /descend/i, /go down/i, /land/i],
    description: 'Giảm độ cao / Hạ cánh',
    category: 'altitude'
  },

  // Direction commands
  {
    id: 'SET_DIRECTION',
    patterns: [
      /(?:hướng|direction|head|go|bay)\s*(bắc|nam|đông|tây|north|south|east|west|đông bắc|đông nam|tây bắc|tây nam|northeast|northwest|southeast|southwest)/i,
      /(?:quay|turn)\s*(trái|phải|left|right)/i
    ],
    description: 'Đặt hướng di chuyển',
    category: 'navigation',
    hasParam: true
  },

  // Speed commands
  {
    id: 'SET_SPEED',
    patterns: [
      /(?:đặt|set)\s*(?:tốc độ|speed)\s*(?:ở\s*)?(\d+)/i,
      /(?:tốc độ|speed)\s*(\d+)/i
    ],
    description: 'Đặt tốc độ',
    category: 'navigation',
    hasParam: true
  },
  {
    id: 'SPEED_UP',
    patterns: [/tăng tốc/i, /nhanh hơn/i, /speed up/i, /faster/i, /accelerate/i],
    description: 'Tăng tốc',
    category: 'navigation'
  },
  {
    id: 'SPEED_DOWN',
    patterns: [/giảm tốc/i, /chậm lại/i, /slow down/i, /slower/i, /decelerate/i],
    description: 'Giảm tốc',
    category: 'navigation'
  },

  // Shield commands
  {
    id: 'SHIELD_ON',
    patterns: [/(?:bật|kích hoạt|activate)\s*khiên/i, /shield(?:s)?\s*(?:on|up|activate)/i, /raise shield/i],
    description: 'Kích hoạt khiên bảo vệ',
    category: 'defense'
  },
  {
    id: 'SHIELD_OFF',
    patterns: [/(?:tắt|hủy)\s*khiên/i, /shield(?:s)?\s*(?:off|down|deactivate)/i, /lower shield/i],
    description: 'Tắt khiên bảo vệ',
    category: 'defense'
  },

  // Mode commands
  {
    id: 'AUTO_MODE',
    patterns: [/chế độ tự động/i, /auto(?:\s*mode)?/i, /tự động/i, /autopilot/i],
    description: 'Chế độ tự động',
    category: 'mode'
  },
  {
    id: 'MANUAL_MODE',
    patterns: [/chế độ thủ công/i, /manual(?:\s*mode)?/i, /thủ công/i],
    description: 'Chế độ thủ công',
    category: 'mode'
  },
  {
    id: 'STEALTH_MODE',
    patterns: [/chế độ tàng hình/i, /stealth(?:\s*mode)?/i, /tàng hình/i],
    description: 'Chế độ tàng hình',
    category: 'mode'
  },
  {
    id: 'COMBAT_MODE',
    patterns: [/chế độ chiến đấu/i, /combat(?:\s*mode)?/i, /chiến đấu/i],
    description: 'Chế độ chiến đấu',
    category: 'mode'
  },

  // Status commands
  {
    id: 'STATUS',
    patterns: [/trạng thái/i, /status/i, /tình trạng/i, /report/i, /báo cáo/i],
    description: 'Xem trạng thái hệ thống',
    category: 'info'
  },
  {
    id: 'HELP',
    patterns: [/trợ giúp/i, /help/i, /hướng dẫn/i, /commands/i, /lệnh/i],
    description: 'Hiển thị trợ giúp',
    category: 'info'
  },

  // Emergency
  {
    id: 'EMERGENCY_STOP',
    patterns: [/khẩn cấp/i, /emergency/i, /dừng khẩn cấp/i, /emergency stop/i, /sos/i, /mayday/i],
    description: 'Dừng khẩn cấp',
    category: 'emergency'
  }
];

function parseCommand(text) {
  const trimmed = text.trim().toLowerCase();

  for (const cmd of COMMAND_PATTERNS) {
    for (const pattern of cmd.patterns) {
      const match = trimmed.match(pattern);
      if (match) {
        return {
          id: cmd.id,
          category: cmd.category,
          description: cmd.description,
          param: cmd.hasParam && match[1] ? match[1] : null,
          raw: text
        };
      }
    }
  }

  return {
    id: 'CHAT',
    category: 'chat',
    description: 'Trò chuyện tự do',
    param: null,
    raw: text
  };
}

function getAvailableCommands() {
  return COMMAND_PATTERNS.map(cmd => ({
    id: cmd.id,
    description: cmd.description,
    category: cmd.category
  }));
}

module.exports = { parseCommand, getAvailableCommands, COMMAND_PATTERNS };
