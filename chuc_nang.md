# Chức năng hiện có của AntiGravity Control

## 1. Tổng quan

AntiGravity Control là một ứng dụng Flutter đa chức năng hoạt động ở **2 chế độ chính**:

- **AntiGravity Code** — IDE di động kết nối vào workspace trên máy tính qua WebSocket, hỗ trợ duyệt file, xem mã nguồn, chat AI sinh code, và chạy terminal từ xa.
- **AntiGravity Control** — Bảng điều khiển hệ thống AntiGravity qua giao diện chat và dashboard trạng thái real-time.

**Entry point hiện tại:** `IdeScreen` (chế độ AntiGravity Code).

### Kiến trúc giao diện

| Chế độ | Tabs | Provider |
|---|---|---|
| **AntiGravity Code** | `Files` · `AI Chat` · `Code` · `Terminal` | `IdeProvider` |
| **AntiGravity Control** | `Chat` · `Trạng thái` | `ChatProvider` |

---

## 2. Kết nối server

- Cấu hình địa chỉ `IP` và `port` qua bottom sheet.
- Hiển thị trạng thái kết nối (xanh/đỏ) trên AppBar và connection bar.
- Tự động reconnect khi WebSocket bị ngắt.
- Sau khi kết nối, app nhận metadata workspace:
  - Tên project, loại project (`flutter`, `node`, …)
  - Số lượng file và thư mục
- Nhận danh sách AI engine khả dụng từ server.
- Nút ngắt kết nối (`disconnect`) thủ công.
- Hỗ trợ cả chế độ kết nối `localhost` và kết nối LAN qua WiFi.

---

## 3. Quản lý và duyệt file (tab Files)

- Liệt kê file/thư mục trong workspace hiện tại.
- Điều hướng vào thư mục con.
- Quay lại thư mục trước đó (nút back, lưu lịch sử path).
- Trở về thư mục gốc của workspace (nút home).
- Làm mới danh sách file (nút refresh).
- Hiển thị icon theo ngôn ngữ: 🎯 Dart, 📜 JS/TS, 🐍 Python, 🍎 Swift, ☕ Kotlin/Java, 🌐 HTML, 🎨 CSS/SCSS, ⚙️ JSON/YAML, 📝 Markdown, 💻 Shell.
- Hiển thị tên file, ngôn ngữ, dung lượng (format: B/KB/MB).
- Hiển thị số lượng phần tử trong mỗi thư mục (`childCount`).
- Mở file để xem nội dung — tự chuyển sang tab `Code`.
- Hiển thị trạng thái "Chưa kết nối server" khi offline.

---

## 4. Xem mã nguồn (tab Code)

- Hiển thị đường dẫn file đang mở, ngôn ngữ (badge uppercase), số dòng.
- Hiển thị số dòng ở lề trái với separator.
- **Syntax highlighting** đa ngôn ngữ:
  - **Keywords** (tím): `import`, `class`, `extends`, `final`, `const`, `return`, `if`, `else`, `for`, `while`, `async`, `await`, `function`, `let`, `def`, …
  - **Types** (vàng): `int`, `double`, `String`, `bool`, `List`, `Map`, `Widget`, `BuildContext`, `State`, `Future`, …
  - **References** (đỏ): `this`, `super`, `true`, `false`, `null`, `self`
  - **Strings** (xanh lá): chuỗi trong `'...'` và `"..."`
  - **Numbers** (cam): số nguyên và số thực
  - **Comments** (xám nghiêng): `//`, `#`
  - **Annotations**: `@override`, `@required`, …
  - **Built-in** (xanh dương): `require`
- Hỗ trợ cuộn dọc và ngang để xem file dài/rộng.
- Trạng thái trống: hướng dẫn chọn file từ tab Files.

> Lưu ý: viewer hiện tại là chế độ xem, chưa phải editor chỉnh sửa trực tiếp trên mobile.

---

## 5. AI Chat (tab AI Chat)

### 5.1 Engine Selector

- Giao diện chọn engine AI ngay đầu panel.
- Hiển thị card cho mỗi engine gồm: tên, model label, trạng thái khả dụng.
- Hiển thị mô tả engine đang chọn.
- Hiển thị lý do nếu engine chưa sẵn sàng (cảnh báo vàng).
- Chặn gửi tin nhắn nếu engine chưa available.

### 5.2 Chat

