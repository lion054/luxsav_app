import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_reserve_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_suite_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart';

/// A LuxStay: a fully inclusive lodge, laid out like any LuxSav listing so
/// it reads at a glance. Photographs on top; then, on the page itself, the
/// name, what the rate includes as badges, the lodge in its own words, the
/// suites, a day there, the experiences, the offers; one Reserve.
class LuxStayScreen extends StatefulWidget {
  const LuxStayScreen({super.key, required this.stay});

  final LuxStay stay;

  static void open(LuxStay stay) => Get.to(() => LuxStayScreen(stay: stay));

  @override
  State<LuxStayScreen> createState() => _LuxStayScreenState();
}

class _LuxStayScreenState extends State<LuxStayScreen> {
  final _scroll = ScrollController();

  /// The photographs have scrolled away and the bar shows the name.
  bool _solid = false;
  double _heroHeight = 380;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final solid = _scroll.offset > _heroHeight - kToolbarHeight - 40;
      if (solid != _solid) setState(() => _solid = solid);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _reserve([Suite? suite]) {
    HapticFeedback.mediumImpact();
    Get.to(() => LuxStayReserveScreen(stay: widget.stay, suite: suite));
  }

  Future<void> _openSuite(Suite suite) async {
    final chosen = await LuxSuiteScreen.open(widget.stay, suite);
    if (chosen == true && mounted) _reserve(suite);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.stay;
    final b = context.brand;
    final media = MediaQuery.of(context);
    _heroHeight = (media.size.height * 0.5).clamp(300.0, 460.0);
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
              expandedHeight: _heroHeight,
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
                  s.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles(context).heading(fontSize: 22),
                ),
              ),
              flexibleSpace: FlexibleSpaceBar(
                centerTitle: false,
                stretchModes: const [StretchMode.zoomBackground],
                background: StayGallery(
                  photos: s.photos,
                  tags: [
                    const GoldTag('LuxStays'),
                    if (s.sample) const GoldTag('Preview', filled: true),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(child: _title(s)),
            SliverToBoxAdapter(child: _promise(s)),
            SliverToBoxAdapter(child: _included(s)),
            SliverToBoxAdapter(child: _story(s)),
            SliverToBoxAdapter(child: _rhythm(s)),
            SliverToBoxAdapter(child: _suites(s)),
            SliverToBoxAdapter(child: _experiences(s)),
            SliverToBoxAdapter(child: _elevate(s)),
            SliverToBoxAdapter(child: _offers(s)),
            SliverToBoxAdapter(child: _goodToKnow(s)),
            const SliverToBoxAdapter(child: SizedBox(height: 36)),
          ],
        ),
        bottomNavigationBar: StayBottomBar(
          title: 'From ${usd(s.fromPrice)}',
          sub: 'per person a night',
          label: 'Reserve',
          onTap: _reserve,
        ),
      ),
    );
  }

  /// Name, place and the few facts that matter, on the page: nothing to
  /// read over a photograph.
  Widget _title(LuxStay s) {
    final b = context.brand;
    final facts = <(IconData, String)>[
      (
        Icons.restaurant_outlined,
        s.hasMealPlans ? 'Room only to full board' : 'Full board',
      ),
      (
        Icons.king_bed_outlined,
        '${s.roomTypes.length} room type${s.roomTypes.length == 1 ? '' : 's'}',
      ),
      (Icons.nights_stay_outlined, 'From ${nightsLabel(s.minNights)}'),
      if (s.offeredBy case final by?)
        (Icons.verified_outlined, 'Offered by $by'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow('${s.style} · ${s.place}, ${s.country}', color: b.accentText),
          const SizedBox(height: 6),
          Semantics(
            header: true,
            child: Text(
              s.name,
              style: TextStyles(
                context,
              ).heading(fontSize: 34).copyWith(height: 1.08),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.tagline,
            style: TextStyles(
              context,
            ).description().copyWith(fontSize: 15, height: 1.45),
          ),
          const SizedBox(height: 14),
          Wrap(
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
          ),
        ],
      ),
    );
  }

  /// The one LuxStays moment on the page: what full board means here.
  Widget _promise(LuxStay s) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        color: luxDeep,
        borderRadius: BorderRadius.circular(LuxRadius.card),
      ),
      child: Column(
        children: [
          const GoldRule(),
          const SizedBox(height: 14),
          Text(
            'One price. All taken care of.',
            textAlign: TextAlign.center,
            style: TextStyles(
              context,
            ).heading(fontSize: 25).copyWith(color: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            s.promise,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.5,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _included(LuxStay s) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 36, 24, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LuxStayHeading(
          eyebrow: 'Included in your rate',
          title: 'Everything is taken care of',
        ),
        const SizedBox(height: 22),
        InclusionGrid(s.included),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: context.brand.primary,
            ),
            onPressed: () => showInclusionsSheet(context, s),
            child: const Text('What each one covers'),
          ),
        ),
      ],
    ),
  );

  Widget _story(LuxStay s) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LuxStayHeading(eyebrow: 'The lodge', title: s.storyTitle),
        const SizedBox(height: 12),
        Text(
          s.story,
          style: TextStyles(
            context,
          ).regular().copyWith(fontSize: 15, height: 1.6),
        ),
      ],
    ),
  );

  Widget _rhythm(LuxStay s) => Container(
    width: double.infinity,
    margin: const EdgeInsets.only(top: 36),
    color: luxDeep,
    padding: const EdgeInsets.fromLTRB(24, 32, 24, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LuxStayHeading(
          eyebrow: 'A day at ${s.name}',
          title: s.rhythmTitle,
          subtitle: 'Every day is yours to shape. This is how most begin.',
          onDark: true,
        ),
        const SizedBox(height: 22),
        for (var i = 0; i < s.dayRhythm.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 54,
                  child: Text(
                    s.dayRhythm[i].$1,
                    style: const TextStyle(
                      color: LuxColors.gold,
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                Column(
                  children: [
                    Container(
                      width: 9,
                      height: 9,
                      margin: const EdgeInsets.only(top: 5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: LuxColors.gold),
                      ),
                    ),
                    if (i < s.dayRhythm.length - 1)
                      Expanded(
                        child: Container(width: 0.8, color: Colors.white24),
                      ),
                  ],
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Text(
                      s.dayRhythm[i].$2,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _suites(LuxStay s) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 36, 24, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LuxStayHeading(
          eyebrow: 'Where you will sleep',
          title: 'The suites',
          subtitle: 'Open one to see everything in it, then reserve it.',
        ),
        const SizedBox(height: 18),
        for (final suite in s.roomTypes)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: SuiteCard(suite: suite, onTap: () => _openSuite(suite)),
          ),
      ],
    ),
  );

  Widget _experiences(LuxStay s) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: LuxStayHeading(
            eyebrow: 'Yours to choose, every day',
            title: 'Experiences, all included',
            subtitle:
                'Pick them when you reserve, or decide each evening with your '
                'guide.',
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 226 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.4),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: s.experiences.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) => _ExperienceTile(s.experiences[i]),
          ),
        ),
      ],
    ),
  );

  Widget _elevate(LuxStay s) {
    final b = context.brand;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 36, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LuxStayHeading(
            eyebrow: 'Should you wish',
            title: 'Elevate your stay',
            subtitle: 'Added when you reserve, on top of the inclusive rate.',
          ),
          const SizedBox(height: 10),
          for (final (i, e) in s.extras.indexed) ...[
            if (i > 0) Divider(height: 1, color: b.divider),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Icon(e.icon, color: b.accentText, size: 21),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      e.title,
                      style: TextStyles(
                        context,
                      ).regular().copyWith(fontSize: 15),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${usd(e.price)} ${unitLabel(e.unit)}'.trim(),
                    style: TextStyles(context).regular().copyWith(
                      fontSize: 13.5,
                      color: b.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _offers(LuxStay s) => Padding(
    padding: const EdgeInsets.only(top: 36),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: LuxStayHeading(
            eyebrow: 'Applied for you',
            title: 'Offers',
            subtitle: 'We add the best one your dates qualify for.',
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 150 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.5),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: s.offers.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) => Container(
              width: 230,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: luxDeep,
                borderRadius: BorderRadius.circular(LuxRadius.card),
                border: Border.all(color: LuxColors.gold, width: 0.8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.auto_awesome,
                    color: LuxColors.gold,
                    size: 18,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    s.offers[i].title,
                    style: TextStyles(
                      context,
                    ).heading(fontSize: 21).copyWith(color: Colors.white),
                  ),
                  const SizedBox(height: 4),
                  Expanded(
                    child: Text(
                      s.offers[i].detail,
                      overflow: TextOverflow.fade,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _goodToKnow(LuxStay s) {
    final b = context.brand;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 36, 24, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LuxStayHeading(eyebrow: 'Before you go', title: 'Good to know'),
          const SizedBox(height: 8),
          for (final (t, d) in s.goodToKnow)
            Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                iconColor: b.primary,
                collapsedIconColor: b.textSecondary,
                title: Text(
                  t,
                  style: TextStyles(context).regular().copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                childrenPadding: const EdgeInsets.only(bottom: 14),
                expandedAlignment: Alignment.centerLeft,
                children: [
                  Text(
                    d,
                    style: TextStyles(
                      context,
                    ).description().copyWith(fontSize: 14, height: 1.5),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

String unitLabel(ExtraUnit u) => switch (u) {
  ExtraUnit.perStay || ExtraUnit.perBooking => '',
  ExtraUnit.perPerson => 'a guest',
  ExtraUnit.perNight => 'a night',
};

class _ExperienceTile extends StatelessWidget {
  const _ExperienceTile(this.e);
  final StayExperience e;

  void _showPreview(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ExperiencePreviewSheet(e),
    );
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => _showPreview(context),
    child: SizedBox(
      width: 190,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(LuxRadius.card - 2),
            child: SizedBox(
              height: 150,
              width: 190,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  StayPhoto(e.photo),
                  const Positioned(
                    left: 10,
                    top: 10,
                    child: GoldTag('Included'),
                  ),
                  Positioned.fill(
                    child: Material(
                      color: Colors.black.withValues(alpha: 0),
                      child: InkWell(
                        onTap: () => _showPreview(context),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            e.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyles(
              context,
            ).regular().copyWith(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          const SizedBox(height: 2),
          Text(
            [
              e.duration,
              if (e.minAge > 0) '${e.minAge}+',
              if (e.oncePerStay) 'Once per stay',
            ].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyles(context).description().copyWith(fontSize: 12.5),
          ),
        ],
      ),
    ),
  );
}

class _ExperiencePreviewSheet extends StatelessWidget {
  const _ExperiencePreviewSheet(this.e);
  final StayExperience e;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;
    return Container(
      decoration: BoxDecoration(
        color: LuxColors.charcoal,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints: BoxConstraints(maxHeight: height * 0.85),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      e.title,
                      style: const TextStyle(
                        color: LuxColors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(Icons.close, color: LuxColors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(LuxRadius.card),
                child: SizedBox(
                  height: 200,
                  width: double.infinity,
                  child: StayPhoto(e.photo),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: LuxColors.gold.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Included',
                          style: TextStyle(
                            color: LuxColors.gold,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        e.duration,
                        style: const TextStyle(
                          color: LuxColors.white,
                          fontSize: 14,
                        ),
                      ),
                      if (e.minAge > 0) ...[
                        const SizedBox(width: 10),
                        Text(
                          'Age ${e.minAge}+',
                          style: const TextStyle(
                            color: LuxColors.muted,
                            fontSize: 14,
                          ),
                        ),
                      ],
                      if (e.oncePerStay) ...[
                        const SizedBox(width: 10),
                        Text(
                          'Once per stay',
                          style: const TextStyle(
                            color: LuxColors.muted,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    e.detail,
                    style: const TextStyle(
                      color: LuxColors.white,
                      fontSize: 15,
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
