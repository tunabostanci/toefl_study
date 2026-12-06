import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../colors.dart';
import '../data/content.dart';
import '../data/db.dart';
import '../logic/app_state.dart';
import 'quiz_screen.dart' show SpeakButton;

// ======================= PRATİK SEKMESİ =======================
class PracticeTab extends StatelessWidget {
  const PracticeTab({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget w) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Pratik',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const Text('TOEFL iBT formatına yakın yazma ve okuma alıştırmaları.'),
        const SizedBox(height: 14),
        _PracticeCard(
          icon: Icons.abc,
          title: 'Eksik harfleri tamamla',
          sub: 'Kelimenin ikinci yarısını yaz · 10 kelime',
          onTap: () => open(const CompleteWordsScreen()),
        ),
        _PracticeCard(
          icon: Icons.reorder,
          title: 'Cümle kur',
          sub: 'Karışık kelimeleri doğru sıraya diz · 8 cümle',
          onTap: () => open(const BuildSentenceScreen()),
        ),
        _PracticeCard(
          icon: Icons.mail_outline,
          title: 'E-posta yaz',
          sub: '10 dakika · en az 80 kelime',
          onTap: () => open(const WritingListScreen(type: 0)),
        ),
        _PracticeCard(
          icon: Icons.forum_outlined,
          title: 'Akademik tartışma',
          sub: '10 dakika · en az 100 kelime',
          onTap: () => open(const WritingListScreen(type: 1)),
        ),
        _PracticeCard(
          icon: Icons.history_edu,
          title: 'Yazılarım',
          sub: 'Kaydettiğin yazılar',
          onTap: () => open(const WritingHistoryScreen()),
        ),
      ],
    );
  }
}

class _PracticeCard extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  final VoidCallback onTap;
  const _PracticeCard(
      {required this.icon,
      required this.title,
      required this.sub,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(
            backgroundColor: cs.primaryContainer,
            child: Icon(icon, color: cs.primary),
          ),
          title: Text(title,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(sub),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      ),
    );
  }
}

List<T> _prioritized<T>(List<T> items, String Function(T) key, Random r) {
  final today = dayNum();
  final due = <T>[], fresh = <T>[], later = <T>[];
  for (final it in items) {
    final p = AppState.I.progress[key(it)];
    if (p == null) {
      fresh.add(it);
    } else if (p.dueDay <= today) {
      due.add(it);
    } else {
      later.add(it);
    }
  }
  return [
    ...(due..shuffle(r)),
    ...(fresh..shuffle(r)),
    ...(later..shuffle(r)),
  ];
}

class _Done extends StatelessWidget {
  final int score, total;
  final VoidCallback onAgain;
  const _Done(
      {required this.score, required this.total, required this.onAgain});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(children: [
            Text('$score/$total',
                style: TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.w800,
                    color: cs.primary)),
            Text(score == total ? 'Hepsi doğru!' : 'Tamamlandı',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      FilledButton(onPressed: onAgain, child: const Text('Yeni tur')),
      const SizedBox(height: 10),
      FilledButton.tonal(
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Geri dön'),
      ),
    ]);
  }
}

// ======================= EKSİK HARFLER =======================
class CompleteWordsScreen extends StatefulWidget {
  const CompleteWordsScreen({super.key});
  @override
  State<CompleteWordsScreen> createState() => _CompleteWordsScreenState();
}

class _CompleteWordsScreenState extends State<CompleteWordsScreen> {
  static const count = 10;
  late List<Word> words;
  int i = 0, score = 0;
  bool? correct; // null = henüz kontrol edilmedi
  bool hint = false;
  final ctrl = TextEditingController();
  final focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  void _newRound() {
    final pool = Content.I.words
        .where((w) => !w.word.contains(' ') && w.word.length >= 4)
        .toList();
    words = _prioritized(pool, (Word w) => 'c${w.index}', Random())
        .take(count)
        .toList();
    i = 0;
    score = 0;
    _reset();
  }

  void _reset() {
    correct = null;
    hint = false;
    ctrl.clear();
  }

  @override
  void dispose() {
    ctrl.dispose();
    focus.dispose();
    super.dispose();
  }

  Word get w => words[i];
  int get shown => (w.word.length / 2).ceil();
  String get head => w.word.substring(0, shown);
  String get tail => w.word.substring(shown);