- Gửi yêu cầu bằng ngôn ngữ tự nhiên (tiếng Việt hoặc tiếng Anh).
- Có **typing indicator** hiển thị:
  - Trạng thái xử lý chi tiết (`Đang phân tích yêu cầu...`, `Đang chạy Codex IDE...`, `Đang đọc kết quả...`)
  - Tên agent đang xử lý (ví dụ: `Codex IDE`)
  - Model label (ví dụ: `Codex 5.4`, `Opus 4.6`)
- Hiển thị tin nhắn theo dạng bong bóng hội thoại với:
  - Agent label và model label trên mỗi tin nhắn AI
  - Engine ID để phân biệt nguồn gốc
  - Loại tin nhắn: `info`, `success`, `warning`, `error`, `emergency`
- Có **quick prompts** cho các tác vụ phổ biến:
  - 🎯 Tạo model
  - 📱 Tạo widget
  - 🔄 Tạo provider
  - ⚙️ Tạo service
  - 📂 Liệt kê files
  - 📊 Xem trạng thái
  - 🔍 Tìm file
  - ❓ Trợ giúp
- Khi AI sinh code và trả về file, tự chuyển sang tab `Code` để preview.
- Auto-scroll khi có tin nhắn mới.
- Tin nhắn hệ thống (`SYSTEM`) cho kết nối, lỗi.

### 5.3 Engine hiện hỗ trợ

#### Codex IDE
- Chạy qua `codex exec` CLI trên máy chủ.
- Là engine mặc định (`isDefault: true`).
- Sử dụng `--output-schema` để phản hồi theo JSON schema.
- Hỗ trợ cấu hình model qua biến `CODEX_IDE_MODEL`.
- Timeout: 120 giây.
- Progress callback: thông báo nhiều bước xử lý.

#### AntiGravity IDE
- Slot tích hợp adapter ngoài (Opus-backed).
- Dùng biến môi trường `ANTIGRAVITY_IDE_COMMAND` để chạy.
- Nhận instruction qua stdin, trả JSON qua stdout.
- Model label mặc định: `Opus 4.6` (cấu hình qua `ANTIGRAVITY_IDE_MODEL_LABEL`).

### 5.4 Xử lý yêu cầu AI (server-side)

Backend parse và xử lý các loại yêu cầu:

| Yêu cầu | Kết quả |
|---|---|
| `Tạo model User với name, email, age` | Sinh Dart model với `fromJson`, `toJson` |
| `Tạo StatefulWidget LoginScreen` | Sinh StatefulWidget đầy đủ lifecycle |
| `Tạo widget HomeCard` | Sinh StatelessWidget |
| `Tạo provider Authentication` | Sinh ChangeNotifier provider |
| `Tạo service ApiService` | Sinh singleton service |
| `Tạo route users` (JS) | Sinh Express router với CRUD |
| `Tạo file lib/utils/helpers.dart` | Tạo file trống |
| `Đọc file lib/main.dart` | Đọc và hiển thị nội dung |
| `Liệt kê files trong lib/` | Liệt kê file/thư mục |
| `Tìm file main` | Tìm kiếm trong workspace |

Hỗ trợ type mapping cho fields: `int`, `double`, `bool`, `String`, `List`, `Map`, `DateTime`.

---

## 6. Terminal từ xa (tab Terminal)

- Chạy lệnh shell trên máy tính từ điện thoại.
- Stream output theo thời gian thực.
- Phân biệt màu output:
  - `stdout` — trắng
  - `stderr` — đỏ
  - `system message` — cyan
- Output text có thể select/copy (`SelectableText`).
- Có **quick commands**:
  - `flutter analyze`
  - `flutter test`
  - `flutter build web`
  - `git status`
  - `git log -5 --oneline`
  - `ls -la`
  - Xem cây thư mục rút gọn (dùng `find`, loại bỏ `node_modules`, `.git`, `.dart_tool`)
- Xóa toàn bộ terminal output (nút clear).
- Chặn nhập thêm khi một lệnh đang chạy (`isRunning`).
- Hiển thị exit code khi lệnh hoàn tất (✅ Done / ❌ Failed).
- Dấu nhắc `$` kiểu shell.
- Font `monospace` cho toàn bộ terminal.

---

## 7. Hệ thống điều khiển AntiGravity (chế độ Control)

### 7.1 Dashboard trạng thái (tab Trạng thái)

Giao diện grid cards chia 3 nhóm:

**⚡ Nguồn & Năng lượng:**
- Trạng thái nguồn (BẬT/TẮT)
- Công suất (0–100%, có progress bar)
- Nhiên liệu (0–100%, đổi màu khi dưới 30%)
- Nhiệt độ (°C)

