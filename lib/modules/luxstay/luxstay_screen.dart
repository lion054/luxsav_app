import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_reserve_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart';

/// A LuxStay: a fully inclusive lodge, shown the way the lodge would want to
/// be seen. A full-height gallery, everything the rate includes, a day in
/// the life, the suites, the experiences, the offers; one gold Reserve.
class LuxStayScreen extends StatefulWidget {
  const LuxStayScreen({super.key, required this.stay});

  final LuxStay stay;

  static void open(LuxStay stay) => Get.to(() => LuxStayScreen(stay: stay));

  @override
  State<LuxStayScreen> createState() => _LuxStayScreenState();
}

class _LuxStayScreenState extends State<LuxStayScreen> {
  final _pages = PageController();
  final _scroll = ScrollController();
  int _photo = 0;
  bool _solid = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final h = MediaQuery.sizeOf(context).height * 0.72;
      final solid = _scroll.offset > h - 120;
      if (solid != _solid) setState(() => _solid = solid);
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _reserve([Suite? suite]) {
    HapticFeedback.mediumImpact();
    Get.to(() => LuxStayReserveScreen(stay: widget.stay, suite: suite));
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.stay;
    final media = MediaQuery.of(context);
    final heroH = media.size.height * 0.72;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _solid ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        extendBodyBehindAppBar: true,
        body: Stack(
          children: [
            CustomScrollView(
              controller: _scroll,
              slivers: [
                SliverToBoxAdapter(child: _hero(s, heroH, media.padding.top)),
                SliverToBoxAdapter(child: _promise(s)),
                SliverToBoxAdapter(child: _included(s)),
                SliverToBoxAdapter(child: _story(s)),
                SliverToBoxAdapter(child: _rhythm(s)),
                SliverToBoxAdapter(child: _suites(s)),
                SliverToBoxAdapter(child: _experiences(s)),
                SliverToBoxAdapter(child: _elevate(s)),
                SliverToBoxAdapter(child: _offers(s)),
                SliverToBoxAdapter(child: _goodToKnow(s)),
                SliverToBoxAdapter(
                  child: SizedBox(height: 120 + media.padding.bottom),
                ),
              ],
            ),
            _topBar(s, media.padding.top),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _bottomBar(s, media.padding.bottom),
            ),
          ],
        ),
      ),
    );
  }

  Widget _topBar(LuxStay s, double top) => AnimatedContainer(
    duration: const Duration(milliseconds: 220),
    padding: EdgeInsets.fromLTRB(16, top + 8, 16, 10),
    decoration: BoxDecoration(
      color: _solid ? Colors.white : Colors.transparent,
      boxShadow: _solid
          ? const [BoxShadow(color: Colors.black12, blurRadius: 10)]
          : null,
    ),
    child: Row(
      children: [
        _RoundButton(
          icon: Icons.arrow_back,
          onTap: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: AnimatedOpacity(
            opacity: _solid ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: Text(
              s.name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyles(context).heading(fontSize: 20),
            ),
          ),
        ),
        _RoundButton(icon: Icons.favorite_border, onTap: () {}),
      ],
    ),
  );

  Widget _hero(LuxStay s, double h, double top) => SizedBox(
    height: h,
    child: Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _pages,
          itemCount: s.photos.length,
          onPageChanged: (i) => setState(() => _photo = i),
          itemBuilder: (_, i) => Image.asset(s.photos[i], fit: BoxFit.cover),
        ),
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x66000000),
                  Colors.transparent,
                  Color(0x33000000),
                  Color(0xE614352A),
                ],
                stops: [0, 0.3, 0.55, 1],
              ),
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 28,
          child: IgnorePointer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const GoldTag('LuxStays · All-inclusive'),
                    if (s.sample) ...[
                      const SizedBox(width: 8),
                      const GoldTag('Preview', filled: true),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  s.name,
                  style: TextStyles(context)
                      .heading(fontSize: 42)
                      .copyWith(color: Colors.white, height: 1.02),
                ),
                const SizedBox(height: 10),
                Text(
                  s.tagline,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Icon(
                      Icons.place_outlined,
                      size: 16,
                      color: LuxColors.gold,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${s.place}, ${s.country}'.toUpperCase(),
                      style: const TextStyle(
                        color: LuxColors.gold,
                        fontSize: 11.5,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    for (var i = 0; i < s.photos.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(left: 5),
                        width: i == _photo ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: i == _photo ? LuxColors.gold : Colors.white54,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  /// The deep-green band under the photo: the price and the promise.
  Widget _promise(LuxStay s) => Container(
    color: luxDeep,
    padding: const EdgeInsets.fromLTRB(24, 6, 24, 30),
    child: Column(
      children: [
        const GoldRule(),
        const SizedBox(height: 18),
        Text(
          'One price. All taken care of.',
          textAlign: TextAlign.center,
          style: TextStyles(
            context,
          ).heading(fontSize: 26).copyWith(color: Colors.white),
        ),
        const SizedBox(height: 10),
        Text(
          'Your suite, every meal, the house cellar, game drives, the river '
          'and the Falls: chosen once, settled once.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, height: 1.5),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            _Stat('From', usd(s.fromPrice), 'per person sharing'),
            _divider(),
            _Stat('Suites', '${s.suites.length}', 'to choose from'),
            _divider(),
            _Stat('Minimum', '${s.minNights} nights', 'stay'),
          ],
        ),
      ],
    ),
  );

  Widget _divider() => Container(width: 0.8, height: 44, color: Colors.white24);

  Widget _included(LuxStay s) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 40, 24, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LuxStayHeading(
          eyebrow: 'Included in your rate',
          title: 'Everything is taken care of',
        ),
        const SizedBox(height: 20),
        LayoutBuilder(
          builder: (_, box) {
            final w = (box.maxWidth - 14) / 2;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final i in s.included)
                  SizedBox(
                    width: w,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        border: Border.all(color: LuxColors.border),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: LuxColors.gold,
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              i.icon,
                              size: 19,
                              color: LuxColors.green,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            i.title,
                            style: TextStyles(context).regular().copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 14.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            i.detail,
                            style: TextStyles(context).description().copyWith(
                              fontSize: 12.5,
                              height: 1.35,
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
      ],
    ),
  );

  Widget _story(LuxStay s) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 36, 24, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LuxStayHeading(
          eyebrow: 'The lodge',
          title: 'Where the river slows',
        ),
        const SizedBox(height: 14),
        Text(
          s.story,
          style: TextStyles(
            context,
          ).regular().copyWith(fontSize: 16, height: 1.7),
        ),
        if (s.offeredBy != null) ...[
          const SizedBox(height: 14),
          Text(
            'Offered by ${s.offeredBy}',
            style: TextStyles(context).description().copyWith(fontSize: 13),
          ),
        ],
      ],
    ),
  );

  Widget _rhythm(LuxStay s) => Container(
    margin: const EdgeInsets.only(top: 40),
    color: luxDeep,
    padding: const EdgeInsets.fromLTRB(24, 36, 24, 30),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LuxStayHeading(
          eyebrow: 'A day at ${s.name.split(' ').first}',
          title: 'The rhythm of the reserve',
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
    padding: const EdgeInsets.only(top: 40),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: LuxStayHeading(
            eyebrow: 'Where you will sleep',
            title: 'The suites',
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: 400,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: s.suites.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (_, i) => _SuiteCard(
              stay: s,
              suite: s.suites[i],
              onChoose: () => _reserve(s.suites[i]),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _experiences(LuxStay s) => Padding(
    padding: const EdgeInsets.only(top: 40),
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
          height: 250,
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

  Widget _elevate(LuxStay s) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 40, 24, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LuxStayHeading(
          eyebrow: 'Should you wish',
          title: 'Elevate your stay',
          subtitle: 'Added at checkout, on top of the inclusive rate.',
        ),
        const SizedBox(height: 14),
        for (final e in s.extras)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Row(
              children: [
                Icon(e.icon, color: LuxColors.green, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    e.title,
                    style: TextStyles(context).regular().copyWith(fontSize: 15),
                  ),
                ),
                Text(
                  '${usd(e.price)} ${unitLabel(e.unit)}',
                  style: TextStyles(context).description().copyWith(
                    fontSize: 13,
                    color: LuxColors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _offers(LuxStay s) => Padding(
    padding: const EdgeInsets.only(top: 40),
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
          height: 150,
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
                borderRadius: BorderRadius.circular(14),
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
                        color: Colors.white70,
                        fontSize: 12.5,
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

  Widget _goodToKnow(LuxStay s) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 40, 24, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LuxStayHeading(eyebrow: 'Before you go', title: 'Good to know'),
        const SizedBox(height: 8),
        for (final (t, d) in s.goodToKnow)
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: EdgeInsets.zero,
              iconColor: LuxColors.green,
              collapsedIconColor: LuxColors.muted,
              title: Text(
                t,
                style: TextStyles(
                  context,
                ).regular().copyWith(fontWeight: FontWeight.w600, fontSize: 15),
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

  Widget _bottomBar(LuxStay s, double bottom) => Container(
    padding: EdgeInsets.fromLTRB(24, 14, 16, 14 + bottom),
    decoration: const BoxDecoration(
      color: luxDeep,
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 16)],
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'From ${usd(s.fromPrice)}',
                style: TextStyles(
                  context,
                ).heading(fontSize: 24).copyWith(color: Colors.white),
              ),
              const Text(
                'per person sharing, a night · all-inclusive',
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
        SizedBox(
          width: 150,
          child: LuxGoldButton(label: 'Reserve', onTap: _reserve),
        ),
      ],
    ),
  );
}

String unitLabel(ExtraUnit u) => switch (u) {
  ExtraUnit.perStay || ExtraUnit.perBooking => '',
  ExtraUnit.perPerson => 'a guest',
  ExtraUnit.perNight => 'a night',
};

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.sub);
  final String label, value, sub;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: LuxColors.gold,
            fontSize: 10,
            letterSpacing: 1.8,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyles(
              context,
            ).heading(fontSize: 22).copyWith(color: Colors.white),
          ),
        ),
        Text(
          sub,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white60, fontSize: 11),
        ),
      ],
    ),
  );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const CircleBorder(),
    elevation: 2,
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Icon(icon, size: 20, color: LuxColors.charcoal),
      ),
    ),
  );
}

