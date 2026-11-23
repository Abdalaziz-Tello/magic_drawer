import 'package:material_ui/material_ui.dart';

/// Collects the background field with the magnet away.
class BaselineView extends StatelessWidget {
  const BaselineView({super.key, required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text(
            'Move the magnet away and keep the phone still',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 24),
          LinearProgressIndicator(value: progress),
        ],
      ),
    );
  }
}
