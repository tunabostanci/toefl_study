import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../logic/app_state.dart';
import '../logic/quiz.dart';
import '../colors.dart';

final FlutterTts _tts = FlutterTts();
Future<void> speak(String text) async {
  try {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.45);
    await _tts.stop();
    await _tts.speak(text);
  } catch (_) {}
}

class SpeakButton extends StatelessWidget {
  final String text;
  const SpeakButton(this.text, {super.key});
  @override
  Widget build(BuildContext context) => IconButton.filledTonal(
        tooltip: 'Dinle',
        icon: const Icon(Icons.volume_up_rounded),
        onPressed: () => speak(text),
      );
}

class AnswerLog {
  final Question q;
  final bool ok;
  AnswerLog(this.q, this.ok);
}

Future<void> openQuiz(BuildContext context, List<Question> qs, String title,
    {bool daily = false}) {
  if (qs.isEmpty) return Future.value();
  return Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => QuizScreen(questions: qs, title: title, daily: daily)));
}

class QuizScreen extends StatefulWidget {
  final List<Question> questions;
  final String title;
  final bool daily;
  const QuizScreen(
      {super.key,
      required this.questions,
      required this.title,
      this.daily = false});
  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int i = 0;
  int? picked;
  final log = <AnswerLog>[];

  Question get q => widget.questions[i];
  int get n => widget.questions.length;

  Future<void> _pick(int j) async {
    if (picked != null) return;
    setState(() => picked = j);
    final ok = j == q.answer;
    log.add(AnswerLog(q, ok));
    await AppState.I.mark(q.key, ok);
  }

  Future<void> _next() async {
    if (i + 1 < n) {
      setState(() {
        i++;
        picked = null;
      });
      return;
    }
    final score = log.where((l) => l.ok).length;
    if (widget.daily) {
      await AppState.I.saveDaily((score * 100 / n).round(), n);
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => ResultScreen(title: widget.title, log: log)));
  }

  Future<bool> _confirmExit() async {
    if (log.isEmpty) return true;
    final r = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Sınavdan çıkılsın mı?'),
        content: const Text(
            'Verdiğin cevaplar kaydedildi ama bu sınavın sonucu tamamlanmayacak.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Devam et')),
          FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Çık')),
        ],
      ),
    );
    return r ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final answered = picked != null;
    final correct = picked == q.answer;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmExit()) nav.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (i + (answered ? 1 : 0)) / n,
              minHeight: 10,
              color: coral,
              backgroundColor: cs.primaryContainer,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text('${i + 1}/$n')),
            )
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Chip(
                        label: Text(q.tag),
                        visualDensity: VisualDensity.compact,
                        side: BorderSide.none,
                        backgroundColor: cs.primaryContainer,
                      ),
                      const SizedBox(height: 10),
                      if (q.highlight != null)
                        Row(children: [
                          Expanded(
                            child: Text(q.highlight!,
                                style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: cs.primary)),
                          ),
                          if (q.speak != null) SpeakButton(q.speak!),
                        ]),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(q.prompt,
                                style: const TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w700,
                                    height: 1.3)),
                          ),
                          if (q.highlight == null && q.speak != null)
                            SpeakButton(q.speak!),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              for (var j = 0; j < q.options.length; j++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _Option(
                    text: q.options[j],
                    state: !answered
                        ? 0
                        : j == q.answer
                            ? 1
                            : j == picked
                                ? 2
                                : 0,
                    onTap: answered ? null : () => _pick(j),
                  ),
                ),
              if (answered) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  margin: const EdgeInsets.only(top: 4, bottom: 12),
                  decoration: BoxDecoration(
                    color: (correct ? okGreen : badRed).withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: correct ? 'Doğru! ' : 'Yanlış. ',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: q.explanation),
                  ])),
                ),
                FilledButton(
                  autofocus: true,
                  onPressed: _next,
                  child: Text(i + 1 < n ? 'Sonraki' : 'Sonucu gör'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  final String text;
  final int state; // 0 normal, 1 doğru, 2 yanlış seçim
  final VoidCallback? onTap;
  const _Option({required this.text, required this.state, this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final border = state == 1
        ? okGreen
        : state == 2
            ? badRed
            : cs.outlineVariant;
    final bg = state == 1
        ? okGreen.withValues(alpha: .12)
        : state == 2
            ? badRed.withValues(alpha: .1)
            : cs.surface;
    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: border, width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(children: [
              Expanded(
                  child: Text(text,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w500))),
              if (state == 1) const Icon(Icons.check_circle, color: okGreen),
              if (state == 2) const Icon(Icons.cancel, color: badRed),
            ]),
          ),
        ),
      ),
    );
  }
}

class ResultScreen extends StatelessWidget {
  final String title;
  final List<AnswerLog> log;
  const ResultScreen({super.key, required this.title, required this.log});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final n = log.length;
    final score = log.where((l) => l.ok).length;
    final p = n == 0 ? 0 : (score * 100 / n).round();
    final wrong = log.where((l) => !l.ok).toList();
    final msg = p >= 90
        ? 'Harika iş!'
        : p >= 70
            ? 'Güzel gidiyor.'
            : p >= 50
                ? 'Fena değil, tekrar et.'
                : 'Bu konulara biraz daha çalış.';
    return Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: Colors.transparent),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(children: [
                  Text('$score/$n',
                      style: TextStyle(
                          fontSize: 64,
                          fontWeight: FontWeight.w800,
                          color: cs.primary)),
                  Text(msg,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w600)),
                ]),
              ),
            ),
            if (wrong.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text('Yanlışların',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final l in wrong)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      title: Text(l.q.label,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(l.q.kind == QKind.grammar ||
                              l.q.kind == QKind.defToWord
                          ? l.q.explanation
                          : 'Doğru: ${l.q.options[l.q.answer]} · ${l.q.explanation}'),
                      trailing: l.q.speak != null ? SpeakButton(l.q.speak!) : null,
                    ),
                  ),
                ),
            ],
            const SizedBox(height: 16),
            if (wrong.isNotEmpty) ...[
              FilledButton(
                onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                        builder: (_) => QuizScreen(
                            questions:
                                QuizBuilder.retry(wrong.map((l) => l.q).toList()),
                            title: 'Yanlış tekrarı'))),
                child: const Text('Yanlışları tekrar çöz'),
              ),
              const SizedBox(height: 10),
            ],
            FilledButton.tonal(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Ana sayfa'),
            ),
          ],
        ),
      ),
    );
  }
}