**🧭 Điều hướng:**
- Độ cao (m)
- Tốc độ (km/h)
- Hướng + Heading (°)
- Chế độ bay (emoji + tên)

**🌀 Hệ thống AntiGravity:**
- Trường AntiGravity (%, progress bar)
- Thruster output (%, progress bar)
- Khiên bảo vệ (%, On/Off, progress bar)
- Thân vỏ / Hull (%, đổi màu khi dưới 50%)

**System Header:**
- Logo + trạng thái hệ thống (Đang hoạt động / Chờ khởi động / Mất kết nối)
- Uptime formatted (HH:MM:SS)
- Gradient indicator theo trạng thái

### 7.2 Lệnh điều khiển (tab Chat)

Agent AI (`AG-AI`) xử lý lệnh **song ngữ Việt–Anh**:

| Nhóm | Lệnh (ví dụ) |
|---|---|
| **Nguồn** | `bật nguồn`, `tắt nguồn`, `tăng công suất`, `giảm công suất`, `đặt công suất 80` |
| **Độ cao** | `bay lên`, `hạ xuống`, `đặt độ cao 1000m`, `fly to 5000` |
| **Di chuyển** | `hướng bắc`, `turn left`, `tăng tốc`, `đặt tốc độ 200` |
| **Phòng thủ** | `kích hoạt khiên`, `tắt khiên`, `shield on/off` |
| **Chế độ** | `chế độ tự động`, `stealth mode`, `combat mode`, `manual` |
| **Thông tin** | `trạng thái`, `status`, `trợ giúp`, `help` |
| **Khẩn cấp** | `khẩn cấp`, `sos`, `mayday`, `emergency stop` |
| **Chat** | Xin chào, cảm ơn, bạn là ai, trò chuyện tự do |

**4 chế độ bay:**

| Chế độ | Emoji | Hiệu ứng |
|---|---|---|
| Thủ công (manual) | 🎮 | Điều khiển trực tiếp |
| Tự động (auto) | 🤖 | AI tối ưu mọi thông số |
| Tàng hình (stealth) | 👻 | Công suất giảm 30%, ẩn radar |
| Chiến đấu (combat) | ⚔️ | Công suất +30%, tự bật khiên |

**Logic thông minh:**
- Tự điều chỉnh công suất khi thay đổi độ cao.
- Bật khiên tự động khi vào chế độ chiến đấu.
- Giảm công suất khi vào tàng hình.
- Hạ cánh nhẹ nhàng khi dừng khẩn cấp (giảm từ từ, không crash).
- Validate mọi giá trị đầu vào (phạm vi 0–100 cho công suất, 0–50000m cho độ cao, 0–500 km/h cho tốc độ).

---

## 8. Backend và API

Backend Node.js v3.0 cung cấp WebSocket + REST API.

### WebSocket actions

| Action | Mô tả |
|---|---|
| `chat` | Gửi yêu cầu AI, chọn engine, nhận progress typing |
| `terminal` | Chạy lệnh với streaming output |
| `list_files` | Liệt kê file/thư mục |
| `read_file` | Đọc nội dung file |
| `write_file` | Ghi file, broadcast `file_changed` |
| `search` | Tìm kiếm file trong workspace |

### WebSocket response types

| Type | Mô tả |
|---|---|
| `connected` | Welcome message + workspace info + engine list |
| `file_list` | Danh sách file/thư mục |
| `file_content` | Nội dung file đã đọc |
| `file_saved` | Xác nhận ghi file thành công |
| `file_changed` | Broadcast khi file bị thay đổi |
| `typing` | Trạng thái typing của AI (status, agentName, model) |
| `ai_response` | Phản hồi AI (message, code, filePath, engine info) |
| `terminal_started` | Bắt đầu chạy lệnh terminal |
| `terminal_output` | Output streaming (stdout/stderr) |
| `terminal_done` | Kết thúc lệnh (exitCode, success) |
| `search_result` | Kết quả tìm kiếm file |
| `error` | Thông báo lỗi |

### REST endpoints

| Method | Path | Mô tả |
|---|---|---|
| `GET` | `/health` | Health check + workspace info + engine list + số client |
| `GET` | `/workspace` | Thông tin workspace |
| `GET` | `/files?path=` | Liệt kê file |
| `GET` | `/file?path=` | Đọc file |
| `POST` | `/file` | Ghi file (body: path, content) |
| `DELETE` | `/file?path=` | Xóa file |
| `GET` | `/search?q=&path=` | Tìm kiếm file |
| `POST` | `/terminal` | Chạy lệnh terminal (sync) |
| `POST` | `/ai/generate` | Sinh code qua AI (body: instruction, engine) |

