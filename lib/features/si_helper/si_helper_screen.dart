import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../design_system/ds.dart';
import 'si_context.dart';
import 'si_engine.dart';
import 'si_example_card.dart';
import '../../core/config/edition.dart';

/// SI study helper: answers questions like "What should I work on tonight?"
/// from the student's own assignments, grades and calendar, using an open
/// model that runs entirely on this device.
class SiHelperScreen extends ConsumerStatefulWidget {
  const SiHelperScreen({super.key});

  @override
  ConsumerState<SiHelperScreen> createState() => _SiHelperScreenState();
}

class _Turn {
  _Turn(this.question);
  final String question;
  String answer = '';

  /// Pointer to real people, shown above the answer (and even if it fails).
  String? careNote;

  /// The whole reply is [SiContext.crisisNote]; the model was not asked.
  bool crisis = false;
  bool done = false;
  String? error;
}

class _SiHelperScreenState extends ConsumerState<SiHelperScreen> {
  static const _suggestions = [
    'What should I work on tonight?',
    'Which class needs the most attention?',
    'Make me a plan for this week.',
  ];

  final _engine = const SiEngine();
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _turns = <_Turn>[];

  bool _loading = false;
  double _progress = 0;
  String? _loadError;
  bool _busy = false;
  bool _showData = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _turnOn() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      await _engine.load((p) {
        if (mounted) {
          setState(() {
            _progress = p.fraction;
          });
        }
      });
    } catch (e) {
      _loadError = siLoadErrorMessage(e);
    }
    if (mounted) setState(() => _loading = false);
  }

  SiContext _context() => SiContext.build(
        assignments: ref.read(assignmentsProvider).value ?? const [],
        grades: ref.read(gradesProvider).value ?? const [],
        classes: ref.read(classPeriodsProvider).value ?? const [],
        events: ref.read(eventsProvider).value ?? const [],
      );

  Future<void> _ask(String question) async {
    final q = question.trim();
    if (q.isEmpty || _busy) return;
    _input.clear();
    final turn = _Turn(q);
    // Safety first: decided by code before the model or any homework line.
    if (SiContext.isCrisis(q)) {
      setState(() => _turns.add(turn
        ..crisis = true
        ..careNote = SiContext.crisisNote
        ..done = true));
      _scrollToEnd();
      return;
    }
    if (SiContext.needsCareNote(q)) turn.careNote = SiContext.careNote;
    setState(() {
      _busy = true;
      _turns.add(turn);
    });
    final ctx = _context();
    // Diamond build: code writes step 1 of a plan, so it always matches "Start here".
    final stepOne = Edition.diamond ? ctx.stepOneFor(q) : null;
    final user = "Student's data:\n${ctx.text}\n\n"
        "${stepOne != null ? '${ctx.stepOneNote()}\n\n' : ''}Question: $q";
    // Facts with one right answer come from code, not the model.
    final lead = stepOne != null ? null : ctx.leadFor(q);
    if (lead != null) turn.answer = '$lead\n';
    if (stepOne != null) turn.answer = stepOne;
    var model = '';
    try {
      await for (final piece in _engine.ask(SiContext.systemPrompt, user)) {
        if (!mounted) return;
        model += piece;
        setState(() => turn.answer = stepOne != null
            ? SiContext.mergePlan(stepOne, model, ctx.startTitle)
            : turn.answer + piece);
        _scrollToEnd();
      }
    } catch (e) {
      turn.error = 'Something went wrong. Please try again.';
    }
    if (mounted) {
      setState(() {
        turn.done = true;
        _busy = false;
      });
      _scrollToEnd();
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: Motion.normal, curve: Motion.curve);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Keep the data streams alive while the screen is open.
    ref.watch(assignmentsProvider);
    ref.watch(gradesProvider);
    ref.watch(classPeriodsProvider);
    ref.watch(eventsProvider);

    final ready = _engine.isLoaded;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        title: Text('${Edition.ai} study helper', style: AppType.title.copyWith(color: c.textPrimary)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Layout.readableWidth),
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.all(Space.md),
                    children: [
                      _privacyBanner(c),
                      Space.vMd,
                      _dataCard(c),
                      Space.vLg,
                      if (!_engine.isSupported) ...[
                        _unsupported(c),
                        Space.vMd,
                        const SiExampleCard(),
                      ] else if (!ready) ...[
                        _turnOnCard(c),
                        Space.vMd,
                        const SiExampleCard(),
                      ] else ...[
                        if (_turns.isEmpty) ...[
                          Text('Try asking', style: AppType.label.copyWith(color: c.textTertiary)),
                          Space.vSm,
                          Wrap(
                            spacing: Space.sm,
                            runSpacing: Space.sm,
                            children: [
                              for (final s in _suggestions)
                                AppChip(label: s, onTap: _busy ? null : () => _ask(s)),
                            ],
                          ),
                        ],
                        for (final t in _turns) ..._turnWidgets(c, t),
                      ],
                    ],
                  ),
                ),
                if (ready && _engine.isSupported) _composer(c),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _privacyBanner(AppColors c) {
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: c.accentSubtle,
        borderRadius: Radii.card,
      ),
      child: Row(
        children: [
          Icon(Icons.lock_outline, color: c.accent),
          Space.hMd,
          Expanded(
            child: Text(
              'The ${Edition.ai} runs on this device. Your grades and questions are never sent to an ${Edition.ai} service.',
              style: AppType.body.copyWith(color: c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dataCard(AppColors c) {
    final ctx = _context();
    return AppCard(
      onTap: () => setState(() => _showData = !_showData),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.visibility_outlined, color: c.textSecondary, size: 20),
              Space.hSm,
              Expanded(
                child: Text(
                  'What the helper sees: ${ctx.assignmentCount} assignments, '
                  '${ctx.gradeCount} grades',
                  style: AppType.label.copyWith(color: c.textSecondary, fontSize: 14),
                ),
              ),
              Icon(_showData ? Icons.expand_less : Icons.expand_more, color: c.textTertiary),
            ],
          ),
          if (_showData) ...[
            Space.vSm,
            SelectableText(
              ctx.text,
              style: AppType.body.copyWith(
                color: c.textSecondary,
                fontFamily: 'monospace',
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _unsupported(AppColors c) {
    return EmptyState(
      icon: Icons.computer_outlined,
      title: 'Open this on a computer',
      message: 'The study helper needs a browser with WebGPU, '
          'like Chrome or Edge on a laptop.',
    );
  }

  Widget _turnOnCard(AppColors c) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Plan your study time with ${Edition.ai}',
              style: AppType.subtitle.copyWith(color: c.textPrimary)),
          Space.vSm,
          Text(
            'Ask what to do first, and the helper answers from your own due dates and '
            'grades. The first start downloads a small open model (about 2 GB) '
            'that stays on this computer.',
            style: AppType.body.copyWith(color: c.textSecondary),
          ),
          Space.vMd,
          if (_loading) ...[
            AppProgressBar(value: _progress.clamp(0, 1).toDouble()),
            Space.vSm,
            Text(
              _progress >= 1 ? 'Starting…' : 'Getting ready… ${(_progress * 100).round()}%',
              style: AppType.label.copyWith(color: c.textTertiary, fontSize: 13),
            ),
          ] else
            AppButton(
              label: 'Turn on study helper',
              icon: Icons.auto_awesome_outlined,
              onPressed: _turnOn,
            ),
          if (_loadError != null) ...[
            Space.vSm,
            Text(_loadError!, style: AppType.body.copyWith(color: c.danger)),
          ],
        ],
      ),
    );
  }

  List<Widget> _turnWidgets(AppColors c, _Turn t) {
    final answer = t.answer.replaceAll('**', '').trim();
    return [
      Space.vMd,
      Align(
        alignment: Alignment.centerRight,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
          decoration: BoxDecoration(color: c.accent, borderRadius: Radii.card),
          child: Text(t.question, style: AppType.body.copyWith(color: c.onAccent)),
        ),
      ),
      Space.vSm,
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome_outlined, color: c.accent, size: 18),
                Space.hSm,
                Text('Study helper', style: AppType.label.copyWith(color: c.accent, fontSize: 14)),
              ],
            ),
            Space.vSm,
            if (t.careNote != null) ...[
              Text(t.careNote!,
                  style: AppType.body.copyWith(
                      color: c.textPrimary, height: 1.45, fontWeight: FontWeight.w600)),
              if (!t.crisis) Space.vMd,
            ],
            if (t.crisis)
              const SizedBox.shrink()
            else if (t.error != null)
              Text(t.error!, style: AppType.body.copyWith(color: c.danger))
            else if (answer.isEmpty)
              Text('Thinking…', style: AppType.body.copyWith(color: c.textTertiary))
            else
              Text(answer, style: AppType.body.copyWith(color: c.textPrimary, height: 1.45)),
            if (t.done && t.error == null && !t.crisis) ...[
              Space.vSm,
              Text(
                '${Edition.ai} can make mistakes. Check due dates in Canvas.',
                style: AppType.label.copyWith(color: c.textTertiary, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    ];
  }

  Widget _composer(AppColors c) {
    return Container(
      padding: const EdgeInsets.fromLTRB(Space.md, Space.sm, Space.md, Space.md),
      decoration: BoxDecoration(
        color: c.background,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              enabled: !_busy,
              textInputAction: TextInputAction.send,
              onSubmitted: _ask,
              decoration: const InputDecoration(
                hintText: 'Ask about your homework and grades',
              ),
            ),
          ),
          Space.hSm,
          IconButton.filled(
            onPressed: _busy ? null : () => _ask(_input.text),
            icon: const Icon(Icons.arrow_upward),
            tooltip: 'Ask',
          ),
        ],
      ),
    );
  }
}
