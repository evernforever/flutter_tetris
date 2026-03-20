import 'dart:async';
import 'package:flutter/material.dart';
import 'tetromino.dart';
import 'sound_manager.dart';

const int boardRows = 20;
const int boardCols = 10;

class GameController extends ChangeNotifier {
  final _sound = SoundManager();

  List<List<Color?>> board =
      List.generate(boardRows, (_) => List.filled(boardCols, null));

  Tetromino? currentPiece;
  Tetromino? nextPiece;

  int score = 0;
  int level = 1;
  int linesCleared = 0;

  bool isGameOver = false;
  bool isPaused = false;
  bool isStarted = false;

  Timer? _timer;

  GameController() {
    nextPiece = _newPiece();
  }

  Tetromino _newPiece() =>
      Tetromino(type: Tetromino.randomType(), row: 0, col: 3);

  void startGame() {
    isGameOver = false;
    isPaused = false;
    isStarted = true;
    score = 0;
    level = 1;
    linesCleared = 0;
    board = List.generate(boardRows, (_) => List.filled(boardCols, null));
    nextPiece = _newPiece();
    _spawnPiece();
    _startTimer();
    _sound.playGameStart();
    notifyListeners();
  }

  void _spawnPiece() {
    currentPiece = nextPiece;
    nextPiece = _newPiece();
    if (currentPiece != null && !_isValid(currentPiece!)) {
      isGameOver = true;
      _timer?.cancel();
      _sound.playGameOver();
    }
  }

  int get _intervalMs {
    final ms = 1000 - (level - 1) * 80;
    return ms < 100 ? 100 : ms;
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(Duration(milliseconds: _intervalMs), (_) {
      if (!isPaused && !isGameOver) _tick();
    });
  }

  void _tick() => _moveDown();

  bool _isValid(Tetromino piece) {
    for (final cell in piece.absoluteCells) {
      final r = cell[0];
      final c = cell[1];
      if (r >= boardRows || c < 0 || c >= boardCols) return false;
      if (r >= 0 && board[r][c] != null) return false;
    }
    return true;
  }

  void moveLeft() {
    if (!_canAct) return;
    final moved = currentPiece!.copyWith(col: currentPiece!.col - 1);
    if (_isValid(moved)) {
      currentPiece = moved;
      notifyListeners();
    }
  }

  void moveRight() {
    if (!_canAct) return;
    final moved = currentPiece!.copyWith(col: currentPiece!.col + 1);
    if (_isValid(moved)) {
      currentPiece = moved;
      notifyListeners();
    }
  }

  void softDrop() {
    if (!_canAct) return;
    _moveDown();
    score += 1;
  }

  void hardDrop() {
    if (!_canAct) return;
    int dropped = 0;
    while (true) {
      final moved = currentPiece!.copyWith(row: currentPiece!.row + 1);
      if (_isValid(moved)) {
        currentPiece = moved;
        dropped++;
      } else {
        break;
      }
    }
    score += dropped * 2;
    _lockPiece();
    notifyListeners();
  }

  void rotate() {
    if (!_canAct) return;
    final nextRot = (currentPiece!.rotation + 1) % 4;
    final rotated = currentPiece!.copyWith(rotation: nextRot);

    // Try rotation with wall kicks
    const kicks = [
      [0, 0],
      [-1, 0],
      [1, 0],
      [-2, 0],
      [2, 0],
      [0, -1],
      [0, 1],
    ];
    for (final kick in kicks) {
      final candidate =
          rotated.copyWith(col: rotated.col + kick[0], row: rotated.row + kick[1]);
      if (_isValid(candidate)) {
        currentPiece = candidate;
        break;
      }
    }
    notifyListeners();
  }

  bool get _canAct =>
      currentPiece != null && !isGameOver && !isPaused && isStarted;

  void _moveDown() {
    if (currentPiece == null || isGameOver) return;
    final moved = currentPiece!.copyWith(row: currentPiece!.row + 1);
    if (_isValid(moved)) {
      currentPiece = moved;
      notifyListeners();
    } else {
      _lockPiece();
    }
  }

  void _lockPiece() {
    if (currentPiece == null) return;
    _sound.playHardDrop();
    for (final cell in currentPiece!.absoluteCells) {
      final r = cell[0];
      final c = cell[1];
      if (r >= 0 && r < boardRows && c >= 0 && c < boardCols) {
        board[r][c] = currentPiece!.color;
      }
    }
    _clearLines();
    _spawnPiece();
    if (!isGameOver) _startTimer();
    notifyListeners();
  }

  void _clearLines() {
    final fullLines = <int>[];
    for (int r = 0; r < boardRows; r++) {
      if (board[r].every((cell) => cell != null)) fullLines.add(r);
    }
    if (fullLines.isEmpty) return;

    // Remove from bottom to top so indices stay valid
    fullLines.sort((a, b) => b.compareTo(a));
    for (final r in fullLines) {
      board.removeAt(r);
    }
    for (int i = 0; i < fullLines.length; i++) {
      board.insert(0, List.filled(boardCols, null));
    }

    linesCleared += fullLines.length;
    const lineScores = [0, 100, 300, 500, 800];
    score += lineScores[fullLines.length.clamp(0, 4)] * level;
    level = linesCleared + 1;
    _sound.playLineClear();
  }

  Tetromino? get ghostPiece {
    if (currentPiece == null) return null;
    var ghost = currentPiece!;
    while (true) {
      final moved = ghost.copyWith(row: ghost.row + 1);
      if (_isValid(moved)) {
        ghost = moved;
      } else {
        break;
      }
    }
    return ghost.row == currentPiece!.row ? null : ghost;
  }

  void togglePause() {
    if (isGameOver || !isStarted) return;
    isPaused = !isPaused;
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sound.dispose();
    super.dispose();
  }
}
