import 'dart:isolate';
import 'dart:math';

import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

// Isolatega beriladigan parametrlar uchun class
class SortParams {
  final int count;
  final SendPort sendPort;

  SortParams(this.count, this.sendPort);
}

// Isolate ichida bajariladigan funksiya
void sortInIsolate(SortParams params) {
  final count = params.count;
  final sendPort = params.sendPort;

  final random = Random();

  final stopwatch = Stopwatch()..start();

  // Tasodifiy sonlar yaratamiz
  List<int> numbers = List.generate(count, (_) => random.nextInt(1000000));

  // Sort qilamiz (o'sish tartibida)
  numbers.sort();

  stopwatch.stop();

  // Natijani yuboramiz: vaqt va boshidagi 10 ta son
  sendPort.send({
    'duration': stopwatch.elapsedMilliseconds,
    'top10': numbers.take(10).toList(),
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: SortIsolateExample());
  }
}

class SortIsolateExample extends StatefulWidget {
  const SortIsolateExample({super.key});

  @override
  State<SortIsolateExample> createState() => _SortIsolateExampleState();
}

class _SortIsolateExampleState extends State<SortIsolateExample> {
  final TextEditingController _controller = TextEditingController(
    text: "100000",
  );
  String _result = "";
  bool _isSorting = false;

  void _startSorting() async {
    final input = _controller.text.trim();
    final count = int.tryParse(input);

    if (count == null || count <= 0) {
      setState(() {
        _result = "Iltimos, musbat butun son kiriting.";
      });
      return;
    }

    setState(() {
      _isSorting = true;
      _result = "Saralash davom etmoqda...";
    });

    // ReceivePort orqali natijani olamiz
    ReceivePort receivePort = ReceivePort();

    // Isolateni ishga tushiramiz
    await Isolate.spawn(sortInIsolate, SortParams(count, receivePort.sendPort));

    // Natijani kutamiz
    final data = await receivePort.first as Map;

    final durationMs = data['duration'];
    final top10 = data['top10'] as List<int>;

    setState(() {
      _isSorting = false;
      _result =
          "Saralash vaqti: ${(durationMs / 1000).toStringAsFixed(3)} sekund\n"
          "Dastlabki 10 son: $top10";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Isolate Sorting ")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            const Text("Nechta son yaratilsin?"),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              enabled: !_isSorting,
              decoration: const InputDecoration(hintText: "Masalan: 100000"),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isSorting ? null : _startSorting,
              child: const Text("Saralash"),
            ),
            const SizedBox(height: 20),
            Text(_result, style: const TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
