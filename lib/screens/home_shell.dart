import 'package:flutter/material.dart';

import '../colors.dart';
import '../data/content.dart';
import '../logic/app_state.dart';
import '../logic/quiz.dart';
import 'practice_tab.dart';
import 'quiz_screen.dart';

const _months = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
];
const _days = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      TodayTab(onGo: (t) => setState(() => tab = t)),
      const WordsTab(),
      const GrammarTab(),
      const PracticeTab(),
      const ListTab(),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: tab, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (t) => setState(() => tab = t),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.today_outlined),
              selectedIcon: Icon(Icons.today),
              label: 'Bugün'),
          NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book),
              label: 'Kelime'),
          NavigationDestination(
              icon: Icon(Icons.spellcheck_outlined),
              selectedIcon: Icon(Icons.spellcheck),
              label: 'Gramer'),
          NavigationDestination(
              icon: Icon(Icons.edit_note_outlined),
              selectedIcon: Icon(Icons.edit_note),
              label: 'Pratik'),
          NavigationDestination(
              icon: Icon(Icons.list_alt_outlined),
              selectedIcon: Icon(Icons.list_alt),
              label: 'Liste'),
        ],
      ),
    );
  }
}

// ======================= BUGÜN =======================
class TodayTab extends StatelessWidget {
  final ValueChanged<int> onGo;
  const TodayTab({super.key, required this.onGo});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.I,
      builder: (context, _) {
        final st = AppState.I;
        if (st.user == null) return const SizedBox.shrink();
        final cs = Theme.of(context).colorScheme;
        final now = DateTime.now();
        final done = st.history[dayKey(now)];
        final wrong = st.wrongKeys.length;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ---- takvim yaprağı ----
            Container(
              decoration: BoxDecoration(
                  color: cobalt, borderRadius: BorderRadius.circular(22)),
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
              child: Column(children: [
                Row(children: [
                  Expanded(
                    child: Text('Merhaba ${st.user!.displayName}',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600)),
                  ),
                  Text('🔥 ${st.streak} gün seri',
                      style: const TextStyle(color: Colors.white)),
                  PopupMenuButton<String>(
                    iconColor: Colors.white,
                    tooltip: 'Hesap',
                    onSelected: (v) => _account(context, v),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'logout', child: Text('Çıkış yap')),
                      PopupMenuItem(
                          value: 'reset', child: Text('İlerlemeyi sıfırla')),
                      PopupMenuItem(value: 'delete', child: Text('Hesabı sil')),
                    ],
                  ),
                ]),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: cs.surface,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                  child: Column(children: [
                    Row(children: [
                      Text('${now.day}',
                          style: TextStyle(
                              fontSize: 60,
                              height: .95,
                              fontWeight: FontWeight.w800,
                              color: cs.primary)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_months[now.month - 1],
                                style: const TextStyle(
                                    fontSize: 18, fontWeight: FontWeight.w700)),
                            Text(
                                done != null
                                    ? 'Bugünkü sınav tamamlandı'
                                    : '10 kelime + 5 gramer sorusu',
                                style: TextStyle(color: cs.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 76,
                        height: 76,
                        child: Stack(alignment: Alignment.center, children: [
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: (done ?? 0) / 100,
                              strokeWidth: 8,
                              color: coral,
                              backgroundColor: cs.primaryContainer,
                              strokeCap: StrokeCap.round,
                            ),
                          ),
                          Text(done != null ? '$done%' : '—',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 17)),
                        ]),
                      ),
                    ]),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      icon: const Icon(Icons.event_available),
                      label: Text(done != null
                          ? 'Bugünkü sınavı tekrar çöz'
                          : 'Bugünkü sınavı başlat'),
                      onPressed: () => openQuiz(context, QuizBuilder.daily(),
                          'Günlük sınav · ${now.day} ${_months[now.month - 1]}',
                          daily: true),
                    ),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Row(children: [
              _Stat('${st.learnedWords}', '/400 kelime öğrenildi'),
              const SizedBox(width: 10),
              _Stat('${st.history.length}', 'sınav günü'),
              const SizedBox(width: 10),
              _Stat('$wrong', 'tekrar bekleyen'),
            ]),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Son 7 gün',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    Row(children: [
                      for (var k = 6; k >= 0; k--)
                        _DayBar(now.subtract(Duration(days: k)), st),
                    ]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.55,
              children: [
                _Mode(Icons.menu_book, 'Kelime pratiği', '40 ders, 400 kelime',
                    () => onGo(1)),
                _Mode(
                    Icons.spellcheck,
                    'Gramer pratiği',
                    '${Content.I.topics.length} konu, ${Content.I.grammar.length} soru',
                    () => onGo(2)),
                _Mode(Icons.replay, 'Hatalarım', '$wrong soru',
                    wrong == 0
                        ? null
                        : () => openQuiz(
                            context, QuizBuilder.mistakes(), 'Hatalarım')),
                _Mode(Icons.edit_note, 'Yazma ve pratik',
                    'Eksik harf, cümle kur, yazma', () => onGo(3)),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _account(BuildContext context, String v) async {
    if (v == 'logout') {
      await AppState.I.logout();
      return;
    }
    final del = v == 'delete';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(del ? 'Hesap silinsin mi?' : 'İlerleme sıfırlansın mı?'),
        content: Text(del
            ? 'Hesabın, tüm ilerlemen ve sınav geçmişin bu cihazdan kalıcı olarak silinecek. Geri alınamaz.'
            : 'Tüm kelime/gramer ilerlemen ve sınav geçmişin silinecek. Geri alınamaz.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Vazgeç')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: badRed, minimumSize: const Size(0, 44)),
              onPressed: () => Navigator.pop(c, true),
              child: Text(del ? 'Sil' : 'Sıfırla')),
        ],
      ),
    );
    if (ok != true) return;
    if (del) {
      await AppState.I.deleteAccount();
    } else {
      await AppState.I.resetProgress();
    }
  }
}

