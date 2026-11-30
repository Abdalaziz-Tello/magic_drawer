import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../data/session_log_store.dart';

/// Lists recorded magnet sessions and exports them through the share sheet.
class SessionsScreen extends StatefulWidget {
  const SessionsScreen({super.key, this.store});

  final SessionLogStore? store;

  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
  late final SessionLogStore _store = widget.store ?? SessionLogStore();
  late Future<List<File>> _files = _store.list();

  void _reload() => setState(() => _files = _store.list());

  Future<void> _share(List<File> files, Rect? origin) async {
    if (files.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            for (final f in files)
              XFile(f.path, mimeType: 'application/x-ndjson'),
          ],
          subject: 'Magnet drawing sessions',
          sharePositionOrigin: origin,
        ),
      );
    } on Object catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Share failed: $e')));
    }
  }

  Future<void> _deleteAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => AlertDialog(
        title: const Text('Delete all sessions?'),
        content: const Text('Export them first if you still need them.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _store.deleteAll();
    } on Object catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
    if (mounted) _reload();
  }

  /// Share-sheet anchor for iPad, from the tapped widget.
  Rect? _originOf(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    return box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  }

  static String _size(int bytes) => bytes < 1024 * 1024
      ? '${(bytes / 1024).toStringAsFixed(0)} KB'
      : '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';

  static String _name(File f) =>
      f.uri.pathSegments.last.replaceAll(SessionLogStore.extension, '');

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<File>>(
      future: _files,
      builder: (context, snap) {
        final files = snap.data ?? const <File>[];
        return Scaffold(
          appBar: AppBar(
            title: const Text('Recorded sessions'),
            actions: [
              Builder(
                builder: (b) => IconButton(
                  tooltip: 'Share all',
                  icon: const Icon(Icons.ios_share),
                  onPressed: files.isEmpty
                      ? null
                      : () => _share(files, _originOf(b)),
                ),
              ),
              IconButton(
                tooltip: 'Delete all',
                icon: const Icon(Icons.delete_outline),
                onPressed: files.isEmpty ? null : _deleteAll,
              ),
            ],
          ),
          body: switch (snap) {
            AsyncSnapshot(hasError: true) => Center(
              child: Text('Could not read sessions: ${snap.error}'),
            ),
            AsyncSnapshot(connectionState: ConnectionState.done)
                when files.isEmpty =>
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No sessions yet. Every Magnet Draw session is recorded '
                    'here on the device until you share or delete it.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            AsyncSnapshot(connectionState: ConnectionState.done) =>
              RefreshIndicator(
                onRefresh: () async => _reload(),
                child: ListView.builder(
                  itemCount: files.length,
                  itemBuilder: (context, i) {
                    final f = files[i];
                    return ListTile(
                      title: Text(_name(f)),
                      subtitle: Text(_size(f.lengthSync())),
                      trailing: Builder(
                        builder: (b) => IconButton(
                          tooltip: 'Share',
                          icon: const Icon(Icons.share),
                          onPressed: () => _share([f], _originOf(b)),
                        ),
                      ),
                    );
                  },
                ),
              ),
            _ => const Center(child: CircularProgressIndicator()),
          },
        );
      },
    );
  }
}
