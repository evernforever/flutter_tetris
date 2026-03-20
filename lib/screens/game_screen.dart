import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../game/game_controller.dart';
import '../game/tetromino.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final GameController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = GameController();
    _ctrl.addListener(_onUpdate);
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        _ctrl.moveLeft();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowRight:
        _ctrl.moveRight();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowUp:
        if (event is KeyDownEvent) _ctrl.rotate();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowDown:
        _ctrl.softDrop();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.space:
        if (event is KeyDownEvent) _ctrl.hardDrop();
        return KeyEventResult.handled;
      case LogicalKeyboardKey.keyP:
        if (event is KeyDownEvent) _ctrl.togglePause();
        return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onUpdate);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      autofocus: true,
      onKeyEvent: _handleKey,
      child: Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(ctrl: _ctrl),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      flex: 3,
                      child: _BoardArea(ctrl: _ctrl),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 80,
                      child: _SidePanel(ctrl: _ctrl),
                    ),
                  ],
                ),
              ),
            ),
            _ControlBar(ctrl: _ctrl),
          ],
        ),
      ),
    ));
  }
}


// ──────────────────────────────────────────
// Top bar
// ──────────────────────────────────────────
class _TopBar extends StatelessWidget {
  final GameController ctrl;
  const _TopBar({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Text(
            'TETRIS',
            style: TextStyle(
              color: Colors.cyanAccent,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 4,
            ),
          ),
          const Spacer(),
          if (ctrl.isStarted)
            GestureDetector(
              onTap: ctrl.togglePause,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  ctrl.isPaused ? Icons.play_arrow : Icons.pause,
                  color: Colors.white70,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────
// Board area with overlays
// ──────────────────────────────────────────
class _BoardArea extends StatelessWidget {
  final GameController ctrl;
  const _BoardArea({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final cellSize = min(
        constraints.maxWidth / boardCols,
        constraints.maxHeight / boardRows,
      );
      final boardW = cellSize * boardCols;
      final boardH = cellSize * boardRows;

      return Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: boardW,
            height: boardH,
            decoration: BoxDecoration(
              color: const Color(0xFF111122),
              border: Border.all(color: Colors.blueGrey.shade700, width: 2),
            ),
            child: CustomPaint(
              painter: _BoardPainter(
                board: ctrl.board,
                currentPiece: ctrl.currentPiece,
                cellSize: cellSize,
              ),
            ),
          ),
          if (!ctrl.isStarted) _StartOverlay(ctrl: ctrl),
          if (ctrl.isGameOver) _GameOverOverlay(ctrl: ctrl),
          if (ctrl.isPaused && !ctrl.isGameOver) _PauseOverlay(ctrl: ctrl),
        ],
      );
    });
  }
}

// ──────────────────────────────────────────
// Board CustomPainter
// ──────────────────────────────────────────
class _BoardPainter extends CustomPainter {
  final List<List<Color?>> board;
  final Tetromino? currentPiece;
  final double cellSize;

  _BoardPainter({
    required this.board,
    required this.currentPiece,
    required this.cellSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _drawGrid(canvas, size);
    _drawBoard(canvas);
    if (currentPiece != null) _drawPiece(canvas, currentPiece!);
  }

  void _drawGrid(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF1A1A33)
      ..strokeWidth = 0.5;
    for (int r = 1; r < boardRows; r++) {
      canvas.drawLine(
        Offset(0, r * cellSize),
        Offset(size.width, r * cellSize),
        paint,
      );
    }
    for (int c = 1; c < boardCols; c++) {
      canvas.drawLine(
        Offset(c * cellSize, 0),
        Offset(c * cellSize, size.height),
        paint,
      );
    }
  }

  void _drawBoard(Canvas canvas) {
    for (int r = 0; r < boardRows; r++) {
      for (int c = 0; c < boardCols; c++) {
        final color = board[r][c];
        if (color != null) _drawCell(canvas, r, c, color);
      }
    }
  }

  void _drawPiece(Canvas canvas, Tetromino piece) {
    for (final cell in piece.absoluteCells) {
      final r = cell[0];
      final c = cell[1];
      if (r < 0 || r >= boardRows || c < 0 || c >= boardCols) continue;
      _drawCell(canvas, r, c, piece.color);
    }
  }

