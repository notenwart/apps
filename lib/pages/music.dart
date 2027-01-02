// SPDX-License-Identifier: MIT
import 'dart:async';

import 'package:kernoid_shell/widgets/states.dart' show EmptyView;
import 'package:kernoid_ui/ui.dart';

import '../api/api.g.dart';
import '../app/model.dart';
import '../app/pieces.dart';
import '../app/words.dart';
import '../l10n/texts.dart';
import 'account.dart';
import 'bar.dart';
import 'manage.dart';
import 'notice.dart';
import 'part_row.dart';
import 'player.dart';
import 'programme.dart';
import 'sign_in.dart';

/// One's ensembles with their programmes and works: what the server shows this person, or what the device has of it.
class MusicPage extends StatefulWidget {
  const MusicPage({super.key, required this.model});

  final AppModel model;

  @override
  State<MusicPage> createState() => _MusicPageState();
}

class _MusicPageState extends State<MusicPage> {
  final _search = TextEditingController();
  final _earlier = <String>{};

  AppModel get _model => widget.model;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _push(WidgetBuilder page) => unawaited(Navigator.of(context).push(KPageRoute<void>(builder: page)));

  void _play(List<MyWork> works, int at, MyPart part) {
    final (pieces, place) = piecesFrom(works, at: at, part: part);
    _push((_) => PlayerPage(model: _model, pieces: pieces, start: place));
  }

  @override
  Widget build(BuildContext context) {
    final t = Texts.of(context);
    return KScaffold(
      topBar: PageBar(
        content: Row(
          children: [
            const BrandMarkSmall(),
            const SizedBox(width: 10),
            Expanded(child: BarTitle(_model.library ?? t.appTitle)),
          ],
        ),
        actions: [
          IconAction(
            key: const ValueKey('refresh'),
            icon: KIcons.refreshCw,
            name: t.refresh,
            onPressed: () => unawaited(_model.refresh()),
          ),
          IconAction(
            key: const ValueKey('account'),
            icon: KIcons.circleUser,
            name: t.account,
            onPressed: () => _push((_) => AccountPage(model: _model)),
          ),
        ],
      ),
      body: _body(context, t),
    );
  }