  Future<void> _check() async {
    if (correct != null || ctrl.text.trim().isEmpty) return;
    final ok = ctrl.text.trim().toLowerCase() == tail.toLowerCase();
    setState(() => correct = ok);
    if (ok) score++;
    await AppState.I.mark('c${w.index}', ok);
  }

  void _next() {
    setState(() {
      i++;
      _reset();
    });
    focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (i >= words.length) {
      return Scaffold(
        appBar: AppBar(title: const Text('Eksik harfler')),
        body: _Done(
            score: score,
            total: words.length,
            onAgain: () => setState(_newRound)),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Eksik harfler'),
        actions: [
          Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text('${i + 1}/${words.length}'))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Anlamı', style: TextStyle(color: cs.onSurfaceVariant)),
                  const SizedBox(height: 4),
                  Text('“${w.definition}”',
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.w600)),
                  if (hint) ...[
                    const SizedBox(height: 8),
                    Text('İpucu: ${w.turkish}',
                        style: TextStyle(color: cs.primary)),
                  ],
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 4,
                    runSpacing: 6,
                    children: [
                      for (var k = 0; k < w.word.length; k++)
                        _LetterBox(
                          ch: k < shown
                              ? w.word[k]
                              : (correct != null
                                  ? w.word[k]
                                  : (k - shown < ctrl.text.length
                                      ? ctrl.text[k - shown]
                                      : '')),
                          given: k < shown,
                          state: k < shown ? 0 : (correct == null ? 0 : (correct! ? 1 : 2)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: ctrl,
            focusNode: focus,
            autofocus: true,
            enabled: correct == null,
            autocorrect: false,
            enableSuggestions: false,
            maxLength: tail.length,
            textInputAction: TextInputAction.done,
            style: const TextStyle(fontSize: 20, letterSpacing: 2),
            decoration: InputDecoration(
              hintText: '${tail.length} harf yaz',
              prefixText: head,
              prefixStyle: TextStyle(
                  fontSize: 20, letterSpacing: 2, color: cs.onSurfaceVariant),
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _check(),
          ),
          if (correct != null)
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: (correct! ? okGreen : badRed).withValues(alpha: .14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(children: [
                Expanded(
                  child: Text(
                      '${correct! ? 'Doğru!' : 'Yanlış.'} ${w.word} (${w.pos}) — ${w.turkish}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                SpeakButton(w.word),
              ]),
            ),
          if (correct == null)
            Row(children: [
              Expanded(
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed: hint ? null : () => setState(() => hint = true),
                  child: const Text('İpucu'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: ctrl.text.trim().isEmpty ? null : _check,
                  child: const Text('Kontrol et'),
                ),
              ),
            ])
          else
            FilledButton(
              autofocus: true,
              onPressed: _next,
              child: Text(i + 1 < words.length ? 'Sonraki' : 'Sonucu gör'),
            ),
        ],
      ),
    );
  }
}

class _LetterBox extends StatelessWidget {
  final String ch;
  final bool given;
  final int state; // 0 normal, 1 doğru, 2 yanlış
  const _LetterBox({required this.ch, required this.given, required this.state});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final border = state == 1
        ? okGreen
        : state == 2
            ? badRed
            : given
                ? Colors.transparent
                : cs.primary;
    return Container(
      width: 30,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: given ? cs.primaryContainer : cs.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: 2),
      ),
      child: Text(ch,
          style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: given ? cs.onPrimaryContainer : cs.onSurface)),
    );
  }
}

// ======================= CÜMLE KUR =======================
class BuildSentenceScreen extends StatefulWidget {
  const BuildSentenceScreen({super.key});
  @override
  State<BuildSentenceScreen> createState() => _BuildSentenceScreenState();
}

class _Sentence {
  final int index;
  final List<String> tokens;
  final String explanation;
  _Sentence(this.index, this.tokens, this.explanation);
  String get key => 'b$index';
  String get text => tokens.join(' ');
}

class _BuildSentenceScreenState extends State<BuildSentenceScreen> {
  static const count = 8;
  late List<_Sentence> items;
  int i = 0, score = 0;
  late List<int> bank; // karışık sıradaki token indeksleri
  final picked = <int>[]; // seçilen token indeksleri
  bool? correct;