### Broadcast

- Khi file thay đổi (ghi, xóa, AI sinh code), server broadcast `file_changed` tới tất cả client đang kết nối.

---

## 9. An toàn workspace

- Backend chỉ cho phép thao tác trong phạm vi workspace root.
- Có kiểm tra path để tránh truy cập ra ngoài project.
- Bộ đếm file/thư mục bỏ qua thư mục hệ thống và build phổ biến.

---

## 10. Thiết kế giao diện

- **Theme tối** toàn bộ (background `#0A0A14`, surface `#1A1A2E`).
- **Font:** Google Fonts Inter qua `google_fonts` package.
- **Material 3** (`useMaterial3: true`).
- **Bảng màu:**
  - Primary: `#6C63FF` (tím)
  - Secondary: `#00E5FF` (cyan)
  - Success: `#00E676` (xanh lá)
  - Error: `#FF5252` (đỏ)
  - Warning: `#FFD740` (vàng)
  - Code accent: `#FFCB6B` (vàng nhạt)
- **Hiệu ứng:** gradient, glow shadow, animated container transitions.
- **Bottom nav:** Custom tab bar với color-coded cho từng tab (cyan/purple/yellow/green).
- **System UI:** transparent status bar, themed navigation bar.

---

## 11. Công nghệ đang dùng

| Loại | Công nghệ |
|---|---|
| Mobile framework | Flutter |
| State management | Provider (`ChangeNotifier`) |
| Kết nối | WebSocket (`web_socket_channel`) |
| Font | `google_fonts` (Inter) |
| Backend runtime | Node.js + Express |
| WebSocket server | `ws` |
| AI engine | Codex CLI, AntiGravity IDE adapter |
| Design system | Material 3, dark theme |

---

## 12. Cấu trúc source code

```
lib/
├── main.dart                    # Entry point, theme, IdeProvider setup
├── models/
│   ├── agent_status.dart        # Trạng thái hệ thống AntiGravity
│   ├── ai_chat_engine.dart      # Model engine AI (Codex, AntiGravity)
│   ├── chat_message.dart        # Tin nhắn chat (user, agent, system)
│   ├── file_node.dart           # Node file/thư mục (icon, size format)
│   └── terminal_output.dart     # Output terminal (text, type)
├── providers/
│   ├── chat_provider.dart       # Provider cho chế độ Control
│   └── ide_provider.dart        # Provider cho chế độ Code (chính)
├── screens/
│   ├── chat_screen.dart         # Màn hình chat chế độ Control
│   ├── home_screen.dart         # Màn hình chính chế độ Control
│   ├── ide_screen.dart          # Màn hình chính chế độ Code (entry)
│   └── status_screen.dart       # Dashboard trạng thái
├── services/
│   └── websocket_service.dart   # WebSocket connection service
└── widgets/
    ├── ai_chat_panel.dart       # Panel AI Chat trong IDE
    ├── code_viewer.dart         # Trình xem code + syntax highlight
    ├── file_explorer.dart       # Trình duyệt file
    ├── message_bubble.dart      # Bong bóng tin nhắn
    ├── quick_commands.dart      # Nút lệnh nhanh (Control mode)
    ├── status_card.dart         # Card trạng thái (dashboard)
    ├── terminal_panel.dart      # Panel terminal từ xa
    └── typing_indicator.dart    # Indicator đang gõ (AI)

server/
├── server.js                    # Server chính (WebSocket + REST)
├── ai_service.js                # Xử lý AI: Codex CLI, AntiGravity adapter, templates
├── agent.js                     # Agent điều khiển AntiGravity (state machine)
├── commands.js                  # Parser lệnh song ngữ Việt–Anh
├── file_service.js              # CRUD file, search, workspace info
├── terminal_service.js          # Chạy lệnh shell, streaming output
└── codex_response_schema.json   # JSON schema cho Codex CLI output
```

---

## 13. Giới hạn hiện tại

- Chưa có editor chỉnh sửa trực tiếp trong tab `Code`.
- Chưa có quản lý nhiều workspace trong cùng app.
- Chưa có terminal session song song.
- Chưa có flow xác nhận diff trước khi AI ghi file ra workspace.
- Chưa có persist lịch sử chat khi thoát app.
- Chưa có authentication/authorization cho kết nối WebSocket.
- Hai chế độ (Code/Control) chưa tích hợp trong cùng một giao diện — cần chuyển entry point trong `main.dart`.
