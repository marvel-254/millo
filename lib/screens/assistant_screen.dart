import 'package:flutter/material.dart';

import 'package:millo_app/services/ai_service.dart';
import 'package:millo_app/services/millo_ai.dart';
import 'package:millo_app/state/app_settings.dart';
import 'package:millo_app/state/mail_store.dart';
import 'package:millo_app/theme/phosphor.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({
    super.key,
    required this.settings,
    required this.aiService,
    required this.store,
  });

  final AppSettings settings;
  final AiService aiService;
  final MailStore store;

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      fromMe: false,
      body: 'Ask me to summarize your inbox, prioritize it, draft a reply, '
          'search by meaning, or compose an email.',
      time: 'Just now',
    ),
  ];

  final TextEditingController _controller = TextEditingController();
  late final MilloAi _ai;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _ai = MilloAi(api: widget.store.api);
  }

  static const List<String> _prompts = [
    'Summarize inbox',
    'Prioritize inbox',
    'Draft reply',
    'Search inbox',
    'Compose email',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send(String raw) async {
      final text = raw.trim();
      if (text.isEmpty || _busy) return;

      setState(() {
        _messages.add(_ChatMessage(fromMe: true, body: text, time: 'Just now'));
        _controller.clear();
        _busy = true;
      });

      try {
        final lower = text.toLowerCase();
        if (lower == 'summarize inbox') {
          await _summarizeInbox(prioritize: false);
        } else if (lower == 'prioritize inbox') {
          await _summarizeInbox(prioritize: true);
        } else if (lower == 'draft reply') {
          await _draftReply();
        } else if (lower == 'search inbox') {
          final query = await _ask('Search inbox', 'What should Millo look for?');
          if (query != null && query.isNotEmpty) await _search(query);
        } else if (lower == 'compose email') {
          final instructions = await _ask(
            'Compose email',
            'What should the email say?',
          );
          if (instructions != null && instructions.isNotEmpty) {
            await _compose(instructions);
          }
        } else if (lower.startsWith('search:')) {
          await _search(text.substring(7).trim());
        } else if (lower.startsWith('compose:')) {
          await _compose(text.substring(8).trim());
        } else {
          final reply = await _ai.chat(
            settings: widget.settings,
            message: text,
          );
          _addAssistant(reply);
        }
      } catch (error) {
        _showMessage(
          error is AiException
              ? error.message
              : 'Millo could not complete that request.',
        );
      } finally {
        if (mounted) setState(() => _busy = false);
      }
    }

    Future<void> _summarizeInbox({required bool prioritize}) async {
      if (widget.store.threads.isEmpty) {
        await widget.store.bootstrap();
      }
      final insight = await _ai.analyzeInbox(
        settings: widget.settings,
        threads: widget.store.threads,
        limit: 10,
      );
      if (insight.items.isEmpty) {
        _addAssistant('No threads available to analyze yet.');
        return;
      }
      final buffer = StringBuffer(
        prioritize ? 'Prioritized inbox\n\n' : 'Inbox summary\n\n',
      );
      for (final item in insight.prioritized) {
        final thread = item.thread;
        final insight = item.insight;
        buffer.writeln('${_priorityLabel(insight.priority)} - ${thread.senderName}');
        buffer.writeln(insight.summary);
        if (insight.actionItems.isNotEmpty) {
          buffer.writeln('Actions: ${insight.actionItems.join(' ')}');
        }
        buffer.writeln();
      }
      _addAssistant(buffer.toString().trim());
    }

    Future<void> _draftReply() async {
      if (widget.store.threads.isEmpty) {
        await widget.store.bootstrap();
      }
      final threads = widget.store.threads;
      if (threads.isEmpty) {
        _addAssistant('Connect a mailbox and sync before asking for a reply.');
        return;
      }
      final thread = threads.any((item) => item.unread)
          ? threads.firstWhere((item) => item.unread)
          : threads.first;
      final reply = await _ai.smartReply(
        settings: widget.settings,
        thread: thread,
      );
      _addAssistant('Draft reply for ${thread.senderName}\n\n$reply');
    }

    Future<void> _search(String query) async {
      if (query.isEmpty) return;
      final results = await _ai.searchThreads(
        settings: widget.settings,
        threads: widget.store.threads,
        query: query,
      );
      if (results.isEmpty) {
        _addAssistant('No threads matched that search.');
        return;
      }
      final buffer = StringBuffer('Search results\n\n');
      for (final result in results.take(8)) {
        final thread = result.thread;
        buffer.writeln(
          '${thread.senderName} - ${thread.subject}'
          '${result.semantic ? '' : ' (keyword)'}',
        );
        buffer.writeln(thread.preview);
        buffer.writeln();
      }
      _addAssistant(buffer.toString().trim());
    }

    Future<void> _compose(String instructions) async {
      if (instructions.isEmpty) {
        _addAssistant('Tell me what the email should say.');
        return;
      }
      final draft = await _ai.composeEmail(
        settings: widget.settings,
        instructions: instructions,
      );
      _addAssistant(
        draft.subject.isEmpty
            ? draft.body
            : 'Subject: ${draft.subject}\n\n${draft.body}',
      );
    }

    Future<String?> _ask(String title, String hint) async {
      final controller = TextEditingController();
      final result = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: controller,
            autofocus: true,
            minLines: 2,
            maxLines: 5,
            decoration: InputDecoration(hintText: hint),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(controller.text),
              child: const Text('Run'),
            ),
          ],
        ),
      );
      controller.dispose();
      return result;
    }

    void _addAssistant(String body) {
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(fromMe: false, body: body, time: 'Just now'));
      });
    }

    void _showMessage(String message) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }

    String _priorityLabel(String priority) {
      return switch (priority) {
        'urgent' => 'URGENT',
        'high' => 'HIGH',
        'low' => 'LOW',
        _ => 'NORMAL',
      };
    }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canSend = _controller.text.trim().isNotEmpty && !_busy;
    final connected = widget.settings.loaded && widget.store.mailbox != null;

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
                        connected ? 'Server AI' : 'Connect a mailbox',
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
                    connected ? 'Connected' : 'No mailbox',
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