  @override
  void initState() {
    super.initState();
    _newRound();
  }

  void _newRound() {
    final all = <_Sentence>[];
    for (final g in Content.I.grammar) {
      if (g.sentence.contains('—')) continue;
      final s = g.sentence.replaceFirst('___', g.correct);
      final tokens = s.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
      if (tokens.length < 5 || tokens.length > 13) continue;
      all.add(_Sentence(g.index, tokens, g.explanation));
    }
    items = _prioritized(all, (_Sentence s) => s.key, Random())
        .take(count)
        .toList();
    i = 0;
    score = 0;
    _setup();
  }

  void _setup() {
    picked.clear();
    correct = null;
    final n = items.isEmpty ? 0 : items[i].tokens.length;
    bank = List<int>.generate(n, (k) => k);
    // Doğru sırayla gelmesin
    do {
      bank.shuffle();
    } while (n > 1 && _inOrder(bank));
  }

  bool _inOrder(List<int> a) {
    for (var k = 0; k < a.length; k++) {
      if (a[k] != k) return false;
    }
    return true;
  }

  _Sentence get s => items[i];

  Future<void> _check() async {
    final answer = picked.map((k) => s.tokens[k]).join(' ');
    final ok = answer == s.text;
    setState(() => correct = ok);
    if (ok) score++;
    await AppState.I.mark(s.key, ok);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (items.isEmpty || i >= items.length) {
      return Scaffold(
        appBar: AppBar(title: const Text('Cümle kur')),
        body: _Done(
            score: score,
            total: items.length,
            onAgain: () => setState(_newRound)),
      );
    }
    final remaining = bank.where((k) => !picked.contains(k)).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cümle kur'),
        actions: [
          Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(child: Text('${i + 1}/${items.length}'))),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Kelimelere dokunarak cümleyi doğru sırayla kur. '
              'Yanlış seçtiğin kelimeye dokunursan geri gider.',
              style: TextStyle(color: cs.onSurfaceVariant)),
          const SizedBox(height: 12),
          Container(
            constraints: const BoxConstraints(minHeight: 120),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: correct == null
                      ? cs.outlineVariant
                      : (correct! ? okGreen : badRed),
                  width: 2),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final k in picked)
                  _Token(
                    text: s.tokens[k],
                    filled: true,
                    onTap: correct != null
                        ? null
                        : () => setState(() => picked.remove(k)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final k in remaining)
                _Token(
                  text: s.tokens[k],
                  filled: false,
                  onTap: correct != null
                      ? null
                      : () => setState(() => picked.add(k)),
                ),
            ],
          ),
          const SizedBox(height: 20),
          if (correct != null)
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: (correct! ? okGreen : badRed).withValues(alpha: .14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text.rich(TextSpan(children: [
                TextSpan(
                    text: correct! ? 'Doğru! ' : 'Doğrusu: ',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
                if (!correct!) TextSpan(text: '${s.text}\n'),
                TextSpan(text: s.explanation),
              ])),
            ),
          if (correct == null)
            Row(children: [
              Expanded(
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed:
                      picked.isEmpty ? null : () => setState(picked.clear),
                  child: const Text('Temizle'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: remaining.isEmpty ? _check : null,
                  child: const Text('Kontrol et'),
                ),
              ),
            ])
          else
            FilledButton(
              onPressed: () => setState(() {
                i++;
                if (i < items.length) _setup();
              }),
              child: Text(i + 1 < items.length ? 'Sonraki' : 'Sonucu gör'),
            ),
        ],
      ),
    );
  }
}

class _Token extends StatelessWidget {
  final String text;
  final bool filled;
  final VoidCallback? onTap;
  const _Token({required this.text, required this.filled, this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: filled ? cs.primaryContainer : cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: cs.outlineVariant),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Text(text,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w500)),
          ),
        ),
      ),
    );
  }
}

// ======================= YAZMA =======================
int countWords(String s) =>
    RegExp(r"[A-Za-zÀ-ÿ0-9']+").allMatches(s).length;

