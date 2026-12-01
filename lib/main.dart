import 'package:material_ui/material_ui.dart';

import 'tampilan/daftar_pengiriman_page.dart';
import 'data/preferensi.dart';

void main() => runApp(const SiLogApp());

class SiLogApp extends StatefulWidget {
  const SiLogApp({super.key});

  @override
  State<SiLogApp> createState() => _SiLogAppState();
}

class _SiLogAppState extends State<SiLogApp> {
  final Preferensi _preferensi = Preferensi();
  bool _modeGelap = false;
  bool _siap = false;

  @override
  void initState() {
    super.initState();
    _muatMode();
  }

  Future<void> _muatMode() async {
    final modeGelap = await _preferensi.modeGelap();
    if (!mounted) return;
    setState(() {
      _modeGelap = modeGelap;
      _siap = true;
    });
  }

  Future<void> _ubahModeGelap(bool aktif) async {
    await _preferensi.setModeGelap(aktif);
    if (!mounted) return;
    setState(() => _modeGelap = aktif);
  }

  @override
  Widget build(BuildContext context) {
    if (!_siap) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    return MaterialApp(
      title: 'SiLog',
      debugShowCheckedModeBanner: false,
      themeMode: _modeGelap ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B5E20)),
        cardTheme: const CardThemeData(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
        appBarTheme: const AppBarTheme(centerTitle: true),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B5E20),
          brightness: Brightness.dark,
        ),
      ),
      home: DaftarPengirimanPage(onModeGelapBerubah: _ubahModeGelap),
    );
  }
}
