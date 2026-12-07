import 'package:material_ui/material_ui.dart';

import '../models/daily_counter_model.dart';
import '../services/firestore_service.dart';

/// Membaca counter harian satu layanan secara realtime.
/// Stream dibuat sekali per layanan agar tidak berlangganan ulang
/// setiap kali widget induk di-build.
class CounterBuilder extends StatefulWidget {
  final String layananId;
  final String? tanggal;
  final Widget Function(BuildContext context, DailyCounter counter) builder;

  const CounterBuilder({
    super.key,
    required this.layananId,
    required this.builder,
    this.tanggal,
  });

  @override
  State<CounterBuilder> createState() => _CounterBuilderState();
}

class _CounterBuilderState extends State<CounterBuilder> {
  final FirestoreService _firestoreService = FirestoreService();
  late Stream<DailyCounter> _stream;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(covariant CounterBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layananId != widget.layananId ||
        oldWidget.tanggal != widget.tanggal) {
      _subscribe();
    }
  }

  void _subscribe() {
    _stream = _firestoreService.watchDailyCounter(
      layananId: widget.layananId,
      tanggal: widget.tanggal,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DailyCounter>(
      stream: _stream,
      builder: (context, snapshot) {
        return widget.builder(context, snapshot.data ?? const DailyCounter());
      },
    );
  }
}