class WritingListScreen extends StatelessWidget {
  final int type;
  const WritingListScreen({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final ps = Content.I.writing.where((p) => p.type == type).toList();
    return Scaffold(
      appBar: AppBar(title: Text(type == 0 ? 'E-posta yaz' : 'Akademik tartışma')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            icon: const Icon(Icons.shuffle),
            label: const Text('Rastgele görev'),
            onPressed: ps.isEmpty
                ? null
                : () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => WritingEditorScreen(
                        prompt: ps[Random().nextInt(ps.length)]))),
          ),
          const SizedBox(height: 12),
          for (final p in ps)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  title: Text(p.title,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(p.prompt,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => WritingEditorScreen(prompt: p))),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class WritingEditorScreen extends StatefulWidget {
  final WritingPrompt prompt;
  final Writing? existing;
  const WritingEditorScreen({super.key, required this.prompt, this.existing});
  @override
  State<WritingEditorScreen> createState() => _WritingEditorScreenState();
}

class _WritingEditorScreenState extends State<WritingEditorScreen> {
  final ctrl = TextEditingController();
  late int secondsLeft;
  Timer? timer;
  bool running = false;
  int? savedId;
  late List<Word> targets;
  final checks = <int>{};

  WritingPrompt get p => widget.prompt;

  List<String> get checklist => p.isEmail
      ? [
          'Uygun bir selamlama ve kapanış kullandım',
          'Üç maddenin hepsine değindim',
          'Resmiyet düzeyi alıcıya uygun',
          'En az ${p.minWords} kelime yazdım',
        ]
      : [
          'Kendi görüşümü açıkça belirttim',
          'Öğrencilerden en az birinin fikrine değindim',
          'Görüşümü bir örnek veya gerekçeyle destekledim',
          'En az ${p.minWords} kelime yazdım',
        ];

  @override
  void initState() {
    super.initState();
    secondsLeft = p.minutes * 60;
    savedId = widget.existing?.id;
    if (widget.existing != null) ctrl.text = widget.existing!.text;
    final r = Random(p.index * 31 + dayNum());
    targets = (List<Word>.of(
            Content.I.words.where((w) => !w.word.contains(' ')))
          ..shuffle(r))
        .take(5)
        .toList();
  }

  @override
  void dispose() {
    timer?.cancel();
    ctrl.dispose();
    super.dispose();
  }

  void _toggleTimer() {
    if (running) {
      timer?.cancel();
      setState(() => running = false);
      return;
    }
    setState(() => running = true);
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() {
        secondsLeft--;
        if (secondsLeft <= 0) {
          secondsLeft = 0;
          running = false;
          t.cancel();
        }
      });
      if (secondsLeft == 0) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Süre doldu! Yazını kaydetmeyi unutma.')));
      }
    });
  }

  bool _used(Word w) => RegExp('\\b${RegExp.escape(w.word.toLowerCase())}',
          caseSensitive: false)
      .hasMatch(ctrl.text);

  Future<void> _save() async {
    final uid = AppState.I.user!.id;
    final words = countWords(ctrl.text);
    if (savedId == null) {
      savedId = await AppDb.I.saveWriting(uid, p.index, ctrl.text, words);
    } else {
      await AppDb.I.updateWriting(savedId!, ctrl.text, words);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Yazı kaydedildi.')));
  }

  Future<void> _copyForFeedback() async {
    final buf = StringBuffer()
      ..writeln('TOEFL ${p.isEmail ? 'Write an Email' : 'Academic Discussion'} görevi.')
      ..writeln('Görev: ${p.prompt}');
    for (final x in p.points) {
      buf.writeln('- $x');
    }
    buf
      ..writeln()
      ..writeln('Benim cevabım (${countWords(ctrl.text)} kelime):')
      ..writeln(ctrl.text)
      ..writeln()
      ..writeln('Lütfen 0-5 arası puanla, dil bilgisi hatalarımı düzelt ve '
          'nasıl daha iyi yazabileceğimi açıkla.');
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text(
            'Görev ve yazın kopyalandı. Geri bildirim için Claude\'a yapıştırabilirsin.')));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final wc = countWords(ctrl.text);
    final mm = (secondsLeft ~/ 60).toString().padLeft(2, '0');
    final ss = (secondsLeft % 60).toString().padLeft(2, '0');
    return Scaffold(
      appBar: AppBar(
        title: Text(p.title),
        actions: [
          TextButton.icon(
            onPressed: _toggleTimer,
            icon: Icon(running ? Icons.pause : Icons.timer_outlined),
            label: Text('$mm:$ss',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: secondsLeft < 60 ? badRed : null)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.prompt,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  if (p.isEmail)
                    Text('E-postanda şunları yap:',
                        style: TextStyle(color: cs.onSurfaceVariant)),
                  for (final x in p.points)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(p.isEmail ? Icons.check_box_outline_blank : Icons.person_outline,
                              size: 18, color: cs.primary),
                          const SizedBox(width: 8),
                          Expanded(child: Text(x)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Bu kelimelerden kullanmaya çalış:',
              style: TextStyle(color: cs.onSurfaceVariant)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final w in targets)
                Tooltip(
                  message: '${w.definition} — ${w.turkish}',
                  triggerMode: TooltipTriggerMode.tap,
                  child: Chip(
                    avatar: _used(w)
                        ? const Icon(Icons.check, size: 18, color: okGreen)
                        : null,
                    label: Text(w.word),
                    side: BorderSide(
                        color: _used(w) ? okGreen : cs.outlineVariant),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            minLines: 10,
            maxLines: null,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) {
              if (!running && secondsLeft == p.minutes * 60) _toggleTimer();
              setState(() {});
            },
            decoration: InputDecoration(
              hintText: p.isEmail ? 'Dear ...,' : 'In my opinion, ...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 6),
          Row(children: [
            Text('$wc kelime',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: wc >= p.minWords ? okGreen : cs.onSurfaceVariant)),
            Text('  / hedef ${p.minWords}+',
                style: TextStyle(color: cs.onSurfaceVariant)),
          ]),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: min(1.0, wc / p.minWords),
            color: wc >= p.minWords ? okGreen : coral,
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: Text('Kendini kontrol et',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  for (var k = 0; k < checklist.length; k++)
                    CheckboxListTile(
                      dense: true,
                      value: checks.contains(k),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          checks.add(k);
                        } else {
                          checks.remove(k);
                        }
                      }),
                      title: Text(checklist[k]),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.save_outlined),
            label: Text(savedId == null ? 'Kaydet' : 'Güncelle'),
            onPressed: ctrl.text.trim().isEmpty ? null : _save,
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            icon: const Icon(Icons.copy),
            label: const Text('Geri bildirim için kopyala'),
            onPressed: ctrl.text.trim().isEmpty ? null : _copyForFeedback,
          ),
        ],
      ),
    );
  }
}

