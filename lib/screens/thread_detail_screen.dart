import 'dart:async';

import 'package:flutter/material.dart';

import 'package:millo_app/models/thread.dart';
import 'package:millo_app/services/ai_service.dart';
import 'package:millo_app/services/millo_ai.dart';
import 'package:millo_app/services/millo_api.dart';
import 'package:millo_app/state/app_settings.dart';
import 'package:millo_app/state/mail_store.dart';
import 'package:millo_app/theme/phosphor.dart';

class ThreadDetailScreen extends StatefulWidget {
  const ThreadDetailScreen({
    super.key,
    required this.threadId,
    required this.store,
    required this.settings,
  });

  final String threadId;
  final MailStore store;
  final AppSettings settings;

  @override
  State<ThreadDetailScreen> createState() => _ThreadDetailScreenState();
}

class _ThreadDetailScreenState extends State<ThreadDetailScreen> {
  final TextEditingController _controller = TextEditingController();
  Thread? _thread;
  bool _loading = true;
  bool _sending = false;
  bool _aiBusy = false;
  String? _error;
  late final MilloAi _ai = MilloAi(api: widget.store.api);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.store.markRead(widget.threadId));
    });
    _loadThread();
  }

  Future<void> _loadThread() async {
    setState(() {
      _loading = true;
    });
    try {
      _thread = await widget.store.loadThread(widget.threadId);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not load this thread.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final thread = _thread ?? widget.store.findThread(widget.threadId);

    if (_loading && thread == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text('Message'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (thread == null) {
      return Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text('Message'),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error ?? 'This thread is no longer available'),
              const SizedBox(height: 12),
              FilledButton(onPressed: _loadThread, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final canSend = _controller.text.trim().isNotEmpty && !_sending;

    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text(
              thread.subject,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium,
            ),
            actions: [
              IconButton(
                tooltip: 'AI insights',
                onPressed: _aiBusy ? null : _showInsights,
                icon: Icon(PhRegular.sparkle, size: 20),
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                  itemCount: thread.messages.length,
                  itemBuilder: (context, index) {
                    final message = thread.messages[index];
                    return _MessageBubble(
                      message: message,
                      senderName: thread.senderName,
                      isMe: message.fromMe,
                      dark: dark,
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
                        maxLines: 5,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Reply to ${thread.senderName}',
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
                    IconButton(
                      tooltip: 'Smart reply',
                      onPressed: _aiBusy ? null : _smartReply,
                      icon: Icon(PhRegular.sparkle, size: 20),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Save draft',
                      onPressed: canSend ? _saveDraft : null,
                      icon: Icon(PhRegular.notePencil),
                    ),
                    const SizedBox(width: 4),
                    FilledButton(
                      onPressed: canSend ? () => _send() : null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                      child: _sending
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Send'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      final thread = await widget.store.reply(widget.threadId, text);
      if (!mounted) return;
      _thread = thread;
      _controller.clear();
      setState(() {});
      _showMessage('Reply sent');
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        error is ApiException ? error.message : 'Could not send reply.',
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _smartReply() async {
    final thread = _thread ?? widget.store.findThread(widget.threadId);
    if (thread == null) return;
    setState(() => _aiBusy = true);
    try {
      final body = await _ai.smartReply(
        settings: widget.settings,
        thread: thread,
      );
      if (!mounted) return;
      _controller.text = body;
      _showMessage('Draft ready. Review before sending.');
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        error is AiException
            ? error.message
            : 'Millo could not write a reply.',
      );
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  Future<void> _showInsights() async {
    final thread = _thread ?? widget.store.findThread(widget.threadId);
    if (thread == null) return;
    setState(() => _aiBusy = true);
    try {
      final insight = await _ai.analyzeThread(
        settings: widget.settings,
        thread: thread,
      );
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Text(
                'AI insights',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              _InsightBlock(
                title: 'Summary',
                children: [insight.summary],
              ),
              if (insight.actionItems.isNotEmpty)
                _InsightBlock(
                  title: 'Actions',
                  children: insight.actionItems,
                ),
              if (insight.keyPoints.isNotEmpty)
                _InsightBlock(
                  title: 'Key points',
                  children: insight.keyPoints,
                ),
              if (insight.meeting != null && !insight.meeting!.isEmpty)
                _InsightBlock(
                  title: 'Meeting',
                  children: [
                    insight.meeting!.title,
                    insight.meeting!.when,
                    if (insight.meeting!.attendees.isNotEmpty)
                      'Attendees: ${insight.meeting!.attendees.join(', ')}',
                  ],
                ),
              if (insight.spam)
                _InsightBlock(
                  title: 'Spam check',
                  children: [insight.spamReason],
                ),
            ],
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        error is AiException
            ? error.message
            : 'Millo could not analyze this thread.',
      );
    } finally {
      if (mounted) setState(() => _aiBusy = false);
    }
  }

  void _saveDraft() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final thread = widget.store.findThread(widget.threadId);
    if (thread == null) return;

    widget.store.saveDraft(
      threadId: thread.id,
      recipient: thread.senderName,
      subject: thread.subject,
      body: text,
    );
    _controller.clear();
    setState(() {});

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Draft saved'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}

class _InsightBlock extends StatelessWidget {
  const _InsightBlock({required this.title, required this.children});

  final String title;
  final List<String> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 6),
          for (final child in children)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(child, style: theme.textTheme.bodyMedium),
            ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.senderName,
    required this.isMe,
    required this.dark,
  });

  final Message message;
  final String senderName;
  final bool isMe;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final bg = isMe
        ? colors.primary
        : (dark ? const Color(0xFF1C1C19) : Colors.white);
    final fg = isMe ? colors.onPrimary : colors.onSurface;
    final border = isMe
        ? null
        : Border.all(color: colors.outlineVariant.withValues(alpha: 0.60));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.80,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(18),
            border: border,
          ),
          child: Column(
            crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isMe)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    senderName,
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              Text(
                message.body,
                style: TextStyle(fontSize: 14, color: fg, height: 1.45),
              ),
              const SizedBox(height: 4),
              Text(
                message.time,
                style: TextStyle(
                  fontSize: 10,
                  color: isMe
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