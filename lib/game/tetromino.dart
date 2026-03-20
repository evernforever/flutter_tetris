import 'dart:math';
import 'package:flutter/material.dart';

enum TetrominoType { I, O, T, S, Z, J, L }

// Classic Tetris colors (NES/Arcade era, late 1980s~early 1990s)
const Map<TetrominoType, Color> tetrominoColors = {
  TetrominoType.I: Color(0xFF00FFFF), // 밝은 시안 (CRT 형광색)
  TetrominoType.O: Color(0xFFFFFF00), // 밝은 노랑
  TetrominoType.T: Color(0xFFFF00FF), // 마젠타
  TetrominoType.S: Color(0xFF00FF00), // 밝은 초록
  TetrominoType.Z: Color(0xFFFF2020), // 원색 빨강
  TetrominoType.J: Color(0xFF2040FF), // 원색 파랑
  TetrominoType.L: Color(0xFFFF8800), // 주황
};

// Each piece has 4 rotation states.
// Each state is a list of [row, col] offsets within a 4x4 bounding box.
const Map<TetrominoType, List<List<List<int>>>> tetrominoShapes = {
  TetrominoType.I: [
    [[1, 0], [1, 1], [1, 2], [1, 3]],
    [[0, 2], [1, 2], [2, 2], [3, 2]],
    [[2, 0], [2, 1], [2, 2], [2, 3]],
    [[0, 1], [1, 1], [2, 1], [3, 1]],
  ],
  TetrominoType.O: [
    [[0, 1], [0, 2], [1, 1], [1, 2]],
    [[0, 1], [0, 2], [1, 1], [1, 2]],
    [[0, 1], [0, 2], [1, 1], [1, 2]],
    [[0, 1], [0, 2], [1, 1], [1, 2]],
  ],
  TetrominoType.T: [
    [[0, 1], [1, 0], [1, 1], [1, 2]],
    [[0, 1], [1, 1], [1, 2], [2, 1]],
    [[1, 0], [1, 1], [1, 2], [2, 1]],
    [[0, 1], [1, 0], [1, 1], [2, 1]],
  ],
  TetrominoType.S: [
    [[0, 1], [0, 2], [1, 0], [1, 1]],
    [[0, 1], [1, 1], [1, 2], [2, 2]],
    [[1, 1], [1, 2], [2, 0], [2, 1]],
    [[0, 0], [1, 0], [1, 1], [2, 1]],
  ],
  TetrominoType.Z: [
    [[0, 0], [0, 1], [1, 1], [1, 2]],
    [[0, 2], [1, 1], [1, 2], [2, 1]],
    [[1, 0], [1, 1], [2, 1], [2, 2]],
    [[0, 1], [1, 0], [1, 1], [2, 0]],
  ],
  TetrominoType.J: [
    [[0, 0], [1, 0], [1, 1], [1, 2]],
    [[0, 1], [0, 2], [1, 1], [2, 1]],
    [[1, 0], [1, 1], [1, 2], [2, 2]],
    [[0, 1], [1, 1], [2, 0], [2, 1]],
  ],
  TetrominoType.L: [
    [[0, 2], [1, 0], [1, 1], [1, 2]],
    [[0, 1], [1, 1], [2, 1], [2, 2]],
    [[1, 0], [1, 1], [1, 2], [2, 0]],
    [[0, 0], [0, 1], [1, 1], [2, 1]],
  ],
};

class Tetromino {
  final TetrominoType type;
  final int rotation;
  final int row;
  final int col;

  const Tetromino({
    required this.type,
    this.rotation = 0,
    required this.row,
    required this.col,
  });

  List<List<int>> get cells => tetrominoShapes[type]![rotation];
  Color get color => tetrominoColors[type]!;

  List<List<int>> get absoluteCells =>
      cells.map((cell) => [row + cell[0], col + cell[1]]).toList();

  Tetromino copyWith({int? rotation, int? row, int? col}) => Tetromino(
        type: type,
        rotation: rotation ?? this.rotation,
        row: row ?? this.row,
        col: col ?? this.col,
      );

  static TetrominoType randomType() {
    final types = TetrominoType.values;
    return types[Random().nextInt(types.length)];
  }
}