class WritingHistoryScreen extends StatefulWidget {
  const WritingHistoryScreen({super.key});
  @override
  State<WritingHistoryScreen> createState() => _WritingHistoryScreenState();
}

class _WritingHistoryScreenState extends State<WritingHistoryScreen> {
  List<Writing>? items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await AppDb.I.loadWritings(AppState.I.user!.id);
    if (mounted) setState(() => items = r);
  }

  Future<void> _delete(Writing w) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Yazı silinsin mi?'),
        content: const Text('Bu yazı kalıcı olarak silinecek.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Vazgeç')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: badRed, minimumSize: const Size(0, 44)),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Sil')),
        ],
      ),
    );
    if (ok != true) return;
    await AppDb.I.deleteWriting(w.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final list = items;
    final prompts = Content.I.writing;
    return Scaffold(
      appBar: AppBar(title: const Text('Yazılarım')),
      body: list == null
          ? const Center(child: CircularProgressIndicator())
          : list.isEmpty
              ? const Center(
                  child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                      'Henüz kaydedilmiş yazı yok. Pratik sekmesinden bir görev seçip yazmaya başla.',
                      textAlign: TextAlign.center),
                ))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  itemBuilder: (context, k) {
                    final w = list[k];
                    final p = w.promptIndex < prompts.length
                        ? prompts[w.promptIndex]
                        : null;
                    final d = w.createdAt;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Text(p?.title ?? 'Görev ${w.promptIndex + 1}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                              '${d.day}.${d.month}.${d.year} · ${w.words} kelime\n${w.text}',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis),
                          isThreeLine: true,
                          trailing: IconButton(
                            tooltip: 'Sil',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _delete(w),
                          ),
                          onTap: p == null
                              ? null
                              : () async {
                                  await Navigator.of(context).push(
                                      MaterialPageRoute(
                                          builder: (_) => WritingEditorScreen(
                                              prompt: p, existing: w)));
                                  await _load();
                                },
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
