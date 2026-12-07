import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Membangun ulang anaknya setiap 30 detik dengan waktu sekarang.
///
/// Dipakai untuk perkiraan jam dilayani: jika antrean tidak bergerak,
/// perkiraan tetap maju mengikuti jam, bukan tertahan di jam lama.
class MinuteTicker extends StatefulWidget {
  final Widget Function(BuildContext context, DateTime now) builder;

  const MinuteTicker({super.key, required this.builder});

  @override
  State<MinuteTicker> createState() => _MinuteTickerState();
}

class _MinuteTickerState extends State<MinuteTicker> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, DateTime.now());
}
