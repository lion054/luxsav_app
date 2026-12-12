import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart';

/// The few facts under a suite's name: who it sleeps, its size, its beds.
List<(IconData, String)> suiteFacts(Suite suite) => [
  (Icons.people_outline, 'Sleeps ${suite.sleeps}'),
  if (suite.size != null) (Icons.square_foot_outlined, suite.size!),
  if (suite.bed != null) (Icons.king_bed_outlined, suite.bed!),
  if (suite.units != null)
    (
      Icons.villa_outlined,
      suite.units == 1 ? 'Only one' : '${suite.units} of these',
    ),
];

/// A suite in the lodge's list: its photograph, then its name, a line about
/// it, its facts and its price on the page's own ground.
class SuiteCard extends StatelessWidget {
  const SuiteCard({super.key, required this.suite, required this.onTap});

  final Suite suite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return Semantics(
      button: true,
      label:
          '${suite.roomName}. Sleeps ${suite.sleeps}. From '
          '${usd(suite.fromRate)} ${basisLabel(suite.basis)}. View suite.',
      child: ExcludeSemantics(
        child: Material(
          color: b.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LuxRadius.card),
            side: BorderSide(color: b.hairline),
          ),
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      StayPhoto(suite.photo),
                      if (suite.privileges.isNotEmpty)
                        const Positioned(
                          left: 12,
                          top: 12,
                          child: GoldTag('With private extras'),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        suite.roomName,
                        style: styles.cardName(fontSize: 25),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        suite.summary,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: styles.description().copyWith(
                          fontSize: 13.5,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _Facts(suiteFacts(suite).take(3).toList()),
                      const SizedBox(height: 12),
                      Divider(height: 1, color: b.divider),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'From ${usd(suite.fromRate)}',
                                  style: styles.price(fontSize: 22),
                                ),
                                Text(
                                  basisLabel(suite.basis),
                                  style: styles.description().copyWith(
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'View suite',
                            style: styles.regular().copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: b.primary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.arrow_forward, size: 16, color: b.primary),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Facts extends StatelessWidget {
  const _Facts(this.facts);

  final List<(IconData, String)> facts;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        for (final (icon, label) in facts)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: b.textSecondary),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyles(
                  context,
                ).description().copyWith(fontSize: 13.5),
              ),
            ],
          ),
      ],
    );
  }
}

/// A suite in full, before it is reserved: its photographs, who it sleeps,
/// everything in it, what it adds to the lodge's rate, and what a night
/// costs in each season. The button at the foot takes it.
class LuxSuiteScreen extends StatefulWidget {
  const LuxSuiteScreen({
    super.key,
    required this.stay,
    required this.suite,
    this.actionLabel = 'Reserve',
    this.price,
    this.priceNote,
  });

  final LuxStay stay;
  final Suite suite;
  final String actionLabel;

  /// What the foot of the page quotes; the suite's "from" rate when null.
  final String? price;
  final String? priceNote;

  /// Opens the suite. Completes with true when the traveller took it.
  static Future<bool?> open(
    LuxStay stay,
    Suite suite, {
    String actionLabel = 'Reserve',
    String? price,
    String? priceNote,
  }) async => Get.to<bool>(
    () => LuxSuiteScreen(
      stay: stay,
      suite: suite,
      actionLabel: actionLabel,
      price: price,
      priceNote: priceNote,
    ),
  );

  @override
  State<LuxSuiteScreen> createState() => _LuxSuiteScreenState();
}

class _LuxSuiteScreenState extends State<LuxSuiteScreen> {
  static const _photoHeight = 300.0;

  final _scroll = ScrollController();

  /// The photographs have scrolled away and the bar shows the suite's name.
  bool _solid = false;

