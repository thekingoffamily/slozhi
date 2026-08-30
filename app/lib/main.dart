import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ads.dart';
import 'game.dart';

const _gold = Color(0xFFE8C547);
const _ink = Color(0xFFF4EED8);
const _bg = Color(0xFF12161C);
const _well = Color(0xFF1A2230);
const _origin = 'https://github.com/thekingoffamily/slozhi';
const _prefHigh = 'slozhi_high';

Color tileFill(int v) {
  return switch (v) {
    0 => const Color(0xFF252E3C),
    2 => const Color(0xFF2F3D4A),
    4 => const Color(0xFF3A5363),
    8 => const Color(0xFF8B5A32),
    16 => const Color(0xFFA86B28),
    32 => const Color(0xFFC17F4A),
    64 => const Color(0xFFD4A017),
    128 => const Color(0xFFE0B84A),
    256 => const Color(0xFFE8C547),
    512 => const Color(0xFFEED56A),
    _ => const Color(0xFFF4EED8),
  };
}

Color tileInk(int v) =>
    v >= 1024 ? const Color(0xFF12161C) : _ink;

double tileSize(int v) {
  if (v >= 1024) return 22;
  if (v >= 128) return 26;
  return 32;
}

Future<void> main() async {
  await initYandexAds();
  runApp(const SlozhiApp());
}

class SlozhiApp extends StatelessWidget {
  const SlozhiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Сложи',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _bg,
        textTheme: GoogleFonts.unboundedTextTheme(ThemeData.dark().textTheme),
      ),
      home: const PlayPage(),
    );
  }
}

class PlayPage extends StatefulWidget {
  const PlayPage({super.key});

  @override
  State<PlayPage> createState() => _PlayPageState();
}

