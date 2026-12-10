import 'package:flutter/material.dart';

import '../state/board_controller.dart';
import 'public_board_screen.dart';
import 'widgets/desktop_window_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.controller});

  final BoardController controller;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isRegister = false;
  bool _submitting = false;
  bool? _serverReachable;
  String? _error;

  late final TextEditingController _serverCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _passwordCtrl;

  @override
  void initState() {
    super.initState();
    _serverCtrl = TextEditingController(text: widget.controller.apiBaseUrl);
    _nameCtrl = TextEditingController();
    _emailCtrl = TextEditingController();
    _passwordCtrl = TextEditingController();
    widget.controller.addListener(_syncRestoredUrl);
  }

  void _syncRestoredUrl() {
    final restored = widget.controller.apiBaseUrl;
    if (restored.isNotEmpty && _serverCtrl.text.isEmpty) {
      _serverCtrl.text = restored;
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncRestoredUrl);
    _serverCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _testServer() async {
    setState(() {
      _serverReachable = null;
      _error = null;
    });
    final ok = await widget.controller.testConnection(_serverCtrl.text);
    if (!mounted) return;
    setState(() => _serverReachable = ok);
  }

  Future<void> _openPublicLink() async {
    final linkCtrl = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Open Public Share Link'),
        content: TextField(
          controller: linkCtrl,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Share URL',
            hintText: 'https://flowboard.jayverrijt.nl/#/public/...',
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(linkCtrl.text.trim()),
            child: const Text('Open'),
          ),
        ],
      ),
    );
    if (url == null || url.isEmpty || !mounted) return;

    final uri = Uri.tryParse(url);
    String? token;
    String server = _serverCtrl.text.trim();
    if (uri != null && uri.hasScheme) {
      server = '${uri.scheme}://${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
      if (uri.fragment.startsWith('/public/')) {
        token = uri.fragment.substring('/public/'.length).trim();
      } else if (uri.pathSegments.length >= 2 &&
          uri.pathSegments[0] == 'public') {
        token = uri.pathSegments[1];
      } else if (uri.pathSegments.isNotEmpty) {
        token = uri.pathSegments.last;
      }
    }
    if (token == null || token.isEmpty || server.isEmpty) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PublicBoardScreen(
          serverUrl: server,
          shareToken: token!,
          onBackToLogin: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      if (_isRegister) {
        await widget.controller.register(
          serverUrl: _serverCtrl.text,
          name: _nameCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
      } else {
        await widget.controller.login(
          serverUrl: _serverCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DesktopWindowShell(
      darkControls: true,
      child: Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF282D4F),
              Color(0xFF473B6B),
              Color(0xFF6B478C),
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.25),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEEF2FF),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.view_kanban_rounded,
                              color: Color(0xFF4F46E5),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'FlowBoards',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF111827),
                                ),
                              ),
                              Text(
                                'Connect to your FlowBoards Instance',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SegmentedButton<bool>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: false, label: Text('Sign In')),
                          ButtonSegment(value: true, label: Text('Register')),
                        ],
                        selected: {_isRegister},
                        onSelectionChanged: (set) {
                          setState(() {
                            _isRegister = set.first;
                            _error = null;
                          });
                        },
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _serverCtrl,
                              keyboardType: TextInputType.url,
                              decoration: const InputDecoration(
                                labelText: 'Server URL',
                                hintText: 'https://your-server.example.com',
                                prefixIcon: Icon(Icons.dns_outlined, size: 18),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.outlined(
                            tooltip: 'Test server',
                            onPressed: _testServer,
                            icon: Icon(
                              _serverReachable == null
                                  ? Icons.wifi_tethering
                                  : (_serverReachable!
                                      ? Icons.check_circle
                                      : Icons.error_outline),
                              color: _serverReachable == null
                                  ? null
                                  : (_serverReachable!
                                      ? Colors.green
                                      : Colors.redAccent),
                            ),
                          ),
                        ],
                      ),
                      if (_isRegister) ...[
                        const SizedBox(height: 12),
                        TextField(
                          controller: _nameCtrl,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Name',
                            prefixIcon: Icon(Icons.person_outline, size: 18),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.email_outlined, size: 18),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _passwordCtrl,
                        obscureText: true,
                        onSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock_outline, size: 18),
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 46,
                        child: FilledButton(
                          onPressed: _submitting ? null : _submit,
                          child: _submitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _isRegister
                                      ? 'Create Account & Connect'
                                      : 'Sign In & Connect',
                                ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: _submitting ? null : _openPublicLink,
                        icon: const Icon(Icons.visibility_outlined, size: 16),
                        label: const Text('Open Public Share Link'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}
