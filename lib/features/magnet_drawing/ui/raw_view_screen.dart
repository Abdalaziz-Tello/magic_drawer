import 'dart:async';
import 'dart:collection';

import 'package:material_ui/material_ui.dart';

import '../data/ios_magnetometer_source.dart';
import '../data/magnetometer_source.dart';
import '../domain/field_sample.dart';
import '../domain/rate_meter.dart';
import '../domain/vec3.dart';
import 'field_chart_painter.dart';

/// Live raw magnetometer readout for range and saturation testing.
class RawViewScreen extends StatefulWidget {
  const RawViewScreen({super.key, this.source});

  final MagnetometerSource? source;

  @override
  State<RawViewScreen> createState() => _RawViewScreenState();
}

class _RawViewScreenState extends State<RawViewScreen> {
  static const _historyLength = 1000; // ~10 s at 100 Hz

  late final MagnetometerSource _source =
      widget.source ?? createPlatformMagnetometerSource();
  StreamSubscription<FieldSample>? _sub;
  SourceInfo? _info;
  final _rate = RateMeter();
  final Queue<Vec3> _history = Queue();
  Vec3 _raw = Vec3.zero;
  Vec3 _zero = Vec3.zero;
  double _hz = 0;
  int _revision = 0;
  String? _error;
  Timer? _repaint;

  @override
  void initState() {
    super.initState();
    _source
        .info()
        .then((i) {
          if (mounted) setState(() => _info = i);
        })
        .catchError((Object e) {
          if (mounted) setState(() => _error = '$e');
        });
    _sub = _source.samples().listen(
      _onSample,
      onError: (Object e) {
        if (mounted) setState(() => _error = '$e');
      },
    );
  }

  void _onSample(FieldSample s) {
    _raw = s.field;
    _hz = _rate.add(s.timestamp);
    _history.addLast(s.field - _zero);
    while (_history.length > _historyLength) {
      _history.removeFirst();
    }
    _revision++;
    // Repaint at most every 16 ms, always including the latest sample.
    _repaint ??= Timer(const Duration(milliseconds: 16), () {
      _repaint = null;
      if (mounted) setState(() {});
    });
  }

  double get _saturationUt {
    final max = _info?.maxRangeUt;
    return max != null ? max * 0.95 : iosSaturationUt;
  }

  bool get _saturated =>
      _raw.x.abs() >= _saturationUt ||
      _raw.y.abs() >= _saturationUt ||
      _raw.z.abs() >= _saturationUt;

  @override
  void dispose() {
    _repaint?.cancel();
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = _raw - _zero;
    String f(double d) => d.toStringAsFixed(1);
    return Scaffold(
      appBar: AppBar(title: const Text('Raw Magnetometer')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            Text(
              'Source: ${_info?.label ?? '…'}   '
              'Max range: ${_info?.maxRangeUt?.toStringAsFixed(0) ?? 'n/a'} µT   '
              'Rate: ${_hz.toStringAsFixed(0)} Hz',
            ),
            const SizedBox(height: 8),
            if (_saturated)
              Container(
                width: double.infinity,
                color: Colors.red,
                padding: const EdgeInsets.all(8),
                child: const Text(
                  'SATURATED — move the magnet further away',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            const SizedBox(height: 8),
            DefaultTextStyle.merge(
              style: const TextStyle(
                fontSize: 20,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'bx ${f(v.x)} µT',
                    style: TextStyle(color: FieldChartPainter.colors[0]),
                  ),
                  Text(
                    'by ${f(v.y)} µT',
                    style: TextStyle(color: FieldChartPainter.colors[1]),
                  ),
                  Text(
                    'bz ${f(v.z)} µT',
                    style: TextStyle(color: FieldChartPainter.colors[2]),
                  ),
                  Text('|B| ${f(v.length)} µT'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: CustomPaint(
                size: Size.infinite,
                painter: FieldChartPainter(
                  _history.toList(growable: false),
                  revision: _revision,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                FilledButton(
                  onPressed: () => setState(() {
                    _zero = _raw;
                    _history.clear();
                  }),
                  child: const Text('Zero'),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: () => setState(() {
                    _zero = Vec3.zero;
                    _history.clear();
                  }),
                  child: const Text('Unzero'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Press Zero with the magnet far away, then move it around '
              'the paper to see the range.',
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
