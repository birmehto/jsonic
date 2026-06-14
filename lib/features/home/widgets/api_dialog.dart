import 'package:flutter/material.dart';

class ApiDialog extends StatefulWidget {
  const ApiDialog({super.key, required this.onFetch});
  final void Function(
    String url,
    String method,
    Map<String, String> headers,
    String? body,
  )
  onFetch;

  @override
  State<ApiDialog> createState() => _ApiDialogState();
}

class _ApiDialogState extends State<ApiDialog> {
  final _urlController = TextEditingController();
  final _bodyController = TextEditingController();
  final _headerKeyController = TextEditingController();
  final _headerValueController = TextEditingController();
  String _method = 'GET';
  final _headers = <MapEntry<String, String>>[];

  @override
  void dispose() {
    _urlController.dispose();
    _bodyController.dispose();
    _headerKeyController.dispose();
    _headerValueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasBody = _method == 'POST' || _method == 'PUT' || _method == 'PATCH';
    return AlertDialog(
      title: const Text('From API'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  DropdownButton<String>(
                    value: _method,
                    items: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE']
                        .map(
                          (m) => DropdownMenuItem(
                            value: m,
                            child: Text(
                              m,
                              style: const TextStyle(fontFamily: 'monospace'),
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => _method = v ?? 'GET'),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _urlController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        hintText: 'Enter URL to fetch JSON from...',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Headers',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              ..._headers.map(
                (h) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    children: [
                      Text(
                        h.key,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 12,
                        ),
                      ),
                      const Text(' : '),
                      Expanded(
                        child: Text(
                          h.value,
                          style: const TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 12,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 14),
                        onPressed: () => setState(() => _headers.remove(h)),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
              ),
              Row(
                children: [
                  SizedBox(
                    width: 100,
                    child: TextField(
                      controller: _headerKeyController,
                      decoration: const InputDecoration(
                        hintText: 'Key',
                        border: OutlineInputBorder(),
                      ),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 4),
                  SizedBox(
                    width: 140,
                    child: TextField(
                      controller: _headerValueController,
                      decoration: const InputDecoration(
                        hintText: 'Value',
                        border: OutlineInputBorder(),
                      ),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add, size: 18),
                    onPressed: () {
                      final k = _headerKeyController.text.trim();
                      final v = _headerValueController.text.trim();
                      if (k.isNotEmpty && v.isNotEmpty) {
                        setState(() {
                          _headers.add(MapEntry(k, v));
                          _headerKeyController.clear();
                          _headerValueController.clear();
                        });
                      }
                    },
                  ),
                ],
              ),
              if (hasBody) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _bodyController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Request body (JSON)',
                  ),
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final url = _urlController.text.trim();
            if (url.isEmpty) return;
            final headers = Map<String, String>.fromEntries(_headers);
            final body = hasBody ? _bodyController.text : null;
            widget.onFetch(url, _method, headers, body);
          },
          child: Text(_method == 'GET' ? 'Fetch' : 'Send'),
        ),
      ],
    );
  }
}
