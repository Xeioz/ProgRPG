import 'dart:async';
import 'package:flutter/material.dart';
import '../widgets/pixel/rpg_app_bar.dart';
import 'package:provider/provider.dart';
import '../services/database_service.dart';
import '../theme/pixel_theme.dart';

class DailyRecordScreen extends StatefulWidget {
  const DailyRecordScreen({super.key});
  @override
  State<DailyRecordScreen> createState() => _DailyRecordScreenState();
}

class _DailyRecordScreenState extends State<DailyRecordScreen> {
  late Future<List<Map<String, Object?>>> _records;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _records = context.read<DatabaseService>().dailyStats();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() {
          _records = context.read<DatabaseService>().dailyStats();
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: RpgAppBar.adaptive(context,
            title: Text('DAILY RECORD', style: PixelFonts.title(size: 11))),
        body: FutureBuilder<List<Map<String, Object?>>>(
          future: _records,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                  child: TextButton(
                      onPressed: () => setState(() {
                            _records =
                                context.read<DatabaseService>().dailyStats();
                          }),
                      child: const Text('Could not load records. Retry')));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final rows = snapshot.data!;
            return ListView(padding: const EdgeInsets.all(16), children: [
              Text('PRODUCTIVITY',
                  style: PixelFonts.label(size: 14, color: PixelColors.gold)),
              const SizedBox(height: 10),
              Text(
                  'Completed ÷ scheduled daily quests × 100. Today’s score is still in progress. Misses are recorded at local midnight.',
                  style: PixelFonts.body(size: 16)),
              const SizedBox(height: 16),
              if (rows.isEmpty)
                Text('No daily quests scheduled yet. No score.',
                    style: PixelFonts.body(size: 16)),
              ...rows.map((r) => Card(
                      child: ListTile(
                    title: Text(
                        '${r['day']}  •  ${(r['score'] as num).toStringAsFixed(0)}%',
                        style:
                            PixelFonts.body(size: 18, color: PixelColors.gold)),
                    subtitle: Text(
                        '${r['completed']}/${r['scheduled']} completed • ${r['missed']} missed',
                        style: PixelFonts.body(size: 16)),
                  ))),
            ]);
          },
        ),
      );
}
