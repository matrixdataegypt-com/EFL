import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/efl_colors.dart';
import '../../providers/app_providers.dart';
import '../../shared/widgets/efl_app_bar.dart';
import '../../shared/widgets/efl_widgets.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _loading = true;
  List<dynamic> _items = [];
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await ref.read(apiClientProvider).get('/notifications') as Map<String, dynamic>;
      setState(() {
        _items = (res['items'] as List?) ?? [];
        _unread = (res['unreadCount'] as num?)?.toInt() ?? 0;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _markAllRead() async {
    await ref.read(apiClientProvider).post('/notifications/read-all');
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: EflAppBar(
        title: 'Notifications',
        subtitle: '$_unread Unread',
        showBack: true,
        showBell: false,
        extraAction: TextButton(
          onPressed: _markAllRead,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: EflColors.red, borderRadius: BorderRadius.circular(14)),
            child: const Text('Mark Read', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _items.isEmpty
              ? const EflStatusView(
                  icon: Icons.notifications_none,
                  title: 'No notifications yet',
                  message: 'Deadlines, live match alerts, and league updates will appear here.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length,
                  itemBuilder: (_, i) {
                    final n = _items[i] as Map<String, dynamic>;
                    final unread = n['isRead'] != true;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: unread ? EflColors.red.withValues(alpha: 0.45) : Theme.of(context).colorScheme.outline),
                      ),
                      child: ListTile(
                        leading: Icon(
                          unread ? Icons.circle : Icons.check_circle_outline,
                          color: unread ? EflColors.red : EflColors.lightMuted,
                          size: unread ? 12 : 20,
                        ),
                        title: Text(n['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                        subtitle: Text(n['body']?.toString() ?? '', style: const TextStyle(fontSize: 12.5)),
                        onTap: () async {
                          if (unread) {
                            await ref.read(apiClientProvider).patch('/notifications/${n['id']}/read');
                            _load();
                          }
                        },
                      ),
                    );
                  },
                ),
    );
  }
}
