import 'package:flutter/material.dart';

import 'package:millo_app/screens/assistant_screen.dart';
import 'package:millo_app/screens/drafts_screen.dart';
import 'package:millo_app/screens/inbox_screen.dart';
import 'package:millo_app/screens/settings_screen.dart';
import 'package:millo_app/services/ai_service.dart';
import 'package:millo_app/state/app_settings.dart';
import 'package:millo_app/state/mail_store.dart';
import 'package:millo_app/theme/phosphor.dart';

const List<String> _navLabels = ['Inbox', 'Millo', 'Drafts', 'Settings'];

class MilloShell extends StatefulWidget {
  const MilloShell({
    super.key,
    required this.settings,
    required this.threads,
  });

  final AppSettings settings;
  final MailStore threads;

  @override
  State<MilloShell> createState() => _MilloShellState();
}

class _MilloShellState extends State<MilloShell> {
  int _tab = 0;
  double _lastOffset = 0;
  final ValueNotifier<bool> _expanded = ValueNotifier<bool>(true);
  late final AiService _aiService = AiService();

  @override
  void dispose() {
    _aiService.dispose();
    _expanded.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    setState(() => _tab = index);
    _lastOffset = 0;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      body: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollUpdateNotification) {
            final offset = notification.metrics.pixels;
            final delta = offset - _lastOffset;
            _lastOffset = offset;
            if (delta > 0 && offset > 60) {
              if (_expanded.value) _expanded.value = false;
            } else if (delta < -12) {
              if (!_expanded.value) _expanded.value = true;
            }
          }
          return false;
        },
        child: IndexedStack(
          index: _tab,
          children: [
            InboxScreen(store: widget.threads, settings: widget.settings),
            AssistantScreen(
              settings: widget.settings,
              aiService: _aiService,
              store: widget.threads,
            ),
            DraftsScreen(store: widget.threads),
            SettingsScreen(settings: widget.settings, mailStore: widget.threads),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        key: const Key('navbar'),
        padding: EdgeInsets.fromLTRB(16, 0, 16, 12 + bottomInset),
        child: SizedBox(
          height: 88,
          child: ValueListenableBuilder<bool>(
          valueListenable: _expanded,
          builder: (context, expanded, _) {
            return AnimatedSize(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              child: expanded
                  ? _ExpandedDock(tab: _tab, onSelect: _selectTab)
                  : _CollapsedPill(
                      tab: _tab,
                      onSelect: _selectTab,
                      onExpand: () => _expanded.value = true,
                    ),
            );
          },
        ),
      ),
      ),
    );
  }
}

class _ExpandedDock extends StatelessWidget {
  const _ExpandedDock({required this.tab, required this.onSelect});

  final int tab;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final fill = (dark ? const Color(0xFF20201D) : Colors.white).withValues(alpha: 0.92);
    final border = (dark ? const Color(0xFF59413A) : const Color(0xFFE1BFB5))
        .withValues(alpha: 0.60);

    return Center(
      child: Container(
        width: 358,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            for (var i = 0; i < _navLabels.length; i++) ...[
              Expanded(
                child: _NavTab(
                  index: i,
                  selected: i == tab,
                  onSelect: onSelect,
                  navKey: ValueKey('nav-$i'),
                ),
              ),
              if (i < _navLabels.length - 1) const SizedBox(width: 4),
            ],
          ],
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.index,
    required this.selected,
    required this.onSelect,
    this.navKey,
  });

  final int index;
  final bool selected;
  final ValueChanged<int> onSelect;
  final Key? navKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final icon = selected
        ? _navIcon(index, fill: true)
        : _navIcon(index, fill: false);

    return InkWell(
      key: navKey,
      borderRadius: BorderRadius.circular(20),
      onTap: () => onSelect(index),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? colors.surfaceContainerHighest.withValues(alpha: 0.70)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: selected ? colors.primary : colors.onSurfaceVariant),
            const SizedBox(height: 4),
            Text(
              _navLabels[index],
              style: (theme.textTheme.labelMedium ?? const TextStyle()).copyWith(
                fontSize: 11,
                color: selected ? colors.primary : colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CollapsedPill extends StatelessWidget {
  const _CollapsedPill({
    required this.tab,
    required this.onSelect,
    required this.onExpand,
  });

  final int tab;
  final ValueChanged<int> onSelect;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final fill = (dark ? const Color(0xFF20201D) : Colors.white).withValues(alpha: 0.92);
    final border = (dark ? const Color(0xFF59413A) : const Color(0xFFE1BFB5))
        .withValues(alpha: 0.60);

    return Center(
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: onExpand,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Icon(_navIcon(tab, fill: true), size: 18, color: colors.primary),
                    const SizedBox(width: 8),
                    Text(
                      _navLabels[tab],
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurface,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(PhRegular.caretUp, size: 16, color: colors.onSurfaceVariant),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(width: 1, height: 20, color: border),
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => onSelect(1),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    Icon(PhRegular.sparkle, size: 16, color: colors.onPrimary),
                    const SizedBox(width: 6),
                    Text(
                      'Ask Millo',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: colors.onPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _navIcon(int index, {required bool fill}) {
  if (fill) {
    return switch (index) {
      0 => PhFill.tray,
      1 => PhFill.sparkle,
      2 => PhFill.notePencil,
      _ => PhFill.slidersHorizontal,
    };
  }
  return switch (index) {
    0 => PhRegular.tray,
    1 => PhRegular.sparkle,
    2 => PhRegular.notePencil,
    _ => PhRegular.slidersHorizontal,
  };
}