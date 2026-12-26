import 'package:flutter/material.dart';

import 'package:millo_app/theme/phosphor.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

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

  void _send(String text, {String? reply}) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    setState(() {
      _messages.add(
        _ChatMessage(fromMe: true, body: trimmed, time: 'Just now'),
      );
      _messages.add(
        _ChatMessage(
          fromMe: false,
          body: reply ?? 'Noted. I will keep this on your device.',
          time: 'Just now',
        ),
      );
    });
    _controller.clear();
  }

  String _replyFor(String prompt) {
    return switch (prompt) {
      'Summarize unread' => 'Four threads need attention. Sam Rivera is asking '
          'about the lease renewal and parking, and the Kilimani listing is new.',
      'Draft a reply' => 'I can draft a reply to Sam. Say the word and I will '
          'keep it on your device.',
      _ => 'The lease signature is the only hard deadline this week.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canSend = _controller.text.trim().isNotEmpty;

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
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Millo', style: theme.textTheme.titleMedium),
                    Text(
                      'Local demo assistant',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: colors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Demo',
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.primary,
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
                      onPressed: () => _send(prompt, reply: _replyFor(prompt)),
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
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return _ChatBubble(
                  message: message,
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

class _ChatMessage {
  const _ChatMessage({required this.fromMe, required this.body, required this.time});

  final bool fromMe;
  final String body;
  final String time;
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.message, required this.dark});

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