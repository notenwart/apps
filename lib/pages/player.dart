// SPDX-License-Identifier: MIT
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:kernoid_bridge/kernoid_bridge.dart' show PdfError;
import 'package:kernoid_ui/ui.dart';

import '../app/markings.dart';
import '../app/model.dart';
import '../app/pieces.dart';
import '../app/score.dart';
import '../app/screen.dart';
import '../app/sealed.dart';
import '../app/words.dart';
import '../l10n/texts.dart';
import 'bar.dart';
import 'notice.dart';

/// Sheet music to play from: whole pages, one or two at a time. Tapping at the side, swiping, keys and foot pedals (which
/// send keys) turn them, and after the last page comes the next piece. A tap in the middle shows and hides everything else.
class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key, required this.model, required this.pieces, required this.start});

  final AppModel model;
  final List<Piece> pieces;
  final int start;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  static const _gap = 6.0;
  static const _background = Color(0xFF22262E);

  /// No page is drawn wider: an A4 page has about 350 dots per inch then.
  static const _widest = 2900;

  late int _piece = widget.start;
  int _page = 0;

  OpenPart? _part;
  PageStore? _pages;
  Object? _error;

  /// What is written on the part, once it is there.
  Markings? _markings;
  bool _noMarkings = false;

  /// Whether what the leaders wrote is shown, too.
  bool _leaders = true;

  /// Counts what was opened: an answer for an earlier piece is let go of.
  int _opening = 0;

  /// Whether to show two pages side by side; as it fits until somebody chooses.
  bool? _two;
  bool _controls = true;
  bool _full = false;
  Timer? _hide;

  /// Somebody finds their way by what a screen reader says, or with switches: nothing may go away by itself then.
  bool _accessible = false;

  /// The room the pages have, from the last layout.
  Size _room = Size.zero;

  final _zoom = TransformationController();
  Offset _swipe = Offset.zero;
  int _fingers = 0;
  bool _pinched = false;

  Piece get _now => widget.pieces[_piece];
  int get _count => _pages?.score.pages.length ?? 0;
  double get _scale => _zoom.value.getMaxScaleOnAxis();

  File get _choice => File('${widget.model.root.path}${Platform.pathSeparator}pages');

  @override
  void initState() {
    super.initState();
    unawaited(PlayingScreen.stayOn(true));
    if (!PlayingScreen.canChoose) unawaited(PlayingScreen.full(true));
    unawaited(_readChoice());
    unawaited(_open());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final accessible = MediaQuery.accessibleNavigationOf(context);
    if (accessible == _accessible) return;
    _accessible = accessible;
    _controls = true;
    _hideSoon();
  }

  @override
  void dispose() {
    _opening++;
    _hide?.cancel();
    _zoom.dispose();
    _letGo();
    unawaited(PlayingScreen.stayOn(false));
    if (_full || !PlayingScreen.canChoose) unawaited(PlayingScreen.full(false));
    super.dispose();
  }

  Future<void> _readChoice() async {
    try {
      final two = await _choice.readAsString() == '2';
      if (mounted) setState(() => _two = two);
    } on FileSystemException {
      // Nobody chose yet.
    }
  }

  Future<void> _choose(bool two) async {
    setState(() => _two = two);
    _resetZoom();
    try {
      await _choice.writeAsString(two ? '2' : '1');
    } on FileSystemException {
      // It holds until the page is closed.
    }
  }

  void _letGo() {
    _pages?.dispose();
    _pages = null;
    unawaited(_part?.close());
    _part = null;
    _markings = null;
    _noMarkings = false;
  }

  /// Opens the current piece, at its last page when one comes from behind.
  Future<void> _open({bool atEnd = false}) async {
    final opening = ++_opening;
    setState(() {
      _letGo();
      _error = null;
      _page = 0;
    });
    _resetZoom();
    OpenPart? part;
    try {
      part = await widget.model.open(_now.part);
      if (opening != _opening) return await part.close();
      Score score;
      try {
        score = await Score.open(part.file);
      } on Unsealable {
        // What the device has is damaged: once more, from the server.
        await part.close();
        await widget.model.damaged(_now.part);
        if (opening != _opening) return;
        part = await widget.model.open(_now.part);
        score = await Score.open(part.file);
      }
      if (opening != _opening) {
        score.close();
        return await part.close();
      }
      if (score.pages.isEmpty) {
        score.close();
        throw PdfError.unreadable;
      }
      setState(() {
        _part = part;
        _pages = PageStore(score);
        _page = atEnd ? score.pages.length - 1 : 0;
      });
      _hideSoon();
      unawaited(_readMarkings(opening));
    } catch (error) {
      if (part != null && part != _part) await part.close();
      if (opening == _opening && mounted) {
        setState(() {
          _error = error;
          _controls = true;
        });
      }
    }
  }

  /// The music does not wait for what is written on it.
  Future<void> _readMarkings(int opening) async {
    Markings? markings;
    var failed = false;
    try {
      markings = await widget.model.markings(_now.part);
    } on Object {
      failed = true;
    }
    if (opening != _opening || !mounted) return;
    setState(() {
      _markings = markings;
      _noMarkings = failed;
    });
    // So that it is seen that something is missing.
    if (failed) _show();
  }

  void _resetZoom() => _zoom.value = Matrix4.identity();

  bool _fitsTwo(Size room) {
    final pages = _pages?.score.pages;
    if (pages == null || pages.length < 2) return false;
    // Two pages are as large as one would be, or nearly.
    final page = pages.first;
    return (room.width - _gap) / 2 / page.width >= room.height / page.height * 0.8;
  }

  bool get _sideBySide => _count > 1 && _room.width > _room.height && (_two ?? _fitsTwo(_room));

  /// The pages in sight. Side by side they lie as in a booklet that starts on the left: 1 and 2, 3 and 4.
  List<int> get _sight {
    if (_count == 0) return const [];
    if (!_sideBySide) return [_page];
    final left = _page - _page % 2;
    return [left, if (left + 1 < _count) left + 1];
  }

  void _turn(bool forward) {
    if (_pages == null) return;
    final sight = _sight;
    final to = forward ? sight.last + 1 : sight.first - 1;
    if (to >= 0 && to < _count) {
      setState(() => _page = to);
      _resetZoom();
    } else {
      _goTo(_piece + (forward ? 1 : -1), atEnd: !forward);
    }
  }

  void _goTo(int piece, {bool atEnd = false}) {
    if (piece < 0 || piece >= widget.pieces.length) {
      // There is nothing before the first page and after the last.
      return _show();
    }
    _piece = piece;
    unawaited(_open(atEnd: atEnd));
    _show();
  }

  void _show() {
    setState(() => _controls = true);
    _hideSoon();
  }

  /// What is not music goes by itself, unless there is something to read or to decide.
  void _hideSoon() {
    _hide?.cancel();
    if (_accessible) return;
    _hide = Timer(const Duration(seconds: 4), () {
      if (mounted && _pages != null) setState(() => _controls = false);
    });
  }

  void _tap(TapUpDetails tap) {
    final at = tap.localPosition.dx / math.max(1, _room.width);
    if (at < 0.3) return _turn(false);
    if (at > 0.7) return _turn(true);
    if (_controls) {
      _hide?.cancel();
      setState(() => _controls = false);
    } else {
      _show();
    }
  }

  Future<void> _fullScreen(bool on) async {
    setState(() => _full = on);
    await PlayingScreen.full(on);
  }

  void _close() => Navigator.of(context).pop();

  static final _forward = {
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.pageDown,
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.enter,
  };
  static final _back = {
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.pageUp,
    LogicalKeyboardKey.backspace,
  };

  KeyEventResult _key(FocusNode _, KeyEvent event) {
    final keys = HardwareKeyboard.instance;
    if (keys.isMetaPressed || keys.isControlPressed || keys.isAltPressed) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final act = switch (key) {
      _ when _forward.contains(key) => () => _turn(true),
      _ when _back.contains(key) => () => _turn(false),
      LogicalKeyboardKey.home => () => setState(() => _page = 0),
      LogicalKeyboardKey.end => () => setState(() => _page = math.max(0, _count - 1)),
      LogicalKeyboardKey.escape => () => _full ? unawaited(_fullScreen(false)) : _close(),
      LogicalKeyboardKey.keyF when PlayingScreen.canChoose => () => unawaited(_fullScreen(!_full)),
      LogicalKeyboardKey.add || LogicalKeyboardKey.equal || LogicalKeyboardKey.numpadAdd => () => _zoomBy(1.25),
      LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract => () => _zoomBy(0.8),
      LogicalKeyboardKey.digit0 || LogicalKeyboardKey.numpad0 => () => setState(_resetZoom),
      _ => null,
    };
    if (act == null) return KeyEventResult.ignored;
    // A pedal that is held down turns one page, not all of them.
    if (event is KeyDownEvent) act();
    return KeyEventResult.handled;
  }

  void _zoomBy(double factor) {
    final scale = (_scale * factor).clamp(1.0, 5.0);
    if (scale == 1) return setState(_resetZoom);
    final by = scale / _scale;
    final middle = _room.center(Offset.zero);
    final before = _zoom.value.getTranslation();
    double moved(double at, double middle, double room) =>
        (middle - (middle - at) * by).clamp(room * (1 - scale), 0.0).toDouble();
    setState(
      () => _zoom.value = Matrix4.identity()
        ..translateByDouble(moved(before.x, middle.dx, _room.width), moved(before.y, middle.dy, _room.height), 0, 1)
        ..scaleByDouble(scale, scale, 1, 1),
    );
  }

  void _interactionEnd(ScaleEndDetails _) {
    final swipe = _swipe;
    if (_scale > 1.01) {
      // Sharp again at the new size.
      setState(() {});
    } else if (!_pinched && _fingers > 0 && swipe.dx.abs() > 50 && swipe.dx.abs() > swipe.dy.abs() * 1.5) {
      _turn(swipe.dx < 0);
    }
  }

  /// How large a page is on the screen.
  Size _size(int page, Size room, bool two) {
    final size = _pages!.score.pages[page];
    final width = two ? (room.width - _gap) / 2 : room.width;
    final scale = math.min(width / size.width, room.height / size.height);
    return size * scale;
  }

  void _want(Size room, double pixels) {
    final two = _sideBySide;
    final sight = _sight;
    int wide(int page, double scale) =>
        math.max(1, math.min(_widest, (_size(page, room, two).width * pixels * scale).round()));
    // While somebody zooms, the picture there is stretched; it is drawn anew when they let go.
    final scale = _scale;
    final step = two ? 2 : 1;
    _pages!.want([
      for (final page in sight) (page, wide(page, scale)),
      for (var i = 1; i <= step; i++)
        if (sight.last + i < _count) (sight.last + i, wide(sight.last + i, 1)),
      for (var i = 1; i <= step; i++)
        if (sight.first - i >= 0) (sight.first - i, wide(sight.first - i, 1)),
    ]);
  }

  @override
  Widget build(BuildContext context) => Focus(
    autofocus: true,
    onKeyEvent: _key,
    child: ColoredBox(
      color: _background,
      child: Stack(
        fit: StackFit.expand,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              _room = constraints.biggest;
              return _music(context);
            },
          ),
          if (_controls) ..._bars(context),
        ],
      ),
    ),
  );

  Widget _music(BuildContext context) {
    final t = Texts.of(context);
    final pages = _pages;
    if (_error case final error?) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: KCard(
            margin: const EdgeInsets.all(24),
            child: Notice(
              partText(t, error),
              key: const ValueKey('part-error'),
              bad: true,
              action: KButton(label: t.tryAgain, onPressed: () => unawaited(_open())),
            ),
          ),
        ),
      );
    }
    if (pages == null) return const KLoading();
    final room = _room;
    final pixels = MediaQuery.devicePixelRatioOf(context);
    // After the frame: a picture that is let go of may still be on the screen until then.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && pages == _pages && _fingers == 0) _want(room, pixels);
    });
    final sight = _sight;
    return GestureDetector(
      key: const ValueKey('music'),
      behavior: HitTestBehavior.opaque,
      onTapUp: _tap,
      // A screen reader's tap has no place: it would count as one at the left and turn back. What it can do is on the sheets.
      excludeFromSemantics: true,
      child: InteractiveViewer(
        transformationController: _zoom,
        maxScale: 5,
        minScale: 1,
        onInteractionStart: (details) {
          _swipe = Offset.zero;
          _pinched = false;
          _fingers = details.pointerCount;
        },
        onInteractionUpdate: (details) {
          _swipe += details.focalPointDelta;
          _pinched = _pinched || (details.scale - 1).abs() > 0.05;
          _fingers = math.max(_fingers, details.pointerCount);
        },
        onInteractionEnd: (details) {
          _interactionEnd(details);
          _fingers = 0;
          if (_scale > 1.01) setState(() {});
        },
        child: ListenableBuilder(
          listenable: pages,
          builder: (context, _) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final (i, page) in sight.indexed) ...[
                if (i > 0) const SizedBox(width: _gap),
                SizedBox.fromSize(size: _size(page, room, _sideBySide), child: _sheet(t, pages, page)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheet(Texts t, PageStore pages, int page) {
    final picture = pages.picture(page);
    return Semantics(
      container: true,
      image: true,
      label: '${_now.title}, ${_now.part.label}',
      value: t.pageOf(page + 1, _count),
      // Turning as with any other value: VoiceOver's swipe up and down, TalkBack's volume keys.
      increasedValue: t.nextPage,
      decreasedValue: t.previousPage,
      onIncrease: () => _turn(true),
      onDecrease: () => _turn(false),
      onTap: _show,
      child: ColoredBox(
        color: const Color(0xFFFFFFFF),
        child: picture != null
            ? CustomPaint(
                key: ValueKey('markings-$page'),
                foregroundPainter: switch (_markings) {
                  final markings? => MarkingsPainter(markings.on(page, leaders: _leaders)),
                  null => null,
                },
                child: RawImage(
                  key: ValueKey('page-$page'),
                  image: picture.image,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.medium,
                ),
              )
            : pages.error(page) != null
            ? Center(
                child: Notice(
                  t.partUnreadable,
                  bad: true,
                  action: KButton(label: t.tryAgain, onPressed: () => pages.again(page)),
                ),
              )
            : const KLoading(),
      ),
    );
  }

  List<Widget> _bars(BuildContext context) {
    final t = Texts.of(context);
    final k = context.k;
    final large = largeText(context);
    final about = [?_now.by, _now.part.label].join(' · ');
    final sight = _sight;
    final many = widget.pieces.length > 1;
    final wide = _room.width > _room.height && _count > 1;
    final views = [
      if (wide)
        KButton(
          key: const ValueKey('two-pages'),
          label: _sideBySide ? t.onePage : t.twoPages,
          tone: KTone.quiet,
          onPressed: () => unawaited(_choose(!_sideBySide)),
        ),
      if (PlayingScreen.canChoose)
        KButton(
          key: const ValueKey('full-screen'),
          label: _full ? t.leaveFullScreen : t.fullScreen,
          tone: KTone.quiet,
          onPressed: () => unawaited(_fullScreen(!_full)),
        ),
    ];
    return [
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageBar(
              // Two lines of large text do not fit into the bar: the second one goes below it then.
              content: large
                  ? BarTitle(_now.title)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _now.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KText.heading(k).copyWith(fontSize: 16),
                        ),
                        Text(about, maxLines: 1, overflow: TextOverflow.ellipsis, style: KText.small(k)),
                      ],
                    ),
              actions: [
                if (_markings?.byLeaders ?? false)
                  IconAction(
                    key: const ValueKey('leaders'),
                    icon: KIcons.pencil,
                    name: _leaders ? t.hideLeaders : t.showLeaders,
                    active: _leaders,
                    onPressed: () => setState(() => _leaders = !_leaders),
                  ),
                if (!large) ...views,
              ],
            ),
            if (_pages case final pages?)
              ListenableBuilder(
                listenable: pages,
                builder: (context, _) {
                  final notes = [
                    if (_part?.old ?? false) t.oldVersion,
                    if (sight.any(pages.incomplete)) t.incomplete,
                    if (_noMarkings) t.noMarkings,
                    if (_markings?.old ?? false) t.oldMarkings,
                  ];
                  if (large) notes.insert(0, '$about.');
                  if (notes.isEmpty) return const SizedBox.shrink();
                  return Container(
                    color: k.panel,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(notes.join(' '), key: const ValueKey('part-note'), style: KText.small(k)),
                        if (large && views.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(spacing: 8, runSpacing: 8, children: views),
                        ],
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
      if (_count > 0 || many)
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            decoration: BoxDecoration(
              color: k.panel,
              border: Border(top: BorderSide(color: k.line)),
            ),
            padding: EdgeInsets.fromLTRB(10, 8, 10, 8 + MediaQuery.paddingOf(context).bottom),
            child: apart(
              Row(
                children: [
                  if (many)
                    IconAction(
                      key: const ValueKey('previous-piece'),
                      icon: KIcons.arrowLeft,
                      name: t.previousPiece,
                      onPressed: _piece > 0 ? () => _goTo(_piece - 1) : null,
                    ),
                  IconAction(
                    key: const ValueKey('previous-page'),
                    icon: KIcons.chevronLeft,
                    name: t.previousPage,
                    onPressed: _pages == null ? null : () => _turn(false),
                  ),
                  Expanded(
                    child: Text(
                      sight.isEmpty
                          ? ''
                          : sight.length == 1
                          ? t.pageOf(sight.first + 1, _count)
                          : t.pagesOf(sight.first + 1, sight.last + 1, _count),
                      key: const ValueKey('page-number'),
                      textAlign: TextAlign.center,
                      style: KText.small(k),
                    ),
                  ),
                  IconAction(
                    key: const ValueKey('next-page'),
                    icon: KIcons.chevronRight,
                    name: t.nextPage,
                    onPressed: _pages == null ? null : () => _turn(true),
                  ),
                  if (many)
                    IconAction(
                      key: const ValueKey('next-piece'),
                      icon: KIcons.forward,
                      name: t.nextPiece,
                      onPressed: _piece < widget.pieces.length - 1 ? () => _goTo(_piece + 1) : null,
                    ),
                ],
              ),
            ),
          ),
        ),
    ];
  }
}
