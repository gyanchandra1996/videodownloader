import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/utils/url_security.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/platform_result_sheet.dart';

class InAppBrowserScreen extends ConsumerStatefulWidget {
  final String? initialUrl;

  const InAppBrowserScreen({super.key, this.initialUrl});

  @override
  ConsumerState<InAppBrowserScreen> createState() => _InAppBrowserScreenState();
}

class _InAppBrowserScreenState extends ConsumerState<InAppBrowserScreen> {
  static const _homeUrl = 'https://www.google.com';

  late final WebViewController _controller;
  late final TextEditingController _addressController;
  String _currentUrl = _homeUrl;
  int _progress = 0;

  @override
  void initState() {
    super.initState();
    final start = _sanitizeStartUrl(widget.initialUrl);
    _currentUrl = start;
    _addressController = TextEditingController(text: start);

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onPageStarted: (url) {
            if (mounted) {
              setState(() {
                _currentUrl = url;
                _addressController.text = url;
              });
            }
          },
          onNavigationRequest: (request) {
            final validation = UrlSecurity.validate(request.url);
            if (!validation.isValid) {
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(start));
  }

  String _sanitizeStartUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return _homeUrl;
    final validation = UrlSecurity.validate(raw);
    return validation.isValid ? raw.trim() : _homeUrl;
  }

  void _navigateToInput(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;
    final url = trimmed.startsWith('http://') || trimmed.startsWith('https://')
        ? trimmed
        : trimmed.contains('.') && !trimmed.contains(' ')
            ? 'https://$trimmed'
            : 'https://www.google.com/search?q=${Uri.encodeComponent(trimmed)}';
    _controller.loadRequest(Uri.parse(url));
    FocusScope.of(context).unfocus();
  }

  Future<void> _analyzeCurrentUrl() async {
    final result = await ref.read(urlAnalyzerProvider).analyze(_currentUrl);
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PlatformResultSheet(
        result: result,
        onDownload: (opt) async {
          final res = await ref.read(downloadEngineProvider).enqueue(
                url: opt.url,
                title: result.title ?? 'media_download',
                platformName: result.platformName,
                mimeType: opt.mimeType,
                expectedBytes: opt.fileSize,
              );
          if (!mounted) return;
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(res.message)));
          if (res.started) context.go('/downloads');
        },
        onOpenBrowser: () {},
        onOpenExternal: () => ref
            .read(mediaLibraryServiceProvider)
            .openExternalUrl(result.originalUrl),
        onOpenPlaylist: result.isPlaylist && result.playlistId != null
            ? () => context.push(
                  '/youtube-playlist?id=${Uri.encodeComponent(result.playlistId!)}&url=${Uri.encodeComponent(result.originalUrl)}',
                )
            : null,
      ),
    );
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _addressController,
          textInputAction: TextInputAction.go,
          onSubmitted: _navigateToInput,
          style: const TextStyle(fontSize: 13.5),
          decoration: const InputDecoration(
            hintText: 'Search or enter URL',
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Analyze URL',
            icon: const Icon(Icons.auto_awesome_rounded),
            onPressed: _analyzeCurrentUrl,
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              switch (v) {
                case 'copy':
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(ClipboardData(text: _currentUrl));
                  messenger.showSnackBar(
                    const SnackBar(content: Text('URL copied to clipboard.')),
                  );
                  break;
                case 'share':
                  await Share.share(_currentUrl);
                  break;
                case 'external':
                  await ref
                      .read(mediaLibraryServiceProvider)
                      .openExternalUrl(_currentUrl);
                  break;
                case 'home':
                  await _controller.loadRequest(Uri.parse(_homeUrl));
                  break;
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'copy', child: Text('Copy URL')),
              PopupMenuItem(value: 'share', child: Text('Share URL')),
              PopupMenuItem(
                value: 'external',
                child: Text('Open in External Browser'),
              ),
              PopupMenuItem(value: 'home', child: Text('Home')),
            ],
          ),
        ],
        bottom: _progress < 100
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(value: _progress / 100),
              )
            : null,
      ),
      body: WebViewWidget(controller: _controller),
      bottomNavigationBar: SafeArea(
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () async {
                  if (await _controller.canGoBack()) {
                    await _controller.goBack();
                  }
                },
              ),
              IconButton(
                tooltip: 'Forward',
                icon: const Icon(Icons.arrow_forward_rounded),
                onPressed: () async {
                  if (await _controller.canGoForward()) {
                    await _controller.goForward();
                  }
                },
              ),
              IconButton(
                tooltip: 'Reload',
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () => _controller.reload(),
              ),
              IconButton(
                tooltip: 'Home',
                icon: const Icon(Icons.home_outlined),
                onPressed: () => _controller.loadRequest(Uri.parse(_homeUrl)),
              ),
              IconButton(
                tooltip: 'Analyze URL',
                icon: const Icon(Icons.search_rounded),
                onPressed: _analyzeCurrentUrl,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
