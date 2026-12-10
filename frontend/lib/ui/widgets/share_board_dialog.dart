import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/board.dart';
import '../../models/board_member.dart';
import '../../state/board_controller.dart';
import 'user_avatar.dart';

Future<void> showShareBoardDialog(
  BuildContext context,
  BoardController controller,
  Board board,
) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ShareBoardDialog(controller: controller, board: board),
  );
}

class _ShareBoardDialog extends StatefulWidget {
  const _ShareBoardDialog({
    required this.controller,
    required this.board,
  });

  final BoardController controller;
  final Board board;

  @override
  State<_ShareBoardDialog> createState() => _ShareBoardDialogState();
}

class _ShareBoardDialogState extends State<_ShareBoardDialog> {
  late final TextEditingController _emailCtrl;
  String _role = 'editor';
  String? _shareToken;
  List<BoardMember> _members = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _emailCtrl = TextEditingController();
    _shareToken = widget.board.shareToken;
    _members = widget.board.members;
    _loadMembers();
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    try {
      final members = await widget.controller.getBoardMembers(widget.board.id);
      if (!mounted) return;
      setState(() {
        _members = members;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _enableLink() async {
    setState(() => _error = null);
    try {
      final token = await widget.controller.enableShareLink(widget.board.id);
      if (!mounted) return;
      setState(() => _shareToken = token);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  Future<void> _revokeLink() async {
    setState(() => _error = null);
    try {
      await widget.controller.revokeShareLink(widget.board.id);
      if (!mounted) return;
      setState(() => _shareToken = null);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  Future<void> _invite() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) return;
    setState(() => _error = null);
    try {
      await widget.controller.addBoardMember(widget.board.id, email, _role);
      _emailCtrl.clear();
      await _loadMembers();
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final publicUrl = _shareToken != null
        ? '${widget.controller.apiBaseUrl}/api/public/boards/$_shareToken'
        : null;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(widget.board.icon,
                        style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Share "${widget.board.title}"',
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Public Read-Only Link',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                if (publicUrl == null)
                  FilledButton.tonalIcon(
                    onPressed: _enableLink,
                    icon: const Icon(Icons.link, size: 18),
                    label: const Text('Create Public Read-Only Link'),
                  )
                else ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: theme.colorScheme.outline),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            publicUrl,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy link',
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: publicUrl));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                  content: Text('Public link copied!')),
                            );
                          },
                          icon: const Icon(Icons.copy, size: 17),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: _revokeLink,
                    style:
                        TextButton.styleFrom(foregroundColor: Colors.redAccent),
                    icon: const Icon(Icons.link_off, size: 16),
                    label: const Text('Revoke Public Link'),
                  ),
                ],
                const Divider(height: 28),
                Text(
                  'Collaborators & Permissions',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _emailCtrl,
                        onSubmitted: (_) => _invite(),
                        decoration: const InputDecoration(
                          hintText: 'Invite by email...',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    DropdownButton<String>(
                      value: _role,
                      items: const [
                        DropdownMenuItem(value: 'admin', child: Text('Admin')),
                        DropdownMenuItem(value: 'editor', child: Text('Editor')),
                        DropdownMenuItem(value: 'viewer', child: Text('Viewer')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _role = v);
                      },
                    ),
                    const SizedBox(width: 6),
                    FilledButton(
                      onPressed: _invite,
                      child: const Text('Invite'),
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _error!,
                    style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 12),
                if (_loading)
                  const Center(child: CircularProgressIndicator())
                else
                  ..._members.map(
                    (m) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: UserAvatar(
                        name: m.name,
                        avatarUrl: m.avatarUrl,
                        size: 30,
                      ),
                      title: Text(m.name),
                      subtitle: Text(m.email),
                      trailing: m.role == 'owner'
                          ? Chip(
                              label: const Text('Owner'),
                              visualDensity: VisualDensity.compact,
                            )
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                DropdownButton<String>(
                                  value: ['admin', 'editor', 'viewer']
                                          .contains(m.role)
                                      ? m.role
                                      : 'editor',
                                  underline: const SizedBox.shrink(),
                                  items: const [
                                    DropdownMenuItem(
                                        value: 'admin', child: Text('Admin')),
                                    DropdownMenuItem(
                                        value: 'editor', child: Text('Editor')),
                                    DropdownMenuItem(
                                        value: 'viewer', child: Text('Viewer')),
                                  ],
                                  onChanged: (newRole) async {
                                    if (newRole == null) return;
                                    await widget.controller
                                        .updateBoardMemberRole(
                                      widget.board.id,
                                      m.userId,
                                      newRole,
                                    );
                                    await _loadMembers();
                                  },
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close, size: 16),
                                  onPressed: () async {
                                    await widget.controller.removeBoardMember(
                                        widget.board.id, m.userId);
                                    await _loadMembers();
                                  },
                                ),
                              ],
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
