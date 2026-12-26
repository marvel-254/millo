import 'package:flutter/material.dart';

import 'package:millo_app/services/ai_service.dart';
import 'package:millo_app/state/app_settings.dart';
import 'package:millo_app/theme/phosphor.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({
    super.key,
    required this.settings,
    required this.aiService,
  });

  final AppSettings settings;
  final AiService aiService;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      fromMe: false,
      body: 'Morning Maya. You have 4 unread threads and one lease renewal '
          'that needs a signature before Friday.',
      time: '7:42',
    ),
    const _ChatMessage(
      fromMe: true,
      body: 'Good morning. What needs attention first?',
      time: '7:45',
    ),
    const _ChatMessage(
      fromMe: false,
      body: 'Start with Sam Rivera. The updated lease is due Friday, and the '
          'team lunch is confirmed for Tuesday.',
      time: '7:45',
    ),
  ];

  final TextEditingController _controller = TextEditingController();
  bool _busy = false;

  static const List<String> _prompts = [
    'Summarize unread',
    'Draft a reply',
    'What is next',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _busy) return;

    setState(() {
      _messages.add(
        _ChatMessage(fromMe: true, body: trimmed, time: 'Just now'),
      );
      _controller.clear();
      _busy = true;
    });

    if (!widget.settings.loaded || widget.settings.aiApiKey.isEmpty) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showMessage('Add an AI API key in Settings to use Millo.');
      return;
    }

    try {
      final reply = await widget.aiService.complete(
        endpoint: widget.settings.aiBaseUrl,
        apiKey: widget.settings.aiApiKey,
        model: widget.settings.aiModel,
        messages: [
          const {
            'role': 'system',
            'content': 'You are Millo, a concise email assistant. Answer in '
                'plain text, keep it short, and do not invent email details.',
          },
          {'role': 'user', 'content': trimmed},
        ],
      );

      if (!mounted) return;
      setState(() {
        _messages.add(
          _ChatMessage(fromMe: false, body: reply, time: 'Just now'),
        );
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _showMessage(
        'Millo could not reach the AI provider. Check your endpoint and key, '
        'then try again.',
      );
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canSend = _controller.text.trim().isNotEmpty && !_busy;
    final connected = widget.settings.loaded && widget.settings.aiApiKey.isNotEmpty;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 4),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.primary.withValues(alpha: 0.12),
                  ),
                  child: Icon(PhRegular.sparkle, color: colors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Millo', style: theme.textTheme.titleMedium),
                      Text(
                        connected ? 'AI assistant' : 'Add a key to start',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: connected
                        ? colors.primary.withValues(alpha: 0.12)
                        : colors.surfaceContainerHighest.withValues(alpha: 0.60),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    connected ? 'Connected' : 'No key',
                    style: TextStyle(
                      fontSize: 12,
                      color: connected ? colors.primary : colors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final prompt in _prompts) ...[
                    ActionChip(
                      label: Text(prompt),
                      onPressed: _busy ? null : () => _send(prompt),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              itemCount: _messages.length + (_busy ? 1 : 0),
              itemBuilder: (context, index) {
                if (_busy && index == _messages.length) {
                  return const _TypingIndicator();
                }
                return _ChatBubble(
                  message: _messages[index],
                  dark: theme.brightness == Brightness.dark,
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              12 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 4,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: 'Ask Millo',
                      filled: true,
                      fillColor: colors.surface.withValues(alpha: 0.60),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: canSend ? () => _send(_controller.text) : null,
                  icon: const Icon(PhRegular.arrowUp, size: 18),
                  tooltip: 'Send',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.60),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Millo is thinking',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({
    required this.fromMe,
    required this.body,
    required this.time,
  });

  final bool fromMe;
  final String body;
  final String time;
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.dark,
  });

  final _ChatMessage message;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final bg = message.fromMe
        ? colors.primary
        : (dark ? const Color(0xFF1C1C19) : Colors.white);
    final fg = message.fromMe ? colors.onPrimary : colors.onSurface;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Align(
        alignment: message.fromMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.82,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            border: message.fromMe
                ? null
                : Border.all(color: colors.outlineVariant.withValues(alpha: 0.60)),
          ),
          child: Column(
            crossAxisAlignment:
                message.fromMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message.body,
                style: TextStyle(fontSize: 14, color: fg, height: 1.45),
              ),
              const SizedBox(height: 4),
              Text(
                message.time,
                style: TextStyle(
                  fontSize: 10,
                  color: message.fromMe
                      ? colors.onPrimary.withValues(alpha: 0.75)
                      : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}