  LuxStay get stay => widget.stay;
  Suite get suite => widget.suite;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final solid = _scroll.offset > _photoHeight - kToolbarHeight - 40;
      if (solid != _solid) setState(() => _solid = solid);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _solid && AppTheme.isLightMode
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: b.scaffold,
        body: CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverAppBar(
              expandedHeight: _photoHeight,
              pinned: true,
              stretch: true,
              backgroundColor: b.scaffold,
              surfaceTintColor: Colors.transparent,
              automaticallyImplyLeading: false,
              centerTitle: false,
              titleSpacing: 4,
              leading: const Padding(
                padding: EdgeInsets.all(8),
                child: PhotoBackButton(),
              ),
              title: AnimatedOpacity(
                opacity: _solid ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: Text(
                  suite.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: styles.heading(fontSize: 22),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                centerTitle: false,
                stretchModes: const [StretchMode.zoomBackground],
                background: StayGallery(photos: suite.gallery),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 36),
              sliver: SliverList.list(
                children: [
                  Eyebrow(stay.name, color: b.accentText),
                  const SizedBox(height: 6),
                  Semantics(
                    header: true,
                    child: Text(
                      suite.name,
                      style: styles.heading(fontSize: 32).copyWith(height: 1.1),
                    ),
                  ),
                  const SizedBox(height: 14),
                  _Facts(suiteFacts(suite)),
                  const SizedBox(height: 18),
                  Text(
                    suite.summary,
                    style: styles.regular().copyWith(fontSize: 15, height: 1.6),
                  ),
                  const SizedBox(height: 28),
                  Text('In this suite', style: styles.heading(fontSize: 24)),
                  const SizedBox(height: 10),
                  for (final f in suite.features) _Tick(f),
                  if (suite.amenities.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _Amenities(suite.amenities),
                  ],
                  if (suite.privileges.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                      decoration: BoxDecoration(
                        color: luxDeep,
                        borderRadius: BorderRadius.circular(LuxRadius.card),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ALSO YOURS IN THIS SUITE',
                            style: TextStyle(
                              color: LuxColors.gold,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.6,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final p in suite.privileges)
                            _Tick(p, onDark: true),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  Text('Rates by season', style: styles.heading(fontSize: 24)),
                  const SizedBox(height: 4),
                  Text(
                    suite.basis == RateBasis.perPerson
                        ? 'Per person sharing, a night. Full board.'
                        : 'For the whole suite, a night. Full board.',
                    style: styles.description().copyWith(fontSize: 13.5),
                  ),
                  const SizedBox(height: 12),
                  _RateTable(stay: stay, suite: suite),
                  const SizedBox(height: 28),
                  Text(
                    'Included with every suite',
                    style: styles.heading(fontSize: 24),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final i in stay.included)
                        Tooltip(
                          message: i.title,
                          child: InclusionBadge(i.icon, size: 44),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        foregroundColor: b.primary,
                      ),
                      onPressed: () => showInclusionsSheet(context, stay),
                      child: const Text('What full board covers'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: StayBottomBar(
          title: widget.price ?? 'From ${usd(suite.fromRate)}',
          sub: widget.priceNote ?? basisLabel(suite.basis),
          label: widget.actionLabel,
          onTap: () => Navigator.of(context).pop(true),
        ),
      ),
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick(this.text, {this.onDark = false});
  final String text;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              Icons.check,
              size: 17,
              color: onDark ? LuxColors.gold : b.accentText,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyles(context).regular().copyWith(
                fontSize: 14.5,
                color: onDark ? Colors.white : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Everything else in the suite, group by group, two groups to a row.
class _Amenities extends StatelessWidget {
  const _Amenities(this.groups);

  final List<(String, List<String>)> groups;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 2),
      decoration: BoxDecoration(
        color: b.fill,
        borderRadius: BorderRadius.circular(LuxRadius.card),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          const gap = 16.0;
          final w = (box.maxWidth - gap) / 2;
          return Wrap(
            spacing: gap,
            children: [
              for (final (title, items) in groups)
                SizedBox(
                  width: w,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title.toUpperCase(),
                          style: TextStyle(
                            color: b.accentText,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        for (final item in items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 3),
                            child: Text(
                              item,
                              style: styles.regular().copyWith(
                                fontSize: 13.5,
                                height: 1.35,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// The suite's rate in each season, as the lodge's sheet lists it.
class _RateTable extends StatelessWidget {
  const _RateTable({required this.stay, required this.suite});
  final LuxStay stay;
  final Suite suite;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    final seasons = [
      for (final s in stay.seasons)
        if (suite.rates[s.id] != null) s,
    ];
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: b.hairline),
        borderRadius: BorderRadius.circular(LuxRadius.card),
      ),
      child: Column(
        children: [
          for (final (i, s) in seasons.indexed) ...[
            if (i > 0) Divider(height: 1, color: b.divider),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: seasonColor(s),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${s.name} season',
                          style: styles.regular().copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (s.green)
                          Text(
                            'Stay-longer offers apply',
                            style: styles.description().copyWith(
                              fontSize: 12.5,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    usd(suite.rates[s.id]!),
                    style: styles.price(fontSize: 21),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
