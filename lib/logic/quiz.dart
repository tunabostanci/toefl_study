import 'dart:math';

import '../data/content.dart';
import 'app_state.dart';

enum QKind { defToWord, wordToTr, wordToDef, grammar }

class Question {
  final String key;
  final QKind kind;
  final String tag;
  final String prompt; // ana metin
  final String? highlight; // vurgulanacak kelime (kelime soruları)
  final List<String> options;
  final int answer;
  final String explanation;
  final String? speak; // sesli okunacak kelime
  final String label; // sonuç ekranında gösterilecek başlık

  const Question({
    required this.key,
    required this.kind,
    required this.tag,
    required this.prompt,
    this.highlight,
    required this.options,
    required this.answer,
    required this.explanation,
    this.speak,
    required this.label,
  });
}

class QuizBuilder {
  final Random rnd;
  QuizBuilder([Random? r]) : rnd = r ?? Random();

  Content get c => Content.I;

  List<T> shuffled<T>(List<T> a) => List<T>.of(a)..shuffle(rnd);

  Question word(int i, {QKind? kind}) {
    final v = c.words[i];
    var pool = c.words.where((w) => w.index != i && w.pos == v.pos).toList();
    if (pool.length < 3) pool = c.words.where((w) => w.index != i).toList();
    final all = shuffled([v, ...shuffled(pool).take(3)]);
    final ans = all.indexOf(v);
    final k = kind ??
        [QKind.defToWord, QKind.wordToTr, QKind.wordToDef][rnd.nextInt(3)];
    switch (k) {
      case QKind.defToWord:
        return Question(
          key: v.key,
          kind: k,
          tag: 'Kelime · tanım',
          prompt: 'Hangi kelime bu anlama gelir?\n“${v.definition}”',
          options: all.map((w) => w.word).toList(),
          answer: ans,
          explanation: '${v.word} (${v.pos}) — ${v.turkish}',
          speak: v.word,
          label: v.word,
        );
      case QKind.wordToTr:
        return Question(
          key: v.key,
          kind: k,
          tag: 'Kelime · Türkçe',
          prompt: 'Türkçesi nedir?',
          highlight: '${v.word} (${v.pos})',
          options: all.map((w) => w.turkish).toList(),
          answer: ans,
          explanation: v.definition,
          speak: v.word,
          label: v.word,
        );
      default:
        return Question(
          key: v.key,
          kind: QKind.wordToDef,
          tag: 'Kelime · İngilizce anlam',
          prompt: 'Ne demek?',
          highlight: '${v.word} (${v.pos})',
          options: all.map((w) => w.definition).toList(),
          answer: ans,
          explanation: 'Türkçesi: ${v.turkish}',
          speak: v.word,
          label: v.word,
        );
    }
  }

  Question grammar(int i) {
    final g = c.grammar[i];
    final order = shuffled([0, 1, 2, 3]);
    return Question(
      key: g.key,
      kind: QKind.grammar,
      tag: 'Gramer · ${c.topics[g.topic]}',
      prompt: g.sentence.replaceFirst('___', '_____'),
      options: order.map((j) => g.options[j]).toList(),
      answer: order.indexOf(g.answer),
      explanation: g.explanation,
      label: g.sentence.replaceFirst('___', '[${g.correct}]'),
    );
  }

  Question fromKey(String key) {
    final n = int.parse(key.substring(1));
    return key.startsWith('v') ? word(n) : grammar(n);
  }

  /// Önce tekrar zamanı gelenler, sonra hiç görülmeyenler, sonra diğerleri.
  List<String> prioritize(List<String> keys) {
    final st = AppState.I;
    final today = dayNum();
    final due = <String>[], fresh = <String>[], later = <String>[];
    for (final k in keys) {
      final p = st.progress[k];
      if (p == null) {
        fresh.add(k);
      } else if (p.dueDay <= today) {
        due.add(k);
      } else {
        later.add(k);
      }
    }
    return [...shuffled(due), ...shuffled(fresh), ...shuffled(later)];
  }

  /// Günlük sınav: 10 kelime + 5 gramer.
  static List<Question> daily() {
    final uid = AppState.I.user?.id ?? 0;
    final b = QuizBuilder(Random(dayNum() * 7919 + uid));
    final c = Content.I;
    final vk = b.prioritize(c.words.map((w) => w.key).toList()).take(10);
    final gk = b.prioritize(c.grammar.map((g) => g.key).toList()).take(5);
    return b.shuffled([...vk.map(b.fromKey), ...gk.map(b.fromKey)]);
  }

  static List<Question> lesson(int l) {
    final b = QuizBuilder();
    final ws = Content.I.words.where((w) => w.lesson == l).toList();
    return b.shuffled(ws).map((w) => b.word(w.index)).toList();
  }

  static List<Question> topic(int t) {
    final b = QuizBuilder();
    final gs = Content.I.grammar.where((g) => g.topic == t).toList();
    return b.shuffled(gs).map((g) => b.grammar(g.index)).toList();
  }

  static List<Question> mixedGrammar() {
    final b = QuizBuilder();
    return b
        .prioritize(Content.I.grammar.map((g) => g.key).toList())
        .take(15)
        .map(b.fromKey)
        .toList();
  }

  static List<Question> mistakes() {
    final b = QuizBuilder();
    final keys = AppState.I.wrongKeys
        .where((k) => k.startsWith('v') || k.startsWith('g'))
        .toList();
    return b.shuffled(keys).take(15).map(b.fromKey).toList();
  }

  static List<Question> retry(List<Question> qs) {
    final b = QuizBuilder();
    return b.shuffled(qs.map((q) => b.fromKey(q.key)).toList());
  }
}