class _Stat extends StatelessWidget {
  final String value, label;
  const _Stat(this.value, this.label);
  @override
  Widget build(BuildContext context) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Column(children: [
              Text(value,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800)),
              Text(label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ]),
          ),
        ),
      );
}

class _DayBar extends StatelessWidget {
  final DateTime d;
  final AppState st;
  const _DayBar(this.d, this.st);
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final v = st.history[dayKey(d)];
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(children: [
          Container(
            height: 48,
            alignment: Alignment.bottomCenter,
            decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(8)),
            clipBehavior: Clip.antiAlias,
            child: FractionallySizedBox(
              heightFactor: (v ?? 0) / 100,
              widthFactor: 1,
              child: Container(color: cs.primary),
            ),
          ),
          const SizedBox(height: 4),
          Text(_days[d.weekday - 1],
              style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
        ]),
      ),
    );
  }
}

class _Mode extends StatelessWidget {
  final IconData icon;
  final String title, sub;
  final VoidCallback? onTap;
  const _Mode(this.icon, this.title, this.sub, this.onTap);
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Opacity(
      opacity: onTap == null ? .5 : 1,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: cs.primary),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text(sub,
                        style: TextStyle(
                            fontSize: 13, color: cs.onSurfaceVariant)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ======================= KELİME =======================
class WordsTab extends StatelessWidget {
  const WordsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final c = Content.I;
    return ListenableBuilder(
      listenable: AppState.I,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Kelime pratiği',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          const Text('Bir ders seç; o dersin 10 kelimesinden karışık sorular gelir.'),
          const SizedBox(height: 12),
          for (var l = 0; l < c.lessons.length; l++) _lessonTile(context, l),
        ],
      ),
    );
  }

  Widget _lessonTile(BuildContext context, int l) {
    final ws = Content.I.words.where((w) => w.lesson == l).toList();
    final learned = ws.where((w) => AppState.I.boxOf(w.key) >= 3).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: ListTile(
          title: Text('${l + 1}. ${Content.I.lessons[l]}',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(ws.map((w) => w.word).join(', '),
              maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: Text('$learned/${ws.length}'),
          onTap: () => openQuiz(context, QuizBuilder.lesson(l),
              'Ders ${l + 1} · ${Content.I.lessons[l]}'),
        ),
      ),
    );
  }
}

// ======================= GRAMER =======================
class GrammarTab extends StatelessWidget {
  const GrammarTab({super.key});
  @override
  Widget build(BuildContext context) {
    final c = Content.I;
    return ListenableBuilder(
      listenable: AppState.I,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Gramer pratiği',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
          const Text('Konu seç ya da tüm konulardan karışık 15 soru çöz.'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => openQuiz(
                context, QuizBuilder.mixedGrammar(), 'Karışık gramer'),
            child: const Text('Karışık 15 soru'),
          ),
          const SizedBox(height: 12),
          for (var t = 0; t < c.topics.length; t++)
            Builder(builder: (context) {
              final gs = c.grammar.where((g) => g.topic == t).toList();
              final ok = gs.where((g) => AppState.I.boxOf(g.key) >= 1).length;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    title: Text(c.topics[t],
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: LinearProgressIndicator(
                      value: gs.isEmpty ? 0 : ok / gs.length,
                      color: coral,
                    ),
                    trailing: Text('$ok/${gs.length}'),
                    onTap: () =>
                        openQuiz(context, QuizBuilder.topic(t), c.topics[t]),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ======================= LİSTE =======================
class ListTab extends StatefulWidget {
  const ListTab({super.key});
  @override
  State<ListTab> createState() => _ListTabState();
}

class _ListTabState extends State<ListTab> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final t = q.toLowerCase();
    final ws = Content.I.words
        .where((w) =>
            t.isEmpty ||
            w.word.toLowerCase().contains(t) ||
            w.definition.toLowerCase().contains(t) ||
            w.turkish.toLowerCase().contains(t))
        .toList();
    return ListenableBuilder(
      listenable: AppState.I,
      builder: (context, _) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
                hintText: 'Kelime, anlam veya Türkçe ara',
                prefixIcon: Icon(Icons.search)),
            onChanged: (v) => setState(() => q = v),
          ),
        ),
        Expanded(
          child: ws.isEmpty
              ? const Center(child: Text('Sonuç yok.'))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: ws.length,
                  itemBuilder: (context, i) {
                    final w = ws[i];
                    final b = AppState.I.boxOf(w.key);
                    final col = b >= 3
                        ? okGreen
                        : b >= 1
                            ? coral
                            : Theme.of(context).colorScheme.outlineVariant;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: CircleAvatar(radius: 6, backgroundColor: col),
                          title: Text.rich(TextSpan(children: [
                            TextSpan(
                                text: w.word,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            TextSpan(
                                text: '  ${w.pos} · ders ${w.lesson + 1}',
                                style: const TextStyle(fontSize: 13)),
                          ])),
                          subtitle: Text('${w.definition}\n${w.turkish}'),
                          isThreeLine: true,
                          trailing: SpeakButton(w.word),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
