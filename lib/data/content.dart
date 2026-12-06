import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Bir TOEFL kelimesi.
class Word {
  final int index;
  final String word;
  final String pos;
  final String definition;
  final String turkish;
  final int lesson;

  const Word(this.index, this.word, this.pos, this.definition, this.turkish,
      this.lesson);

  String get key => 'v$index';
}

/// Bir gramer sorusu (çoktan seçmeli, 4 şık).
class GrammarItem {
  final int index;
  final String sentence;
  final List<String> options;
  final int answer;
  final String explanation;
  final int topic;

  const GrammarItem(this.index, this.sentence, this.options, this.answer,
      this.explanation, this.topic);

  String get key => 'g$index';
  String get correct => options[answer];
}

/// Yazma görevi: 0 = e-posta, 1 = akademik tartışma.
class WritingPrompt {
  final int index;
  final int type;
  final String title;
  final String prompt;
  final List<String> points; // e-postada maddeler, tartışmada öğrenci görüşleri

  const WritingPrompt(
      this.index, this.type, this.title, this.prompt, this.points);

  bool get isEmail => type == 0;
  int get minWords => isEmail ? 80 : 100;
  int get minutes => 10;
}

/// Uygulamanın tüm içeriği (assets/data.json içinden yüklenir).
class Content {
  final List<String> lessons;
  final List<Word> words;
  final List<String> topics;
  final List<GrammarItem> grammar;
  final List<WritingPrompt> writing;

  Content._(
      this.lessons, this.words, this.topics, this.grammar, this.writing);

  static Content? _instance;
  static Content get I => _instance!;

  static Future<void> load() async {
    final raw = await rootBundle.loadString('assets/data.json');
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final lessons = List<String>.from(j['L'] as List);
    final topics = List<String>.from(j['T'] as List);
    final vRaw = j['V'] as List;
    final words = <Word>[
      for (var i = 0; i < vRaw.length; i++)
        Word(
          i,
          vRaw[i][0] as String,
          vRaw[i][1] as String,
          vRaw[i][2] as String,
          vRaw[i][3] as String,
          vRaw[i][4] as int,
        ),
    ];
    final gRaw = j['G'] as List;
    final grammar = <GrammarItem>[
      for (var i = 0; i < gRaw.length; i++)
        GrammarItem(
          i,
          gRaw[i][0] as String,
          List<String>.from(gRaw[i][1] as List),
          gRaw[i][2] as int,
          gRaw[i][3] as String,
          gRaw[i][4] as int,
        ),
    ];
    final wRaw = (j['W'] as List?) ?? const [];
    final writing = <WritingPrompt>[
      for (var i = 0; i < wRaw.length; i++)
        WritingPrompt(
          i,
          wRaw[i][0] as int,
          wRaw[i][1] as String,
          wRaw[i][2] as String,
          List<String>.from(wRaw[i][3] as List),
        ),
    ];
    _instance = Content._(lessons, words, topics, grammar, writing);
  }
}
