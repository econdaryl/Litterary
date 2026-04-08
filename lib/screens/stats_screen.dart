import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/entry.dart';
import '../services/database_service.dart';
import '../services/export_service.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  final _db = DatabaseService();
  final _export = ExportService();

  List<Entry> _entries = [];
  Map<String, int> _byDate = {};
  bool _loading = true;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final entries = await _db.getAllEntries();
    final byDate = await _db.getCountsByDate();
    setState(() {
      _entries = entries;
      _byDate = byDate;
      _loading = false;
    });
  }

  Future<void> _exportCsv() async {
    setState(() => _exporting = true);
    try {
      await _export.exportToCsv(_entries);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  String get _todayKey =>
      DateFormat('yyyy-MM-dd').format(DateTime.now());

  int get _todayCount => _byDate[_todayKey] ?? 0;

  double get _avgPerDay {
    if (_byDate.isEmpty) return 0;
    final total = _byDate.values.reduce((a, b) => a + b);
    return total / _byDate.length;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final sortedDates = _byDate.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final maxCount =
        _byDate.values.isEmpty ? 1 : _byDate.values.reduce((a, b) => a > b ? a : b);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stats'),
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (_exporting)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.ios_share_rounded),
              tooltip: 'Export CSV',
              onPressed: _entries.isEmpty ? null : _exportCsv,
            ),
        ],
      ),
      body: _entries.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.analytics_outlined,
                      size: 64, color: colors.onSurfaceVariant),
                  const SizedBox(height: 16),
                  Text('No data yet',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(color: colors.onSurfaceVariant)),
                  const SizedBox(height: 8),
                  Text('Go tap the counter!',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: colors.onSurfaceVariant)),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                // ── Summary cards ──────────────────────────────────
                Row(
                  children: [
                    _StatCard(
                      label: 'Total',
                      value: '${_entries.length}',
                      icon: Icons.pin_drop_rounded,
                      color: colors.primaryContainer,
                      onColor: colors.onPrimaryContainer,
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: 'Today',
                      value: '$_todayCount',
                      icon: Icons.today_rounded,
                      color: colors.secondaryContainer,
                      onColor: colors.onSecondaryContainer,
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      label: 'Avg/day',
                      value: _avgPerDay.toStringAsFixed(1),
                      icon: Icons.show_chart_rounded,
                      color: colors.tertiaryContainer,
                      onColor: colors.onTertiaryContainer,
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // ── Bar chart ──────────────────────────────────────
                Text(
                  'Entries by Day',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ...sortedDates.map(
                  (e) => _DateBar(
                    date: e.key,
                    count: e.value,
                    maxCount: maxCount,
                    color: colors.primary,
                    isToday: e.key == _todayKey,
                  ),
                ),

                const SizedBox(height: 28),

                // ── Recent entries list ────────────────────────────
                Row(
                  children: [
                    Text(
                      'Recent Entries',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const Spacer(),
                    Text(
                      'showing ${_entries.take(30).length} of ${_entries.length}',
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ..._entries.take(30).map(
  (e) => Dismissible(
    key: ValueKey(e.id),
    direction: DismissDirection.endToStart,
    background: Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.delete_rounded, color: colors.onErrorContainer),
    ),
    confirmDismiss: (_) async {
      return await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete entry?'),
          content: const Text('This cannot be undone.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              child: const Text('Delete'),
            ),
          ],
        ),
      );
    },
    onDismissed: (_) async {
      await _db.deleteEntry(e.id!);
      setState(() {
        _entries.removeWhere((entry) => entry.id == e.id);
        _byDate.clear();
        _db.getCountsByDate().then((d) => setState(() => _byDate = d));
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Entry deleted'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    },
    child: _EntryTile(entry: e),
  ),
),
              ],
            ),

      floatingActionButton: _entries.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: _exporting ? null : _exportCsv,
              icon: const Icon(Icons.download_rounded),
              label: const Text('Export CSV'),
            ),
    );
  }
}

// ── Widgets ────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color onColor;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: onColor, size: 18),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: onColor,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                  fontSize: 11, color: onColor.withOpacity(0.75)),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateBar extends StatelessWidget {
  final String date;
  final int count;
  final int maxCount;
  final Color color;
  final bool isToday;

  const _DateBar({
    required this.date,
    required this.count,
    required this.maxCount,
    required this.color,
    this.isToday = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fraction = maxCount > 0 ? count / maxCount : 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              isToday
                  ? 'Today'
                  : DateFormat('MMM d').format(DateTime.parse(date)),
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: isToday ? FontWeight.bold : null,
                color: isToday ? color : null,
              ),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                Container(
                  height: 22,
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                FractionallySizedBox(
                  widthFactor: fraction.clamp(0.0, 1.0),
                  child: Container(
                    height: 22,
                    decoration: BoxDecoration(
                      color: color.withOpacity(isToday ? 0.85 : 0.60),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 24,
            child: Text(
              '$count',
              style: theme.textTheme.bodySmall
                  ?.copyWith(fontWeight: FontWeight.w600),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  final Entry entry;

  const _EntryTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final local = entry.timestamp.toLocal();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          radius: 18,
          child: Icon(Icons.location_on_rounded,
              color: colors.onPrimaryContainer, size: 16),
        ),
        title: Text(
          '${entry.latitude.toStringAsFixed(5)},  ${entry.longitude.toStringAsFixed(5)}',
          style: theme.textTheme.bodyMedium,
        ),
        subtitle: Text(
          DateFormat('EEE MMM d · HH:mm:ss').format(local),
          style: theme.textTheme.bodySmall
              ?.copyWith(color: colors.onSurfaceVariant),
        ),
        trailing: entry.note != null && entry.note!.isNotEmpty
            ? Icon(Icons.notes_rounded,
                size: 16, color: colors.onSurfaceVariant)
            : null,
      ),
    );
  }
}
