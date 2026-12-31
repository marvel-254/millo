import 'package:flutter/material.dart';

import 'package:millo_app/models/thread.dart';
import 'package:millo_app/services/ai_service.dart';
import 'package:millo_app/services/millo_ai.dart';
import 'package:millo_app/state/app_settings.dart';
import 'package:millo_app/state/mail_store.dart';
import 'package:millo_app/theme/phosphor.dart';
import 'package:millo_app/widgets/glass_card.dart';
import 'package:millo_app/screens/thread_detail_screen.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({
    super.key,
    required this.store,
    required this.settings,
  });

  final MailStore store;
  final AppSettings settings;

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String _filter = 'All';
  late final MilloAi _ai;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _ai = MilloAi(api: widget.store.api);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) => _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final query = _query.trim().toLowerCase();

    final threads = widget.store.threads.where((thread) {
      if (_filter == 'Unread' && !thread.unread) return false;
      if (query.isEmpty) return true;
      return thread.senderName.toLowerCase().contains(query) ||
          thread.subject.toLowerCase().contains(query) ||
          thread.preview.toLowerCase().contains(query);
    }).toList();

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 4),
            child: Row(
              children: [
                Text('Inbox', style: theme.textTheme.displayLarge),
                const Spacer(),
                if (widget.store.unreadCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: colors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${widget.store.unreadCount} unread',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'AI inbox insights',
                  onPressed: widget.store.loading || _busy
                      ? null
                      : _showInsights,
                  icon: Icon(PhRegular.sparkle, size: 20),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search messages',
                prefixIcon: Icon(PhRegular.magnifyingGlass, size: 20),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: Icon(PhRegular.x, size: 18),
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
                filled: true,
                fillColor: colors.surface.withValues(alpha: 0.60),
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.60)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.60)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: colors.primary),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Row(
              children: [
                _FilterChip(
                  label: 'All',
                  selected: _filter == 'All',
                  onTap: () => setState(() => _filter = 'All'),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Unread',
                  selected: _filter == 'Unread',
                  onTap: () => setState(() => _filter = 'Unread'),
                ),
              ],
            ),
          ),
          Expanded(
            child: threads.isEmpty
                ? _EmptyState(
                    onReset: () {
                      _searchController.clear();
                      setState(() {
                        _query = '';
                        _filter = 'All';
                      });
                    },
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: threads.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final thread = threads[index];
                      return _ThreadTile(
                        thread: thread,
                        onTap: () => _openThread(context, thread),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showInsights() async {
    setState(() => _busy = true);
    try {
      final insight = await _ai.analyzeInbox(
        settings: widget.settings,
        threads: widget.store.threads,
        limit: 8,
      );
      if (!mounted) return;
      if (insight.items.isEmpty) {
        _showMessage('No threads available to analyze yet.');
        return;
      }
      final items = insight.prioritized;
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final thread = item.thread;
              final insight = item.insight;
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: GlassCard(
                  blur: 12,
                  cornerRadius: 20,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _PriorityBadge(priority: insight.priority),
                          const Spacer(),
                          Text(
                            thread.time,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        thread.senderName,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        thread.subject,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Text(insight.summary),
                      if (insight.actionItems.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Actions: ${insight.actionItems.join(' ')}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      if (insight.meeting != null && !insight.meeting!.isEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Meeting: ${insight.meeting!.title} ${insight.meeting!.when}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      if (insight.spam) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Likely spam: ${insight.spamReason}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      _showMessage(
        error is AiException
            ? error.message
            : 'Millo could not analyze the inbox.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _openThread(BuildContext context, Thread thread) {
    widget.store.markRead(thread.id);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ThreadDetailScreen(
          threadId: thread.id,
          store: widget.store,
          settings: widget.settings,
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: selected ? colors.primary : colors.surface.withValues(alpha: 0.60),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: selected ? colors.onPrimary : colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _ThreadTile extends StatelessWidget {
  const _ThreadTile({required this.thread, required this.onTap});

  final Thread thread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final fill = (dark ? const Color(0xFF1C1C19) : Colors.white).withValues(alpha: 0.72);
    final border = (dark ? const Color(0xFF59413A) : const Color(0xFFE1BFB5))
        .withValues(alpha: 0.60);

    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.primary.withValues(alpha: 0.12),
              ),
              child: Center(
                child: Text(
                  thread.initial,
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          thread.senderName,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: thread.unread ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        thread.time,
                        style: TextStyle(
                          fontSize: 11,
                          color: colors.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    thread.subject,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: thread.unread ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    thread.preview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  const _PriorityBadge({required this.priority});

  final String priority;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = switch (priority) {
      'urgent' => colors.error,
      'high' => colors.tertiary,
      'low' => colors.onSurfaceVariant,
      _ => colors.primary,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        priority.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              PhRegular.magnifyingGlass,
              size: 40,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No messages match',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              'Try a different search or clear the filter.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            TextButton(onPressed: onReset, child: const Text('Clear filters')),
          ],
        ),
      ),
    );
  }
}