// SPDX-License-Identifier: MIT
import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:kernoid_bridge/kernoid_bridge.dart';

import 'sealed.dart';

/// A PDF that is open. Behind it is kernoid's reader (hayro, in Rust); tests put their own there.
abstract class Score {
  /// Opens a file, without it ever being readable on the disk. Throws a [PdfError], [Unsealable], or a
  /// [FileSystemException].
  static Future<Score> Function(SealedFile file) open = _HayroScore.open;

  /// Each page's size in points.
  List<ui.Size> get pages;

  /// Draws a page, counted from 0, so many pixels wide. Whoever asked disposes of the picture. Throws a [PdfError].
  Future<DrawnPage> draw(int page, int width);

  void close();
}

/// A page as a picture.
class DrawnPage {
  const DrawnPage(this.image, {this.incomplete = false});

  final ui.Image image;

  /// Something of the page is missing: a font, a picture, or a part that cannot be read.
  final bool incomplete;
}

class _HayroScore implements Score {
  _HayroScore(this._id, this.pages);

  static Future<Score> open(SealedFile file) async {
    returnLargeMemoryAtOnce();
    final score = jsonDecode(utf8.decode(await askNative('open', file.place))) as Map<String, Object?>;
    final sizes = [for (final one in score['sizes']! as List<Object?>) (one! as num).toDouble()];
    return _HayroScore(score['id']! as int, [
      for (var i = 0; i + 1 < sizes.length; i += 2) ui.Size(sizes[i], sizes[i + 1]),
    ]);
  }

  final int _id;

  @override
  final List<ui.Size> pages;

  @override
  Future<DrawnPage> draw(int page, int width) async {
    final answer = await askNative('draw', {'id': _id, 'page': page, 'width': width});
    final picture = _HayroPicture(jsonDecode(utf8.decode(answer)) as Map<String, Object?>);
    return DrawnPage(await picture.toImage(), incomplete: picture.missingParts);
  }

  @override
  void close() {
    unawaited(askNative('close', {'id': _id}).whenComplete(returnFreedMemory));
  }
}

/// A picture whose pixels lie in the native library until it is disposed of: kernoid's `toImage` reads them there.
class _HayroPicture implements PdfPicture {
  _HayroPicture(Map<String, Object?> json)
    : _id = json['id']! as int,
      address = json['address']! as int,
      width = json['width']! as int,
      height = json['height']! as int,
      missingParts = json['incomplete']! as bool;

  final int _id;

  @override
  final int address;
  @override
  final int width;
  @override
  final int height;
  @override
  final bool missingParts;
  @override
  bool get missingFonts => false;
  @override
  bool get missingImages => false;

  @override
  bool isDisposed = false;

  @override
  void dispose() {
    if (isDisposed) return;
    isDisposed = true;
    unawaited(askNative('free', {'id': _id}));
  }
}

/// The pictures of the pages around the one that is played from: drawn one after the other, the ones in sight first, then the
/// next ones, so that turning does not wait. What is far away is let go of.
class PageStore extends ChangeNotifier {
  PageStore(this.score);

  final Score score;

  final _pictures = <int, (int width, DrawnPage page)>{};
  final _failed = <int, PdfError>{};

  /// What is wanted, the most urgent first: a page and its width in pixels.
  List<(int, int)> _wanted = const [];
  bool _drawing = false;
  bool _closed = false;

  DrawnPage? picture(int page) => _pictures[page]?.$2;

  PdfError? error(int page) => _failed[page];

  /// Whether a page that was drawn lacks something.
  bool incomplete(int page) => _pictures[page]?.$2.incomplete ?? false;

  /// Wants these pages at these widths and no others.
  void want(List<(int page, int width)> pages) {
    _wanted = [
      for (final one in pages)
        if (one.$1 >= 0 && one.$1 < score.pages.length && one.$2 > 0) one,
    ];
    final near = {for (final (page, _) in _wanted) page};
    for (final page in _pictures.keys.toList()) {
      if (!near.contains(page)) _pictures.remove(page)!.$2.image.dispose();
    }
    unawaited(_draw());
  }

  /// Tries a page again that could not be drawn.
  void again(int page) {
    if (_failed.remove(page) == null) return;
    notifyListeners();
    unawaited(_draw());
  }

  (int, int)? _next() {
    for (final (page, width) in _wanted) {
      if (!_failed.containsKey(page) && _pictures[page]?.$1 != width) return (page, width);
    }
    return null;
  }

  Future<void> _draw() async {
    if (_drawing) return;
    _drawing = true;
    try {
      while (!_closed) {
        final next = _next();
        if (next == null) return;
        final (page, width) = next;
        try {
          final drawn = await score.draw(page, width);
          if (_closed || !_wanted.contains(next)) {
            drawn.image.dispose();
            continue;
          }
          final before = _pictures[page];
          _pictures[page] = (width, drawn);
          notifyListeners();
          before?.$2.image.dispose();
        } catch (error) {
          if (_closed) return;
          _failed[page] = error is PdfError ? error : PdfError.failed;
          notifyListeners();
        }
      }
    } finally {
      _drawing = false;
    }
  }

  @override
  void dispose() {
    _closed = true;
    for (final (_, page) in _pictures.values) {
      page.image.dispose();
    }
    _pictures.clear();
    score.close();
    super.dispose();
  }
}
