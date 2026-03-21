# 📋 Chức Năng AntiGravity Control App

## 🎯 Tổng Quan
Ứng dụng Flutter điều khiển hệ thống AntiGravity với 2 chế độ chính: **IDE** và **Remote Control**.

---

## 📱 Màn Hình Chính (Home Screen)

### 1. Chat Screen - Điều Khiển Bằng Tin Nhắn
- ✅ Gửi lệnh điều khiển qua chat text
- ✅ Hiển thị tin nhắn với bubble style (user/AI)
- ✅ Quick Commands - nút lệnh nhanh
- ✅ Typing indicator khi AI đang xử lý
- ✅ Auto-scroll khi có tin nhắn mới
- ✅ Hiển thị trạng thái kết nối server
- ✅ Hiển thị chế độ hoạt động hiện tại

### 2. Status Screen - Giám Sát Trạng Thái
- ✅ **Hệ thống nguồn & năng lượng:**
  - Nguồn (BẬT/TẮT)
  - Công suất (%)
  - Nhiên liệu (%)
  - Nhiệt độ (°C)

- ✅ **Điều hướng:**
  - Độ cao (m)
  - Tốc độ (km/h)
  - Hướng & Heading (°)
  - Chế độ bay

- ✅ **Hệ thống AntiGravity:**
  - Trường AG (%)
  - Thruster Output (%)
  - Khiên bảo vệ & Shield Strength (%)
  - Thân vỏ/Hull (%)

- ✅ Hiển thị uptime hệ thống
- ✅ Status indicator với gradient color

### 3. Kết Nối Server
- ✅ Cấu hình IP Server
- ✅ Cấu hình Port (mặc định: 3000)
- ✅ Kết nối/ngắt kết nối WebSocket
- ✅ Hiển thị trạng thái kết nối (wifi on/off)
- ✅ Indicator màu xanh/đỏ theo trạng thái

---

## 💻 Màn Hình IDE (IdeScreen)

### 1. File Explorer Tab 📂
- ✅ Duyệt cấu trúc thư mục project
- ✅ Hiển thị danh sách files
- ✅ Icon phân loại file/folder

### 2. AI Chat Panel Tab 🤖
- ✅ Chat với AI assistant
- ✅ Hỗ trợ code suggestions
- ✅ Context-aware trong môi trường IDE

### 3. Code Viewer Tab 📄
- ✅ Xem nội dung file code
- ✅ Syntax highlighting
- ✅ Editor với line numbers

### 4. Terminal Panel Tab 💻
- ✅ Terminal giả lập
- ✅ Chạy lệnh Flutter CLI
- ✅ Hiển thị output real-time
- ✅ Build commands integration

### 5. Browser Panel Tab 🌐
- ✅ WebView tích hợp
- ✅ Xem trước web app
- ✅ URL navigation

### 6. Build & Run Menu 🚀
- ✅ Run trên iOS (flutter run --release)
- ✅ Run trên Android (flutter run -d android --release)
- ✅ Build iOS IPA
- ✅ Build Android APK
- ✅ Run trên Web
- ✅ Build Web
- ✅ Flutter Clean
- ✅ Flutter Pub Get
- ✅ Flutter Analyze

### 7. Server Connection
- ✅ Cấu hình IP/Port riêng cho IDE
- ✅ Kết nối đến server Node.js
- ✅ Hiển thị workspace info
- ✅ Hiển thị số lượng files

---

## 🎨 UI/UX Features

### Theme & Design
- ✅ Dark theme (màu chủ đạo: #0A0A14, #0D0D1A, #1A1A2E)
- ✅ Gradient accents (tím #6C63FF, cyan #00E5FF)
- ✅ Google Fonts Inter
- ✅ Material 3 design
- ✅ Custom shadows & glow effects

### Navigation
- ✅ Bottom Navigation Bar với icons
- ✅ Tab switching với animation
- ✅ Custom tab indicators

### Status Indicators
- ✅ Connection status (green/red)
- ✅ Power status indicator
- ✅ Mode display với emoji
- ✅ Progress bars cho các thông số

---

## 🔧 Technical Features

### State Management
- ✅ Provider pattern
- ✅ ChangeNotifier cho reactive UI
- ✅ Consumer widgets

### Services
- ✅ WebSocket communication
- ✅ HTTP requests
- ✅ Real-time status updates

### Models
- ✅ Message model (chat)
- ✅ Status model (system metrics)
- ✅ File/Workspace models

### Widgets (Reusable Components)
- ✅ MessageBubble
- ✅ QuickCommands
- ✅ TypingIndicator
- ✅ StatusCard
- ✅ FileExplorer
- ✅ CodeViewer
- ✅ TerminalPanel
- ✅ BrowserPanel
- ✅ AiChatPanel

---

## 📡 Communication Protocol

### Server Connection
- **Default Port:** 3000
- **Protocol:** WebSocket
- **Message Format:** JSON
- **Auto-reconnect:** Có

### Commands Supported
- Điều khiển nguồn
- Điều chỉnh công suất
- Điều hướng (độ cao, tốc độ, hướng)
- Kích hoạt khiên bảo vệ
- Điều chỉnh thruster
- Chuyển chế độ bay

---

## 🚀 Build Options

| Nền tảng | Lệnh | Output |
|----------|------|--------|
| iOS Run | `flutter run --release` | App trên device |
| Android Run | `flutter run -d android --release` | App trên device |
| iOS Build | `flutter build ipa --release` | File .ipa |
| Android Build | `flutter build apk --release` | File .apk |
| Web Run | Build + Open Browser | localhost:8080 |
| Web Build | `flutter build web --release` | Folder build/web |

---

## 📝 Ghi Chú
- Đảm bảo điện thoại và server cùng mạng WiFi
- Server yêu cầu: Node.js chạy `server/server.js`
- IDE mode yêu cầu server hỗ trợ workspace operations
