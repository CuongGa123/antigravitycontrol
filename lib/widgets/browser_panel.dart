import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:provider/provider.dart';
import '../providers/ide_provider.dart';

class BrowserPanel extends StatefulWidget {
  const BrowserPanel({super.key});

  @override
  State<BrowserPanel> createState() => _BrowserPanelState();
}

class _BrowserPanelState extends State<BrowserPanel> {
  WebViewController? _controller;
  final TextEditingController _urlController = TextEditingController();
  bool _isLoading = false;
  String _currentUrl = '';
  double _progress = 0;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _loadUrl(String url) {
    if (url.trim().isEmpty) return;
    String finalUrl = url.trim();
    if (!finalUrl.startsWith('http://') && !finalUrl.startsWith('https://')) {
      finalUrl = 'http://$finalUrl';
    }

    setState(() {
      _currentUrl = finalUrl;
      _isLoading = true;
      _progress = 0;
    });

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            setState(() => _progress = progress / 100.0);
          },
          onPageStarted: (_) {
            setState(() => _isLoading = true);
          },
          onPageFinished: (_) {
            setState(() {
              _isLoading = false;
              _progress = 1.0;
            });
          },
          onWebResourceError: (error) {
            setState(() => _isLoading = false);
          },
        ),
      )
      ..loadRequest(Uri.parse(finalUrl));

    _urlController.text = finalUrl;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<IdeProvider>(
      builder: (context, ide, child) {
        // Auto-load browser URL if set by provider
        final browserUrl = ide.browserUrl;
        if (browserUrl != null &&
            browserUrl.isNotEmpty &&
            browserUrl != _currentUrl) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _loadUrl(browserUrl);
            ide.clearBrowserUrl();
          });
        }

        return Column(
          children: [
            // URL bar
            _buildUrlBar(ide),

            // Progress bar
            if (_isLoading)
              LinearProgressIndicator(
                value: _progress > 0 ? _progress : null,
                backgroundColor: const Color(0xFF1A1A2E),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF6C63FF),
                ),
                minHeight: 2,
              ),

            // WebView or empty state
            Expanded(
              child: _controller != null
                  ? WebViewWidget(controller: _controller!)
                  : _buildEmpty(ide),
            ),
          ],
        );
      },
    );
  }

  Widget _buildUrlBar(IdeProvider ide) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: const BoxDecoration(
        color: Color(0xFF0D0D1A),
        border: Border(
          bottom: BorderSide(
            color: Color(0xFF1A1A2E),
          ),
        ),
      ),
      child: Row(
        children: [
          // Back button
          if (_controller != null)
            GestureDetector(
              onTap: () => _controller?.goBack(),
              child: Container(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  Icons.arrow_back_ios_rounded,
                  color: Colors.white.withValues(alpha: 0.5),
                  size: 16,
                ),
              ),
            ),

          // URL input
          Expanded(
            child: Container(
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFF1A1A2E),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.2),
                ),
              ),
              child: TextField(
                controller: _urlController,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                onSubmitted: _loadUrl,
                decoration: InputDecoration(
                  hintText: 'Nhập URL hoặc ${ide.serverIp}:8080',
                  hintStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.25),
                    fontSize: 12,
                  ),
                  prefixIcon: Icon(
                    _isLoading
                        ? Icons.hourglass_top_rounded
                        : Icons.language_rounded,
                    color: const Color(0xFF6C63FF),
                    size: 16,
                  ),
                  suffixIcon: _currentUrl.isNotEmpty
                      ? GestureDetector(
                          onTap: () => _loadUrl(_currentUrl),
                          child: Icon(
                            Icons.refresh_rounded,
                            color: Colors.white.withValues(alpha: 0.4),
                            size: 16,
                          ),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 8,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 6),

          // Quick load server web
          GestureDetector(
            onTap: () => _loadUrl('http://${ide.serverIp}:8080'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6C63FF), Color(0xFF00E5FF)],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                ':8080',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(IdeProvider ide) {
    return Container(
      color: const Color(0xFF0A0A14),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.language_rounded,
              color: Color(0xFF6C63FF),
              size: 48,
            ),
            const SizedBox(height: 16),
            const Text(
              'Trình duyệt',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Nhập URL hoặc bấm nút bên dưới',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.4),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            // Quick buttons
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _quickButton(
                  '🌐 Web App (:8080)',
                  'http://${ide.serverIp}:8080',
                ),
                _quickButton(
                  '🔧 Server Health',
                  'http://${ide.serverIp}:${ide.serverPort}/health',
                ),
                _quickButton(
                  '📊 Server API',
                  'http://${ide.serverIp}:${ide.serverPort}/workspace',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickButton(String label, String url) {
    return GestureDetector(
      onTap: () => _loadUrl(url),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF6C63FF).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: const Color(0xFF6C63FF).withValues(alpha: 0.3),
          ),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Color(0xFF6C63FF),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
