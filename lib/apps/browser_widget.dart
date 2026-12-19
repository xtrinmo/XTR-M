import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../main.dart';

class BrowserWidget extends StatefulWidget {
  const BrowserWidget({super.key});

  @override
  State<BrowserWidget> createState() => _BrowserWidgetState();
}

class _BrowserWidgetState extends State<BrowserWidget> {
  late final WebViewController controller;
  final address = TextEditingController(text: 'https://google.com');
  final urls = <String>['https://google.com'];
  bool adblock = true;
  bool reader = false;
  bool failed = false;
  String error = '';
  String readerText = '';
  int tab = 0;

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (!mounted) return;
            setState(() {
              failed = false;
              error = '';
              address.text = url;
              if (tab < urls.length) urls[tab] = url;
            });
          },
          onWebResourceError: (event) {
            if (event.isForMainFrame ?? false) {
              setState(() {
                failed = true;
                error = event.description;
              });
            }
          },
          onPageFinished: (url) {
            if (!mounted) return;
            setState(() => address.text = url);
            if (adblock) _applyAdBlock();
          },
        ),
      )
      ..loadRequest(Uri.parse('https://google.com'));
  }

  @override
  void dispose() {
    address.dispose();
    super.dispose();
  }

  Future<void> _applyAdBlock() async {
    await controller.runJavaScript('''
      (function() {
        var style = document.getElementById('__xtrm_adblock');
        if (!style) {
          style = document.createElement('style');
          style.id = '__xtrm_adblock';
          document.head.appendChild(style);
        }
        if (!${adblock ? 'true' : 'false'}) return;
        style.textContent = 'ins.adsbygoogle, iframe[src*="doubleclick"], [id*="google_ads"], [class*="ad-banner"] { display: none !important; }';
      })();
    ''');
  }

  Future<void> go(String input) async {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return;
    final url = trimmed.contains('://') ? trimmed : 'https://$trimmed';
    address.text = url;
    try {
      await controller.loadRequest(Uri.parse(url));
    } catch (e) {
      setState(() {
        failed = true;
        error = e.toString();
      });
    }
  }

  Future<void> _toggleReader() async {
    if (!reader) {
      try {
        final result =
            await controller.runJavaScriptReturningResult('document.body.innerText');
        final text = result.toString().replaceAll(RegExp(r'^"|"$'), '');
        setState(() {
          readerText = text.trim().isEmpty ? 'No readable text on this page.' : text;
          reader = true;
        });
      } catch (e) {
        setState(() {
          readerText = 'Could not read page text: $e';
          reader = true;
        });
      }
    } else {
      setState(() => reader = false);
      await _applyAdBlock();
    }
  }

  Future<void> _toggleAdblock() async {
    setState(() => adblock = !adblock);
    await _applyAdBlock();
  }

  void _newTab() {
    setState(() {
      urls.add('https://google.com');
      tab = urls.length - 1;
    });
    go(urls[tab]);
  }

  void _selectTab(int index) {
    setState(() => tab = index);
    go(urls[index]);
  }

  void _bookmark() {
    final box = Hive.box('pocketdex_notes');
    final bookmarks = List<String>.from(
      box.get('bookmarks', defaultValue: <String>[]),
    );
    if (!bookmarks.contains(address.text)) {
      bookmarks.add(address.text);
      box.put('bookmarks', bookmarks);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Bookmarked')),
    );
  }

  void _showBookmarks() {
    final bookmarks = List<String>.from(
      Hive.box('pocketdex_notes').get('bookmarks', defaultValue: <String>[]),
    );
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => bookmarks.isEmpty
          ? const Center(child: Text('No bookmarks yet'))
          : ListView(
              children: bookmarks
                  .map(
                    (url) => ListTile(
                      title: Text(url),
                      onTap: () {
                        Navigator.pop(sheetContext);
                        go(url);
                      },
                    ),
                  )
                  .toList(),
            ),
    );
  }

  Widget _button(String label, VoidCallback onPressed) => TextButton(
        onPressed: onPressed,
        child: Text(label, style: const TextStyle(color: gold)),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Back',
              onPressed: () async {
                if (await controller.canGoBack()) controller.goBack();
              },
              icon: const Icon(Icons.arrow_back, color: gold),
            ),
            IconButton(
              tooltip: 'Forward',
              onPressed: () async {
                if (await controller.canGoForward()) controller.goForward();
              },
              icon: const Icon(Icons.arrow_forward, color: gold),
            ),
            Expanded(
              child: TextField(
                controller: address,
                onSubmitted: go,
                decoration: const InputDecoration(hintText: 'https://google.com'),
              ),
            ),
            IconButton(
              tooltip: 'Reload',
              onPressed: () => controller.reload(),
              icon: const Icon(Icons.refresh, color: gold),
            ),
            IconButton(
              tooltip: 'New tab',
              onPressed: _newTab,
              icon: const Icon(Icons.add, color: gold),
            ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(
              urls.length,
              (index) => _button('Tab ${index + 1}', () => _selectTab(index)),
            ),
          ),
        ),
        Wrap(
          children: [
            _button('Ad-block ${adblock ? 'ON' : 'OFF'}', _toggleAdblock),
            _button('Reader ${reader ? 'ON' : 'OFF'}', _toggleReader),
            ...['YouTube', 'Facebook', 'Gmail', 'ChatGPT'].map(
              (name) => _button(
                name,
                () => go(name == 'ChatGPT' ? 'https://chatgpt.com' : 'https://${name.toLowerCase()}.com'),
              ),
            ),
            _button('Bookmark', _bookmark),
            _button('Bookmarks', _showBookmarks),
          ],
        ),
        Expanded(
          child: failed
              ? Center(
                  child: Text(
                    'Could not load page\n$error',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                )
              : reader
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Text(readerText),
                    )
                  : WebViewWidget(controller: controller),
        ),
      ],
    );
  }
}