class _PlayPageState extends State<PlayPage> {
  late final Slozhi game;
  var _dx = 0.0;
  var _dy = 0.0;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    game = Slozhi();
    game.addListener(_saveHigh);
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    game.high = p.getInt(_prefHigh) ?? 0;
    setState(() => _ready = true);
    game.notifyListeners();
  }

  Future<void> _saveHigh() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_prefHigh, game.high);
  }

  @override
  void dispose() {
    game.removeListener(_saveHigh);
    game.dispose();
    super.dispose();
  }

  void _hit() => HapticFeedback.selectionClick();

  void _swipe() {
    if (_dx.abs() < 16 && _dy.abs() < 16) {
      _dx = _dy = 0;
      return;
    }
    _hit();
    if (_dx.abs() > _dy.abs()) {
      game.swipe(_dx > 0 ? Dir.right : Dir.left);
    } else {
      game.swipe(_dy > 0 ? Dir.down : Dir.up);
    }
    _dx = _dy = 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.35),
            radius: 1.15,
            colors: [Color(0xFF1C2838), _bg],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: ListenableBuilder(
                  listenable: game,
                  builder: (context, _) {
                    return Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Сложи',
                            style: GoogleFonts.unbounded(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),
                        ),
                        _ScoreChip(label: 'счёт', n: game.score),
                        const SizedBox(width: 8),
                        _ScoreChip(label: 'рекорд', n: game.high),
                      ],
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  'Свайп. Одинаковые плитки складываются.',
                  style: GoogleFonts.unbounded(
                    fontSize: 12,
                    color: _ink.withValues(alpha: 0.55),
                  ),
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: game,
                  builder: (context, _) {
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: GestureDetector(
                              onPanUpdate: (d) {
                                _dx += d.delta.dx;
                                _dy += d.delta.dy;
                              },
                              onPanEnd: (_) => _swipe(),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: _well,
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Stack(
                                    children: [
                                      GridView.builder(
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        gridDelegate:
                                            const SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: boardN,
                                          crossAxisSpacing: 8,
                                          mainAxisSpacing: 8,
                                        ),
                                        itemCount: boardN * boardN,
                                        itemBuilder: (context, i) {
                                          final r = i ~/ boardN;
                                          final c = i % boardN;
                                          final v = game.cells[r][c];
                                          final merged =
                                              game.justMerged.contains((r, c));
                                          final spawned =
                                              game.justSpawned.contains((r, c));
                                          return _Tile(
                                            value: v,
                                            merged: merged,
                                            spawned: spawned,
                                          );
                                        },
                                      ),
                                      if (game.showWin)
                                        _Overlay(
                                          title: '2048',
                                          body: 'Можно играть дальше.',
                                          a: 'Дальше',
                                          b: 'Заново',
                                          onA: game.keepGoing,
                                          onB: () {
                                            _hit();
                                            game.reset();
                                          },
                                        ),
                                      if (game.over && !game.showWin)
                                        _Overlay(
                                          title: 'Ход кончился',
                                          body: 'Рекорд ${game.high}',
                                          a: 'Заново',
                                          onA: () {
                                            _hit();
                                            game.reset();
                                          },
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: () {
                        _hit();
                        game.reset();
                      },
                      child: Text(
                        'Заново',
                        style: GoogleFonts.unbounded(color: _gold),
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => _about(context),
                      child: Text(
                        'О игре',
                        style: GoogleFonts.unbounded(
                          color: _ink.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'github.com/thekingoffamily/slozhi',
                style: GoogleFonts.unbounded(
                  fontSize: 10,
                  color: _ink.withValues(alpha: 0.35),
                ),
              ),
              const SizedBox(height: 6),
              if (_ready) const StickyBanner(),
            ],
          ),
        ),
      ),
    );
  }

  void _about(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _well,
      showDragHandle: true,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Сложи',
                style: GoogleFonts.unbounded(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Свайп по полю 4×4. Две одинаковые плитки становятся одной с суммой. Цель — 2048, потом можно продолжить.',
                style: GoogleFonts.unbounded(
                  fontSize: 13,
                  height: 1.4,
                  color: _ink.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Исходники: $_origin',
                style: GoogleFonts.unbounded(
                  fontSize: 12,
                  color: _gold,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ScoreChip extends StatelessWidget {
  const _ScoreChip({required this.label, required this.n});
  final String label;
  final int n;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _well,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            Text(
              label,
              style: GoogleFonts.unbounded(
                fontSize: 9,
                color: _ink.withValues(alpha: 0.5),
              ),
            ),
            Text(
              '$n',
              style: GoogleFonts.unbounded(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _gold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.value,
    required this.merged,
    required this.spawned,
  });
  final int value;
  final bool merged;
  final bool spawned;

  @override
  Widget build(BuildContext context) {
    final body = DecoratedBox(
      decoration: BoxDecoration(
        color: tileFill(value),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Center(
        child: value == 0
            ? const SizedBox.shrink()
            : Text(
                '$value',
                style: GoogleFonts.unbounded(
                  fontSize: tileSize(value),
                  fontWeight: FontWeight.w700,
                  color: tileInk(value),
                ),
              ),
      ),
    );
    if (value == 0) return body;
    return TweenAnimationBuilder<double>(
      key: ValueKey('$value-$merged-$spawned'),
      tween: Tween(begin: spawned ? 0.35 : (merged ? 1.12 : 1), end: 1),
      duration: Duration(milliseconds: spawned ? 180 : (merged ? 220 : 1)),
      curve: Curves.easeOutBack,
      builder: (_, t, child) => Transform.scale(scale: t, child: child),
      child: body,
    );
  }
}

class _Overlay extends StatelessWidget {
  const _Overlay({
    required this.title,
    required this.body,
    required this.a,
    this.b,
    required this.onA,
    this.onB,
  });
  final String title;
  final String body;
  final String a;
  final String? b;
  final VoidCallback onA;
  final VoidCallback? onB;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _bg.withValues(alpha: 0.82),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: GoogleFonts.unbounded(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: _gold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                body,
                style: GoogleFonts.unbounded(fontSize: 13, color: _ink),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: onA,
                    child: Text(
                      a,
                      style: GoogleFonts.unbounded(color: _gold),
                    ),
                  ),
                  if (b != null && onB != null)
                    TextButton(
                      onPressed: onB,
                      child: Text(
                        b!,
                        style: GoogleFonts.unbounded(
                          color: _ink.withValues(alpha: 0.7),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