class _SuiteCard extends StatelessWidget {
  const _SuiteCard({
    required this.stay,
    required this.suite,
    required this.onChoose,
  });

  final LuxStay stay;
  final Suite suite;
  final VoidCallback onChoose;

  @override
  Widget build(BuildContext context) {
    final from = suite.rates.values.reduce((a, b) => a < b ? a : b);
    return GestureDetector(
      onTap: () => showSuiteSheet(context, stay, suite, onChoose: onChoose),
      child: SizedBox(
        width: 290,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(suite.photo, fit: BoxFit.cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xF014352A)],
                    stops: [0.35, 1],
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 18,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GoldTag(
                      suite.basis == RateBasis.perPerson
                          ? 'From ${usd(from)} per person'
                          : 'From ${usd(from)} per suite',
                    ),
                    const SizedBox(height: 10),
                    Text(
                      suite.name,
                      style: TextStyles(context)
                          .heading(fontSize: 28)
                          .copyWith(color: Colors.white, height: 1.05),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      [
                        'Sleeps ${suite.sleeps}',
                        ?suite.size,
                        if (suite.privileges.isNotEmpty) 'Private vehicle',
                      ].join(' · '),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Row(
                      children: [
                        Text(
                          'VIEW SUITE',
                          style: TextStyle(
                            color: LuxColors.gold,
                            fontSize: 12,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(width: 6),
                        Icon(
                          Icons.arrow_forward,
                          color: LuxColors.gold,
                          size: 16,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExperienceTile extends StatelessWidget {
  const _ExperienceTile(this.e);
  final StayExperience e;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 190,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 150,
            width: 190,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(e.photo, fit: BoxFit.cover),
                const Positioned(left: 10, top: 10, child: GoldTag('Included')),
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
          style: TextStyles(context).description().copyWith(fontSize: 12.5),
        ),
      ],
    ),
  );
}
