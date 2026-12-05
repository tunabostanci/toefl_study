import 'package:flutter/material.dart';

import '../data/db.dart';
import '../logic/app_state.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _name = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _hide = true;
  String? _error;
  List<AppUser> _known = [];

  @override
  void initState() {
    super.initState();
    AppDb.I.allUsers().then((u) {
      if (!mounted) return;
      setState(() {
        _known = u;
        _register = u.isEmpty; // ilk açılışta doğrudan kayıt formu
      });
    });
  }

  @override
  void dispose() {
    _user.dispose();
    _name.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_register) {
        await AppState.I.register(_user.text, _name.text, _pass.text);
      } else {
        await AppState.I.login(_user.text, _pass.text);
      }
    } on AuthException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 120,
                      decoration: BoxDecoration(
                        color: cs.primary,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('${DateTime.now().day}',
                              style: TextStyle(
                                  fontSize: 52,
                                  fontWeight: FontWeight.w800,
                                  color: cs.onPrimary,
                                  height: 1)),
                          Text('Günlük İngilizce Sınavı',
                              style: TextStyle(
                                  color: cs.onPrimary,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    SegmentedButton<bool>(
                      segments: const [
                        ButtonSegment(value: false, label: Text('Giriş yap')),
                        ButtonSegment(value: true, label: Text('Kayıt ol')),
                      ],
                      selected: {_register},
                      onSelectionChanged: (s) => setState(() {
                        _register = s.first;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 20),
                    if (!_register && _known.isNotEmpty) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final u in _known)
                            ActionChip(
                              avatar: CircleAvatar(
                                  child: Text(u.displayName[0].toUpperCase())),
                              label: Text(u.username),
                              onPressed: () => setState(() => _user.text = u.username),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextFormField(
                      controller: _user,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                          labelText: 'Kullanıcı adı',
                          prefixIcon: Icon(Icons.person_outline)),
                      validator: (v) => (v == null || v.trim().length < 3)
                          ? 'En az 3 karakter'
                          : null,
                    ),
                    if (_register) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                            labelText: 'Görünen ad (isteğe bağlı)',
                            prefixIcon: Icon(Icons.badge_outlined)),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _pass,
                      obscureText: _hide,
                      textInputAction:
                          _register ? TextInputAction.next : TextInputAction.done,
                      onFieldSubmitted: (_) => _register ? null : _submit(),
                      decoration: InputDecoration(
                        labelText: 'Parola',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          tooltip: _hide ? 'Göster' : 'Gizle',
                          icon: Icon(_hide
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                      validator: (v) => (_register && (v ?? '').length < 6)
                          ? 'En az 6 karakter'
                          : ((v ?? '').isEmpty ? 'Parola gerekli' : null),
                    ),
                    if (_register) ...[
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _pass2,
                        obscureText: _hide,
                        onFieldSubmitted: (_) => _submit(),
                        decoration: const InputDecoration(
                            labelText: 'Parola (tekrar)',
                            prefixIcon: Icon(Icons.lock_outline)),
                        validator: (v) =>
                            v != _pass.text ? 'Parolalar eşleşmiyor' : null,
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 14),
                      Text(_error!,
                          style: TextStyle(
                              color: cs.error, fontWeight: FontWeight.w600)),
                    ],
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.5))
                          : Text(_register ? 'Hesap oluştur' : 'Giriş yap'),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Hesaplar ve ilerleme yalnızca bu cihazdaki SQLite veritabanında tutulur.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