  void _drawCell(Canvas canvas, int r, int c, Color color) {
    final bevel = (cellSize * 0.18).clamp(2.0, 5.0);
    final outer = Rect.fromLTWH(
      c * cellSize + 1,
      r * cellSize + 1,
      cellSize - 2,
      cellSize - 2,
    );
    final inner = Rect.fromLTWH(
      outer.left + bevel,
      outer.top + bevel,
      outer.width - bevel * 2,
      outer.height - bevel * 2,
    );

    // 어두운 외곽 테두리
    canvas.drawRect(outer, Paint()..color = Colors.black54);

    // 베벨 하이라이트 (좌·상 삼각형 — 밝게)
    final highlight = Paint()..color = _lighten(color, 0.55);
    final shadow = Paint()..color = _darken(color, 0.45);

    // 상단 베벨
    canvas.drawPath(
      Path()
        ..moveTo(outer.left, outer.top)
        ..lineTo(outer.right, outer.top)
        ..lineTo(inner.right, inner.top)
        ..lineTo(inner.left, inner.top)
        ..close(),
      highlight,
    );
    // 좌측 베벨
    canvas.drawPath(
      Path()
        ..moveTo(outer.left, outer.top)
        ..lineTo(inner.left, inner.top)
        ..lineTo(inner.left, inner.bottom)
        ..lineTo(outer.left, outer.bottom)
        ..close(),
      highlight,
    );
    // 하단 베벨
    canvas.drawPath(
      Path()
        ..moveTo(outer.left, outer.bottom)
        ..lineTo(inner.left, inner.bottom)
        ..lineTo(inner.right, inner.bottom)
        ..lineTo(outer.right, outer.bottom)
        ..close(),
      shadow,
    );
    // 우측 베벨
    canvas.drawPath(
      Path()
        ..moveTo(outer.right, outer.top)
        ..lineTo(outer.right, outer.bottom)
        ..lineTo(inner.right, inner.bottom)
        ..lineTo(inner.right, inner.top)
        ..close(),
      shadow,
    );

    // 중앙 면 (기본 색)
    canvas.drawRect(inner, Paint()..color = color);

    // 중앙 좌상단에 작은 광택 하이라이트
    final shine = Rect.fromLTWH(
      inner.left + 1,
      inner.top + 1,
      inner.width * 0.38,
      inner.height * 0.28,
    );
    canvas.drawRect(
      shine,
      Paint()..color = Colors.white.withAlpha(60),
    );
  }

  Color _lighten(Color color, double amount) {
    final r = (color.r + (1.0 - color.r) * amount).clamp(0.0, 1.0);
    final g = (color.g + (1.0 - color.g) * amount).clamp(0.0, 1.0);
    final b = (color.b + (1.0 - color.b) * amount).clamp(0.0, 1.0);
    return Color.from(alpha: 1.0, red: r, green: g, blue: b);
  }

  Color _darken(Color color, double amount) {
    final r = (color.r * (1.0 - amount)).clamp(0.0, 1.0);
    final g = (color.g * (1.0 - amount)).clamp(0.0, 1.0);
    final b = (color.b * (1.0 - amount)).clamp(0.0, 1.0);
    return Color.from(alpha: 1.0, red: r, green: g, blue: b);
  }

  @override
  bool shouldRepaint(_BoardPainter old) => true;
}

// ──────────────────────────────────────────
// Side panel: next piece + stats
// ──────────────────────────────────────────
class _SidePanel extends StatelessWidget {
  final GameController ctrl;
  const _SidePanel({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('NEXT'),
        const SizedBox(height: 4),
        _NextPieceBox(piece: ctrl.nextPiece),
        const SizedBox(height: 20),
        _label('SCORE'),
        _value('${ctrl.score}'),
        const SizedBox(height: 12),
        _label('LEVEL'),
        _value('${ctrl.level}'),
        const SizedBox(height: 12),
        _label('LINES'),
        _value('${ctrl.linesCleared}'),
      ],
    );
  }

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(
          color: Colors.blueGrey,
          fontSize: 11,
          letterSpacing: 1.5,
          fontWeight: FontWeight.w600,
        ),
      );

  Widget _value(String text) => Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      );
}

class _NextPieceBox extends StatelessWidget {
  final Tetromino? piece;
  const _NextPieceBox({required this.piece});

  @override
  Widget build(BuildContext context) {
    const boxSize = 72.0;
    const cellSize = boxSize / 4;
    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: const Color(0xFF111122),
        border: Border.all(color: Colors.blueGrey.shade700),
        borderRadius: BorderRadius.circular(4),
      ),
      child: piece == null
          ? null
          : CustomPaint(
              painter: _NextPiecePainter(piece: piece!, cellSize: cellSize),
            ),
    );
  }
}

class _NextPiecePainter extends CustomPainter {
  final Tetromino piece;
  final double cellSize;
  const _NextPiecePainter({required this.piece, required this.cellSize});

