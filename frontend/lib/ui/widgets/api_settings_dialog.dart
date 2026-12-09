import 'package:flutter/material.dart';

import '../../state/board_controller.dart';

Future<void> showApiSettingsDialog(
  BuildContext context,
  BoardController controller,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ApiSettingsDialog(controller: controller),
  );
}

class _ApiSettingsDialog extends StatefulWidget {
  const _ApiSettingsDialog({required this.controller});

  final BoardController controller;

  @override
  State<_ApiSettingsDialog> createState() => _ApiSettingsDialogState();
}

class _ApiSettingsDialogState extends State<_ApiSettingsDialog> {
  late bool _useDemoMode;
  late final TextEditingController _urlCtrl;
  bool _testing = false;
  bool? _testResult;

  @override
  void initState() {
    super.initState();
    _useDemoMode = widget.controller.useDemoMode;
    _urlCtrl = TextEditingController(text: widget.controller.apiBaseUrl);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    setState(() {
      _testing = true;
      _testResult = null;
    });
    final ok = await widget.controller.testConnection(_urlCtrl.text);
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testResult = ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Backend & REST API Settings',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Use Demo Mode while building your Rust API, or switch to Live API Mode to send GET/POST/PUT/DELETE requests.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Demo Mode (local in-memory)'),
                subtitle: const Text('Works offline without the Rust server'),
                value: _useDemoMode,
                onChanged: (v) => setState(() => _useDemoMode = v),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _urlCtrl,
                enabled: !_useDemoMode,
                decoration: const InputDecoration(
                  labelText: 'Rust API Base URL',
                  hintText: 'http://localhost:3000',
                ),
              ),
              const SizedBox(height: 10),
              if (!_useDemoMode)
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _testing ? null : _test,
                      icon: _testing
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.wifi_tethering, size: 18),
                      label: const Text('Test GET /health'),
                    ),
                    const SizedBox(width: 12),
                    if (_testResult != null)
                      Text(
                        _testResult! ? 'Connected!' : 'Unreachable',
                        style: TextStyle(
                          color: _testResult! ? Colors.green : Colors.redAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () async {
                      final nav = Navigator.of(context);
                      await widget.controller.configureBackend(
                        useDemoMode: _useDemoMode,
                        apiBaseUrl: _urlCtrl.text,
                      );
                      nav.pop();
                    },
                    child: const Text('Apply'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
