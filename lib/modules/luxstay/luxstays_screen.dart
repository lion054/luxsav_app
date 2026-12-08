import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_feature.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_model.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_screen.dart';
import 'package:luxsav_companion/modules/luxstay/luxstay_widgets.dart';
import 'package:luxsav_companion/widgets/common_button.dart';
import 'package:luxsav_companion/widgets/lux_ui.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// Every LuxStay on one page: search by lodge or by place, narrow to a place
/// with one tap, then open a lodge.
class LuxStaysScreen extends StatefulWidget {
  const LuxStaysScreen({super.key, this.stays});

  /// The lodges to list; every LuxStay when null.
  final List<LuxStay>? stays;

  static void open() => Get.to(() => const LuxStaysScreen());

  @override
  State<LuxStaysScreen> createState() => _LuxStaysScreenState();
}

class _LuxStaysScreenState extends State<LuxStaysScreen> {
  final _search = TextEditingController();
  final _focus = FocusNode();
  late final List<LuxStay> _all = widget.stays ?? LuxStaysFeature.stays;
  String _query = '';
  String? _place;

  @override
  void dispose() {
    _search.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Each place that has a lodge, in the order the lodges are listed.
  List<String> get _placeNames => {for (final s in _all) s.place}.toList();

  List<LuxStay> get _shown => [
    for (final s in _all)
      if ((_place == null || s.place == _place) && s.matches(_query)) s,
  ];

  void _clear() => setState(() {
    _search.clear();
    _query = '';
    _place = null;
  });

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final shown = _shown;
    final filtered = _query.trim().isNotEmpty || _place != null;
    return GestureDetector(
      onTap: _focus.unfocus,
      child: LuxPage(
        title: 'LuxStays',
        subtitle: 'Full board, in one price',
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
        children: [
          _searchField(context),
          const SizedBox(height: 18),
          _places(context),
          const SizedBox(height: 14),
          Text(
            filtered
                ? '${shown.length} of ${_all.length} lodges'
                : '${_all.length} lodges',
            style: TextStyles(context).description().copyWith(fontSize: 13),
          ),
          const SizedBox(height: 12),
          if (shown.isEmpty)
            EmptyState(
              icon: Icons.search_off_outlined,
              title: 'No lodge matches',
              message: _query.trim().isEmpty
                  ? 'Nothing here yet. Try another place.'
                  : 'Nothing for “${_query.trim()}”. Try a lodge’s name, '
                        'or a place such as ${_placeNames.first}.',
              action: SizedBox(
                width: 220,
                child: CommonButton(
                  isOutlined: true,
                  buttonText: 'Show all lodges',
                  onTap: _clear,
                ),
              ),
            )
          else
            for (final s in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: LuxStayCard(
                  stay: s,
                  photoHeight: 210,
                  onTap: () {
                    _focus.unfocus();
                    LuxStayScreen.open(s);
                  },
                ),
              ),
          if (shown.isNotEmpty) ...[
            const SizedBox(height: 6),
            Center(
              child: Text(
                'Every LuxStay is full board: your suite, meals, drinks '
                'and activities in one price.',
                textAlign: TextAlign.center,
                style: TextStyles(context).description().copyWith(
                  fontSize: 12.5,
                  height: 1.4,
                  color: b.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _searchField(BuildContext context) {
    final b = context.brand;
    return AnimatedBuilder(
      animation: _focus,
      builder: (context, _) => Container(
        height: 50,
        padding: const EdgeInsets.only(left: 14, right: 4),
        decoration: BoxDecoration(
          color: b.surface,
          borderRadius: BorderRadius.circular(LuxRadius.control + 6),
          border: Border.all(
            color: _focus.hasFocus ? b.primary : b.hairline,
            width: _focus.hasFocus ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(Icons.search, color: b.textSecondary),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _search,
                focusNode: _focus,
                textInputAction: TextInputAction.search,
                onChanged: (v) => setState(() => _query = v),
                style: TextStyles(context).regular().copyWith(fontSize: 15),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  isCollapsed: true,
                  hintText: 'Search a lodge or a place…',
                  hintStyle: TextStyles(
                    context,
                  ).description().copyWith(fontSize: 15),
                ),
              ),
            ),
            if (_query.isNotEmpty)
              IconButton(
                tooltip: 'Clear search',
                icon: Icon(Icons.close_rounded, color: b.textSecondary),
                onPressed: () => setState(() {
                  _search.clear();
                  _query = '';
                }),
              )
            else
              const SizedBox(width: 10),
          ],
        ),
      ),
    );
  }

  /// Places as a row of round photographs, the way Discover lists what to
  /// browse by: tap one to see only its lodges, tap it again for all.
  Widget _places(BuildContext context) {
    final photo = {
      for (final s in _all.reversed) s.place: s.placePhoto ?? s.photos.first,
    };
    // Runs out to the page's edges, so the row scrolls under the padding.
    return SizedBox(
      height: LuxCarousel.scaled(context, 106, text: 50),
      child: OverflowBox(
        maxWidth: MediaQuery.sizeOf(context).width,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            _PlaceStory(
              label: 'All places',
              selected: _place == null,
              onTap: () => setState(() => _place = null),
            ),
            for (final p in _placeNames)
              _PlaceStory(
                label: p,
                photo: photo[p],
                selected: _place == p,
                onTap: () => setState(() => _place = _place == p ? null : p),
              ),
          ],
        ),
      ),
    );
  }
}

/// A place as a round photograph in a ring, its name underneath. The ring
/// is gold at rest and the brand's own colour, and heavier, when chosen.
class _PlaceStory extends StatelessWidget {
  const _PlaceStory({
    required this.label,
    required this.selected,
    required this.onTap,
    this.photo,
  });

  final String label;
  final String? photo;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: ExcludeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(LuxRadius.card),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox(
            width: 78,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 66,
                  height: 66,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? b.primary : LuxColors.gold,
                      width: selected ? 2.2 : 1,
                    ),
                  ),
                  child: ClipOval(
                    child: photo == null
                        ? ColoredBox(
                            color: selected ? b.primary : b.fill,
                            child: Icon(
                              Icons.public,
                              size: 26,
                              color: selected ? b.onPrimary : b.accentText,
                            ),
                          )
                        : StayPhoto(photo!),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyles(context).regular().copyWith(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    height: 1.2,
                    color: selected ? b.primary : b.text,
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