  @override
  void paint(Canvas canvas, Size size) {
    for (final cell in piece.cells) {
      final r = cell[0];
      final c = cell[1];
      final rect = Rect.fromLTWH(
        c * cellSize + 1,
        r * cellSize + 1,
        cellSize - 2,
        cellSize - 2,
      );
      canvas.drawRect(rect, Paint()..color = piece.color);
      canvas.drawRect(
        rect,
        Paint()
          ..color = Colors.white24
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(_NextPiecePainter old) =>
      old.piece.type != piece.type || old.piece.rotation != piece.rotation;
}

// ──────────────────────────────────────────
// Control buttons
// ──────────────────────────────────────────
class _ControlBar extends StatelessWidget {
  final GameController ctrl;
  const _ControlBar({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _CtrlBtn(
                icon: Icons.arrow_back_ios_rounded,
                onTap: ctrl.moveLeft,
                onRepeat: ctrl.moveLeft,
              ),
              _CtrlBtn(
                icon: Icons.rotate_right_rounded,
                onTap: ctrl.rotate,
              ),
              _CtrlBtn(
                icon: Icons.arrow_forward_ios_rounded,
                onTap: ctrl.moveRight,
                onRepeat: ctrl.moveRight,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _CtrlBtn(
                icon: Icons.arrow_downward_rounded,
                label: 'SOFT',
                onTap: ctrl.softDrop,
                onRepeat: ctrl.softDrop,
              ),
              _CtrlBtn(
                icon: Icons.keyboard_double_arrow_down_rounded,
                label: 'DROP',
                onTap: ctrl.hardDrop,
                color: Colors.cyanAccent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CtrlBtn extends StatefulWidget {
  final IconData icon;
  final String? label;
  final VoidCallback onTap;
  final VoidCallback? onRepeat;
  final Color? color;

  const _CtrlBtn({
    required this.icon,
    this.label,
    required this.onTap,
    this.onRepeat,
    this.color,
  });

  @override
  State<_CtrlBtn> createState() => _CtrlBtnState();
}

class _CtrlBtnState extends State<_CtrlBtn> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        widget.onTap();
        if (widget.onRepeat != null) {
          setState(() => _pressed = true);
          _startRepeat();
        }
      },
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 80),
        width: 72,
        height: widget.label != null ? 60 : 52,
        decoration: BoxDecoration(
          color: _pressed
              ? (widget.color ?? Colors.blueGrey).withAlpha(60)
              : const Color(0xFF1E2040),
          border: Border.all(
            color: widget.color ?? Colors.blueGrey.shade600,
            width: 1.5,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(widget.icon, color: widget.color ?? Colors.white70, size: 24),
            if (widget.label != null) ...[
              const SizedBox(height: 2),
              Text(
                widget.label!,
                style: TextStyle(
                  color: widget.color ?? Colors.white54,
                  fontSize: 9,
                  letterSpacing: 1,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _startRepeat() async {
    await Future.delayed(const Duration(milliseconds: 300));
    while (_pressed && mounted) {
      widget.onRepeat?.call();
      await Future.delayed(const Duration(milliseconds: 60));
    }
  }
}

// ──────────────────────────────────────────
// Overlays
// ──────────────────────────────────────────
class _StartOverlay extends StatelessWidget {
  final GameController ctrl;
  const _StartOverlay({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return _Overlay(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'TETRIS',
            style: TextStyle(
              color: Colors.cyanAccent,
              fontSize: 36,
              fontWeight: FontWeight.bold,
              letterSpacing: 6,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '클래식 블록 게임',
            style: TextStyle(color: Colors.white54, fontSize: 14),
          ),
          const SizedBox(height: 32),
          _PlayButton(label: '게임 시작', onTap: ctrl.startGame),
        ],
      ),
    );
  }
}

class _GameOverOverlay extends StatelessWidget {
  final GameController ctrl;
  const _GameOverOverlay({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return _Overlay(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'GAME OVER',
            style: TextStyle(
              color: Colors.redAccent,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '점수: ${ctrl.score}',
            style: const TextStyle(color: Colors.white, fontSize: 20),
          ),
          Text(
            '레벨: ${ctrl.level}  라인: ${ctrl.linesCleared}',
            style: const TextStyle(color: Colors.white60, fontSize: 14),
          ),
          const SizedBox(height: 28),
          _PlayButton(label: '다시 시작', onTap: ctrl.startGame),
        ],
      ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  final GameController ctrl;
  const _PauseOverlay({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return _Overlay(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'PAUSED',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              letterSpacing: 4,
            ),
          ),
          const SizedBox(height: 24),
          _PlayButton(label: '계속하기', onTap: ctrl.togglePause),
        ],
      ),
    );
  }
}

class _Overlay extends StatelessWidget {
  final Widget child;
  const _Overlay({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withAlpha(180),
      child: Center(child: child),
    );
  }
}

class _PlayButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PlayButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.cyanAccent.withAlpha(30),
          border: Border.all(color: Colors.cyanAccent, width: 2),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.cyanAccent,
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }
}