  Widget _body(BuildContext context, Texts t) {
    final music = _model.music;
    final offline = _model.offline;
    if (music == null && offline == null) return const KLoading();
    final login = _model.login;
    final local = _model.isLocal;
    final endsSoon = login != null && !local && login.expiresAt.difference(DateTime.now()) < const Duration(days: 7);
    final search = _search.text.trim();
    final rows = <Widget>[
      if (offline != null)
        Notice(
          music == null || music.isEmpty || _model.asOf == null
              ? t.offlineNothing(troubleText(t, offline.trouble))
              : t.offlineSince(troubleText(t, offline.trouble), momentText(context, _model.asOf!)),
          key: const ValueKey('offline'),
        ),
      if (endsSoon)
        Notice(
          t.sessionEndsSoon(dayText(context, login.expiresAt)),
          action: KButton(
            label: t.signInAgain,
            onPressed: () => _push((_) => SignInPage(model: _model)),
          ),
        ),
      if (local)
        Align(
          alignment: Alignment.centerLeft,
          child: ManageButton(model: _model),
        ),
      if (_model.noRoom) Notice(t.noRoom, bad: true),
      if (_model.fetching case (final done, final all))
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.fetching(done + 1, all), style: KText.small(context.k)),
            const SizedBox(height: 6),
            KProgressBar(value: done / all),
          ],
        ),
      if (_model.outside)
        EmptyView(local ? t.noMusicYet : t.outside, icon: local ? KIcons.fileText : KIcons.users)
      else if (music != null && music.isEmpty && offline == null)
        EmptyView(local ? t.noMusicYet : t.noEnsembles, icon: local ? KIcons.fileText : KIcons.users)
      else if (music != null && music.any((one) => one.works.isNotEmpty))
        KTextField(
          key: const ValueKey('search'),
          controller: _search,
          hint: t.search,
          icon: KIcons.search,
          autocorrect: false,
          onChanged: (_) => setState(() {}),
        ),
      if (!_model.outside)
        for (final ensemble in music ?? const <MyEnsemble>[]) ?_ensemble(context, t, ensemble, search),
    ];
    if (search.isNotEmpty && !(music ?? const []).any((one) => one.works.any((work) => isFound(work, search)))) {
      rows.add(EmptyView(t.nothingFound, icon: KIcons.searchX));
    }
    return KRefresh(
      onRefresh: _model.refresh,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.paddingOf(context).bottom),
        children: [
          for (final row in rows)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: SizedBox(width: double.infinity, child: row),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget? _ensemble(BuildContext context, Texts t, MyEnsemble mine, String search) {
    final id = mine.ensemble.id;
    final today = DateTime.now();
    final searching = search.isNotEmpty;
    final works = [
      for (final (i, work) in mine.works.indexed)
        if (!searching || isFound(work, search)) (i, work),
    ];
    if (searching && works.isEmpty) return null;
    final over = [
      for (final one in mine.programmes)
        if (isOver(one, today)) one,
    ];
    final coming = [
      for (final one in mine.programmes)
        if (!isOver(one, today)) one,
    ];
    final none = !mine.works.any((work) => work.parts.isNotEmpty);
    return apart(
      KSection(
        title: [?mine.ensemble.symbol, mine.ensemble.name].join(' '),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!searching) ...[
              // On this computer everything is here anyway.
              if (!_model.isLocal)
                KToggleRow(
                  key: ValueKey('keep-$id'),
                  title: Text(t.keepHere),
                  subtitle: Text(t.keepHereHint),
                  value: _model.kept.contains(id),
                  onChanged: (keep) => unawaited(_model.keep(mine, keep)),
                ),
              if (mine.programmes.isNotEmpty) KOverline(t.programmes),
              for (final programme in coming) _programme(context, id, programme),
              if (over.isNotEmpty)
                if (_earlier.contains(id))
                  for (final programme in over) _programme(context, id, programme)
                else
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: KButton(
                        label: t.earlier(over.length),
                        tone: KTone.quiet,
                        onPressed: () => setState(() => _earlier.add(id)),
                      ),
                    ),
                  ),
              KOverline(t.works),
            ],
            if (none)
              Padding(
                padding: const EdgeInsets.all(10),
                child: Text(t.noParts, style: KText.small(context.k)),
              ),
            for (final (i, work) in works)
              for (final part in work.parts)
                PartRow(
                  key: ValueKey('part-${part.id}'),
                  model: _model,
                  work: work,
                  part: part,
                  onTap: () => _play(mine.works, i, part),
                ),
          ],
        ),
      ),
    );
  }

  Widget _programme(BuildContext context, String ensemble, ProgrammeView programme) {
    final text = programmeText(context, programme);
    return Semantics(
      button: true,
      child: KListRow(
        key: ValueKey('programme-${programme.id}'),
        leading: Icon(KIcons.calendar, color: context.k.accentSmall),
        title: Text(programme.name, maxLines: largeText(context) ? 4 : null),
        subtitle: text.isEmpty ? null : Text(text, maxLines: largeText(context) ? 6 : null),
        trailing: const Icon(KIcons.chevronRight),
        divider: true,
        onTap: () => _push((_) => ProgrammePage(model: _model, ensemble: ensemble, programme: programme.id)),
      ),
    );
  }
}

/// The mark alone, for the bar.
class BrandMarkSmall extends StatelessWidget {
  const BrandMarkSmall({super.key});

  @override
  Widget build(BuildContext context) =>
      Image.asset(context.k.dark ? _onDark : _onLight, height: 26, excludeFromSemantics: true);

  static const _onLight = 'assets/brand/notenwart-mark-on-light-256.png';
  static const _onDark = 'assets/brand/notenwart-mark-on-dark-256.png';
}
