import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Bump when what we collect changes, so users are asked again.
const _consentKey = 'magnet_sensor_consent_v1';

/// Asks once for permission to use the magnetometer and record sessions on
/// the device. Android has no runtime permission for the magnetometer, so
/// this in-app consent is the only prompt. Returns whether the user agreed.
Future<bool> ensureSensorConsent(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(_consentKey) ?? false) return true;
  if (!context.mounted) return false;

  final agreed = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (d) => AlertDialog(
      icon: const Icon(Icons.sensors),
      title: const Text('Allow sensor access?'),
      content: const Text(
        'Magnet Draw reads the phone\'s magnetometer to track the magnet '
        'pen.\n\n'
        'Each session (sensor readings, calibration and your traces) is '
        'saved on this device to help improve tracking. Nothing leaves the '
        'phone unless you share it from Recorded Sessions.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(d, false),
          child: const Text("Don't allow"),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(d, true),
          child: const Text('Allow'),
        ),
      ],
    ),
  );
  if (agreed ?? false) {
    await prefs.setBool(_consentKey, true);
    return true;
  }
  return false;
}
