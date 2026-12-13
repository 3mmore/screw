import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';

const _felt = Color(0xFF0B3D2E), _navy = Color(0xFF0A1128), _gold = Color(0xFFD4AF37), _ivory = Color(0xFFF5EFE0), _muted = Color(0xFFA8B0A5);

void main() => runApp(const ScrewApp());

class ScrewApp extends StatefulWidget {
  const ScrewApp({super.key});
  @override State<ScrewApp> createState() => _ScrewAppState();
}
class _ScrewAppState extends State<ScrewApp> {
  Locale _locale = const Locale('en');
  @override Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, locale: _locale,
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: const [AppLocalizations.delegate, GlobalMaterialLocalizations.delegate, GlobalWidgetsLocalizations.delegate, GlobalCupertinoLocalizations.delegate],
    theme: ThemeData(useMaterial3: true, scaffoldBackgroundColor: _navy, colorScheme: const ColorScheme.dark(primary: _gold, onPrimary: _navy, surface: _navy, onSurface: _ivory), fontFamily: 'Inter'),
    home: LoginScreen(onLanguage: (l) => setState(() => _locale = l)),
  );
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key, required this.onLanguage});
  final ValueChanged<Locale> onLanguage;
  @override Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(body: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 420), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const _BrandMark(), const SizedBox(height: 26),
      Text(l.login, textAlign: TextAlign.center, style: const TextStyle(fontFamily: 'Playfair Display', fontSize: 28, color: _ivory, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8), Text(l.guestNote, textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 14)), const SizedBox(height: 34),
      _LoginButton(label: l.guest, leading: Icons.person_outline, primary: true, onTap: () {}), const SizedBox(height: 12),
      _LoginButton(label: l.google, leading: Icons.g_mobiledata, onTap: () {}), const SizedBox(height: 12),
      _LoginButton(label: l.facebook, leading: Icons.facebook, onTap: () {}), const SizedBox(height: 12),
      _LoginButton(label: l.apple, leading: Icons.apple, onTap: () {}), const SizedBox(height: 24),
      Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, spacing: 10, children: [Text(l.language, style: const TextStyle(color: _muted)), TextButton(onPressed: () => onLanguage(const Locale('en')), child: Text(l.english)), TextButton(onPressed: () => onLanguage(const Locale('ar')), child: Text(l.arabic))]),
      const SizedBox(height: 24), Wrap(alignment: WrapAlignment.center, spacing: 24, children: [TextButton(onPressed: () {}, child: Text(l.terms, style: const TextStyle(color: _muted, fontSize: 12))), TextButton(onPressed: () {}, child: Text(l.privacy, style: const TextStyle(color: _muted, fontSize: 12)))])
    ]))))));
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();
  @override Widget build(BuildContext context) => Container(width: 94, height: 94, decoration: BoxDecoration(color: _felt, shape: BoxShape.circle, border: Border.all(color: _gold, width: 1.5), boxShadow: const [BoxShadow(color: Color(0x55000000), blurRadius: 24, offset: Offset(0, 10))]), child: const Center(child: Text('S', style: TextStyle(fontFamily: 'Playfair Display', color: _gold, fontSize: 60, height: 1))));
}
class _LoginButton extends StatelessWidget {
  const _LoginButton({required this.label, required this.leading, required this.onTap, this.primary = false});
  final String label; final IconData leading; final VoidCallback onTap; final bool primary;
  @override Widget build(BuildContext context) => SizedBox(width: double.infinity, height: 54, child: OutlinedButton.icon(onPressed: onTap, icon: Icon(leading, size: 22), label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)), style: OutlinedButton.styleFrom(foregroundColor: primary ? _navy : _ivory, backgroundColor: primary ? _gold : _felt.withValues(alpha: .30), side: BorderSide(color: primary ? _gold : const Color(0xFF8A6D1F)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))));
}
