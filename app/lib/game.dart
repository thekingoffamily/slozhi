import 'dart:math';

import 'package:flutter/foundation.dart';

const boardN = 4;
const winTile = 2048;

enum Dir { left, right, up, down }

class LineSlide {
  const LineSlide(this.line, this.score, this.merged);
  final List<int> line;
  final int score;
  final List<int> merged;
}

/// Compact left, merge equal neighbours once, pad. Standard 2048.
LineSlide slideLine(List<int> raw) {
  final tiles = [for (final v in raw) if (v != 0) v];
  final out = <int>[];
  final merged = <int>[];
  var score = 0;
  var i = 0;
  while (i < tiles.length) {
    if (i + 1 < tiles.length && tiles[i] == tiles[i + 1]) {
      final v = tiles[i] * 2;
      merged.add(out.length);
      out.add(v);
      score += v;
      i += 2;
    } else {
      out.add(tiles[i]);
      i++;
    }
  }
  while (out.length < boardN) {
    out.add(0);
  }
  return LineSlide(out, score, merged);
}

class Slozhi extends ChangeNotifier {
  Slozhi({Random? rng, int high = 0}) : _rng = rng ?? Random() {
    this.high = high;
    reset(spawn: true);
  }

  final Random _rng;
  late List<List<int>> cells;
  var score = 0;
  var high = 0;
  var over = false;
  var showWin = false;
  var _wonOnce = false;
  final justMerged = <(int, int)>{};
  final justSpawned = <(int, int)>{};

  void reset({bool spawn = true}) {
    cells = List.generate(boardN, (_) => List.filled(boardN, 0));
    score = 0;
    over = false;
    showWin = false;
    _wonOnce = false;
    justMerged.clear();
    justSpawned.clear();
    if (spawn) {
      _spawn();
      _spawn();
    }
    notifyListeners();
  }

  void keepGoing() {
    showWin = false;
    notifyListeners();
  }

  bool swipe(Dir d) {
    if (over) return false;
    justMerged.clear();
    justSpawned.clear();
    var moved = false;
    var gained = 0;
    for (var i = 0; i < boardN; i++) {
      final line = _extract(d, i);
      final res = slideLine(line);
      if (!listEquals(res.line, line)) moved = true;
      gained += res.score;
      _write(d, i, res.line);
      for (final idx in res.merged) {
        justMerged.add(_pos(d, i, idx));
      }
    }
    if (!moved) return false;
    score += gained;
    if (score > high) high = score;
    _spawn();
    if (!_wonOnce && cells.any((row) => row.any((v) => v >= winTile))) {
      _wonOnce = true;
      showWin = true;
    }
    over = !_canMove;
    notifyListeners();
    return true;
  }

  bool get _canMove {
    for (var r = 0; r < boardN; r++) {
      for (var c = 0; c < boardN; c++) {
        final v = cells[r][c];
        if (v == 0) return true;
        if (c + 1 < boardN && v == cells[r][c + 1]) return true;
        if (r + 1 < boardN && v == cells[r + 1][c]) return true;
      }
    }
    return false;
  }

  void _spawn() {
    final empty = <(int, int)>[];
    for (var r = 0; r < boardN; r++) {
      for (var c = 0; c < boardN; c++) {
        if (cells[r][c] == 0) empty.add((r, c));
      }
    }
    if (empty.isEmpty) return;
    final pick = empty[_rng.nextInt(empty.length)];
    cells[pick.$1][pick.$2] = _rng.nextDouble() < 0.9 ? 2 : 4;
    justSpawned.add(pick);
  }

  List<int> _extract(Dir d, int i) {
    switch (d) {
      case Dir.left:
        return List<int>.from(cells[i]);
      case Dir.right:
        return cells[i].reversed.toList();
      case Dir.up:
        return [for (var r = 0; r < boardN; r++) cells[r][i]];
      case Dir.down:
        return [for (var r = boardN - 1; r >= 0; r--) cells[r][i]];
    }
  }

  void _write(Dir d, int i, List<int> line) {
    switch (d) {
      case Dir.left:
        cells[i] = List<int>.from(line);
      case Dir.right:
        cells[i] = line.reversed.toList();
      case Dir.up:
        for (var r = 0; r < boardN; r++) {
          cells[r][i] = line[r];
        }
      case Dir.down:
        for (var r = 0; r < boardN; r++) {
          cells[r][i] = line[boardN - 1 - r];
        }
    }
  }

  (int, int) _pos(Dir d, int i, int idx) {
    switch (d) {
      case Dir.left:
        return (i, idx);
      case Dir.right:
        return (i, boardN - 1 - idx);
      case Dir.up:
        return (idx, i);
      case Dir.down:
        return (boardN - 1 - idx, i);
    }
  }
}
