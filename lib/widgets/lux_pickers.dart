import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/widgets/common_button.dart';

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Every date picker in the app: a sheet that scrolls through months, with the
/// chosen days filled in and a summary at the top. Replaces Material's dialog
/// pickers so dates look like the rest of LuxSav (and Tanova, inside its scope).
class LuxDatePicker {
  LuxDatePicker._();

  /// One day. Returns null when dismissed.
  static Future<DateTime?> pickDay(
    BuildContext context, {
    required DateTime first,
    required DateTime last,
    DateTime? initial,
    String? title,
  }) => showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.brand.scaffold,
    builder: (_) => _CalendarSheet(
      first: _day(first),
      last: _day(last),
      range: false,
      title: title ?? Loc.alized.choose_day,
      initialStart: initial,
    ),
  );

  /// A first and last day. Returns null when dismissed.
  ///
  /// [minNights] holds the confirm button until the range is long enough,
  /// with [shortNote] saying why. [dayDot] marks each day with a small dot
  /// (a season, say) and [legend] says what the dots mean.
  static Future<DateTimeRange?> pickRange(
    BuildContext context, {
    required DateTime first,
    required DateTime last,
    DateTimeRange? initial,
    String? title,
    int minNights = 0,
    String? shortNote,
    Color? Function(DateTime day)? dayDot,
    List<(Color, String)> legend = const [],
  }) => showModalBottomSheet<DateTimeRange>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.brand.scaffold,
    builder: (_) => _CalendarSheet(
      first: _day(first),
      last: _day(last),
      range: true,
      title: title ?? Loc.alized.choose_dates,
      initialStart: initial?.start,
      initialEnd: initial?.end,
      minNights: minNights,
      shortNote: shortNote,
      dayDot: dayDot,
      legend: legend,
    ),
  );
}

class _CalendarSheet extends StatefulWidget {
  const _CalendarSheet({
    required this.first,
    required this.last,
    required this.range,
    required this.title,
    this.initialStart,
    this.initialEnd,
    this.minNights = 0,
    this.shortNote,
    this.dayDot,
    this.legend = const [],
  });

  final DateTime first;
  final DateTime last;
  final bool range;
  final String title;
  final DateTime? initialStart;
  final DateTime? initialEnd;
  final int minNights;
  final String? shortNote;
  final Color? Function(DateTime day)? dayDot;
  final List<(Color, String)> legend;

  @override
  State<_CalendarSheet> createState() => _CalendarSheetState();
}

class _CalendarSheetState extends State<_CalendarSheet> {
  static const _rowHeight = 46.0;
  static const _monthHeader = 52.0;

  DateTime? _start;
  DateTime? _end;
  late final List<DateTime> _months;
  late final ScrollController _scroll;

  @override
  void initState() {
    super.initState();
    _start = widget.initialStart == null ? null : _day(widget.initialStart!);
    _end = widget.initialEnd == null ? null : _day(widget.initialEnd!);
    if (_start != null && _start!.isBefore(widget.first)) _start = null;

    _months = [];
    var m = DateTime(widget.first.year, widget.first.month);
    while (!m.isAfter(widget.last)) {
      _months.add(m);
      m = DateTime(m.year, m.month + 1);
    }
    final focus = _start ?? widget.first;
    var offset = 0.0;
    for (final month in _months) {
      if (month.year == focus.year && month.month == focus.month) break;
      offset += _monthHeight(month);
    }
    _scroll = ScrollController(initialScrollOffset: offset);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Monday first; the leading blanks before day 1.
  static int _lead(DateTime month) => (month.weekday + 6) % 7;

  static int _rows(DateTime month) {
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    return ((_lead(month) + days) / 7).ceil();
  }

  static double _monthHeight(DateTime month) =>
      _monthHeader + _rows(month) * _rowHeight + 8;

  bool _enabled(DateTime d) =>
      !d.isBefore(widget.first) && !d.isAfter(widget.last);

  void _tap(DateTime d) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!widget.range) {
        _start = d;
        return;
      }
      if (_start == null || _end != null) {
        _start = d;
        _end = null;
      } else if (d.isBefore(_start!)) {
        _start = d;
      } else {
        _end = d;
      }
    });
  }

  void _nights(int n) {
    final s = _start;
    if (s == null) return;
    final e = DateTime(s.year, s.month, s.day + n);
    if (e.isAfter(widget.last)) return;
    HapticFeedback.selectionClick();
    setState(() => _end = e);
  }

  /// A range was picked, but it is shorter than the place asks for.
  bool get _tooShort =>
      widget.range &&
      _start != null &&
      _end != null &&
      _end!.difference(_start!).inDays < widget.minNights;

  bool get _ready => widget.range
      ? _start != null && _end != null && !_tooShort
      : _start != null;

  void _confirm() {
    if (!_ready) return;
    Navigator.pop<Object>(
      context,
      widget.range ? DateTimeRange(start: _start!, end: _end!) : _start!,
    );
  }

  String get _summary {
    final s = _start;
    if (s == null) {
      return widget.range ? Loc.alized.pick_start_day : Loc.alized.choose_day;
    }
    if (!widget.range) return DateFormat('EEEE d MMMM yyyy').format(s);
    final e = _end;
    if (e == null) return Loc.alized.pick_end_day;
    final nights = e.difference(s).inDays;
    if (_tooShort && widget.shortNote != null) return widget.shortNote!;
    return '${Loc.alized.n_days(nights + 1)} · ${Loc.alized.n_nights(nights)}';
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    final fmt = DateFormat('EEE d MMM');
    final mediaBottom = MediaQuery.paddingOf(context).bottom;

    Widget endpoint(String label, DateTime? d, {required bool active}) =>
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: b.surface,
              borderRadius: BorderRadius.circular(LuxRadius.card - 4),
              border: Border.all(
                color: active ? b.primary : b.hairline,
                width: active ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: styles.description().copyWith(
                    fontSize: 10.5,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w600,
                    color: b.accentText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  d == null ? '–' : fmt.format(d),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: styles.heading(fontSize: 22),
                ),
              ],
            ),
          ),
        );

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.94,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.title, style: styles.heading(fontSize: 28)),
                const SizedBox(height: 4),
                Text(
                  _summary,
                  style: styles.description().copyWith(
                    fontSize: 14,
                    color: _tooShort ? b.error : null,
                  ),
                ),
                const SizedBox(height: 14),
                if (widget.range)
                  Row(
                    children: [
                      endpoint(
                        Loc.alized.from_label,
                        _start,
                        active: _start == null || _end != null,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(
                          Icons.arrow_forward,
                          size: 18,
                          color: b.textSecondary,
                        ),
                      ),
                      endpoint(
                        Loc.alized.to_label,
                        _end,
                        active: _start != null && _end == null,
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      endpoint(Loc.alized.dates_label, _start, active: true),
                    ],
                  ),
                if (widget.range) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final n in const [2, 3, 5, 7, 10, 14])
                          if (n >= widget.minNights)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: _NightsChip(
                                label: Loc.alized.n_nights(n),
                                selected:
                                    _start != null &&
                                    _end != null &&
                                    _end!.difference(_start!).inDays == n,
                                onTap: _start == null ? null : () => _nights(n),
                              ),
                            ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (widget.legend.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
              child: Wrap(
                spacing: 14,
                runSpacing: 4,
                children: [
                  for (final (colour, label) in widget.legend)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: colour,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: styles.description().copyWith(fontSize: 12.5),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          const _WeekdayRow(),
          Divider(height: 1, color: b.hairline),
          Flexible(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _months.length,
              itemBuilder: (_, i) => _month(context, _months[i]),
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(24, 12, 24, 12 + mediaBottom),
            decoration: BoxDecoration(
              color: b.scaffold,
              border: Border(top: BorderSide(color: b.hairline)),
            ),
            child: Opacity(
              opacity: _ready ? 1 : 0.45,
              child: CommonButton(
                buttonText: widget.range
                    ? Loc.alized.confirm_dates
                    : Loc.alized.confirm_day,
                isClickable: _ready,
                onTap: _confirm,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _month(BuildContext context, DateTime month) {
    final b = context.brand;
    final styles = TextStyles(context);
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final lead = _lead(month);
    final rows = _rows(month);
    return SizedBox(
      height: _monthHeight(month),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: _monthHeader,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 8, bottom: 8),
                child: Text(
                  DateFormat('MMMM yyyy').format(month),
                  style: styles.heading(fontSize: 22),
                ),
              ),
            ),
          ),
          for (var r = 0; r < rows; r++)
            SizedBox(
              height: _rowHeight,
              child: Row(
                children: [
                  for (var c = 0; c < 7; c++)
                    Expanded(
                      child: () {
                        final n = r * 7 + c - lead + 1;
                        if (n < 1 || n > days) return const SizedBox.shrink();
                        return _cell(
                          context,
                          DateTime(month.year, month.month, n),
                          b,
                          styles,
                        );
                      }(),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(
    BuildContext context,
    DateTime d,
    BrandTokens b,
    TextStyles styles,
  ) {
    final enabled = _enabled(d);
    final isStart = _start != null && d == _start;
    final isEnd = _end != null && d == _end;
    final selected = isStart || isEnd;
    final inside =
        widget.range &&
        _start != null &&
        _end != null &&
        d.isAfter(_start!) &&
        d.isBefore(_end!);
    final today = d == _day(DateTime.now());
    final joinsLeft =
        widget.range && _end != null && (isEnd || inside) && _start != _end;
    final joinsRight =
        widget.range && _end != null && (isStart || inside) && _start != _end;
    final band = b.primary.withValues(alpha: 0.12);
    final dot = enabled ? widget.dayDot?.call(d) : null;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: DateFormat('EEEE d MMMM').format(d),
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => _tap(d) : null,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // The band that joins the two ends of a range.
              Positioned.fill(
                child: Row(
                  // Stretch, or the empty boxes shrink to nothing.
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ColoredBox(
                        color: joinsLeft ? band : Colors.transparent,
                      ),
                    ),
                    Expanded(
                      child: ColoredBox(
                        color: joinsRight ? band : Colors.transparent,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? b.primary : Colors.transparent,
                  shape: BoxShape.circle,
                  border: today && !selected
                      ? Border.all(color: b.primary, width: 1.2)
                      : null,
                ),
                child: Text(
                  '${d.day}',
                  style: styles.regular().copyWith(
                    fontSize: 15,
                    fontWeight: selected || today
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: selected
                        ? b.onPrimary
                        : enabled
                        ? b.text
                        : b.textSecondary.withValues(alpha: 0.4),
                    decoration: enabled ? null : TextDecoration.none,
                  ),
                ),
              ),
              if (dot != null)
                Positioned(
                  bottom: 6,
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: selected ? b.onPrimary : dot,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekdayRow extends StatelessWidget {
  const _WeekdayRow();

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    // 2024-01-01 was a Monday.
    final names = [
      for (var i = 0; i < 7; i++)
        DateFormat('E').format(DateTime(2024, 1, 1 + i)).substring(0, 1),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: ExcludeSemantics(
        child: Row(
          children: [
            for (final n in names)
              Expanded(
                child: Center(
                  child: Text(
                    n.toUpperCase(),
                    style: TextStyles(context).description().copyWith(
                      fontSize: 11.5,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w600,
                      color: b.textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NightsChip extends StatelessWidget {
  const _NightsChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? b.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? b.primary : b.hairline),
          ),
          child: Text(
            label,
            style: TextStyles(context).regular().copyWith(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: selected ? b.onPrimary : b.text,
            ),
          ),
        ),
      ),
    );
  }
}

/// A time of day: two wheels (hours, minutes in fives) under a large read-out,
/// with the usual times of day as shortcuts. Returns minutes after midnight.
class LuxTimePicker {
  LuxTimePicker._();

  static Future<int?> show(
    BuildContext context, {
    required int initialMinutes,
    String? title,
  }) => showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.brand.scaffold,
    builder: (_) => _TimeSheet(
      initialMinutes: initialMinutes,
      title: title ?? Loc.alized.choose_time,
      use24: MediaQuery.alwaysUse24HourFormatOf(context),
    ),
  );
}

class _TimeSheet extends StatefulWidget {
  const _TimeSheet({
    required this.initialMinutes,
    required this.title,
    required this.use24,
  });

  final int initialMinutes;
  final String title;
  final bool use24;

  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  late int _h;
  late int _m;
  late final FixedExtentScrollController _hours;
  late final FixedExtentScrollController _mins;

  @override
  void initState() {
    super.initState();
    final total = widget.initialMinutes % (24 * 60);
    _h = total ~/ 60;
    _m = (total % 60 / 5).round() * 5 % 60;
    _hours = FixedExtentScrollController(initialItem: _h);
    _mins = FixedExtentScrollController(initialItem: _m ~/ 5);
  }

  @override
  void dispose() {
    _hours.dispose();
    _mins.dispose();
    super.dispose();
  }

  String _clock(int h, int m) => DateFormat(
    widget.use24 ? 'HH:mm' : 'h:mm a',
  ).format(DateTime(2000, 1, 1, h, m));

  void _jump(int minutes) {
    HapticFeedback.selectionClick();
    setState(() {
      _h = minutes ~/ 60;
      _m = minutes % 60;
    });
    _hours.animateToItem(
      _h,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
    _mins.animateToItem(
      _m ~/ 5,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    final shortcuts = <(String, int)>[
      (Loc.alized.morning_window, 8 * 60),
      (Loc.alized.midday, 12 * 60),
      (Loc.alized.afternoon_window, 14 * 60),
      (Loc.alized.evening, 18 * 60),
    ];

    Widget wheel({
      required FixedExtentScrollController controller,
      required int count,
      required String Function(int) label,
      required ValueChanged<int> onChanged,
    }) => Expanded(
      child: ListWheelScrollView.useDelegate(
        controller: controller,
        itemExtent: 46,
        diameterRatio: 1.7,
        perspective: 0.003,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: (i) {
          HapticFeedback.selectionClick();
          onChanged(i);
        },
        childDelegate: ListWheelChildLoopingListDelegate(
          children: [
            for (var i = 0; i < count; i++)
              Center(
                child: Text(label(i), style: styles.heading(fontSize: 30)),
              ),
          ],
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: styles.heading(fontSize: 28)),
          const SizedBox(height: 4),
          Text(
            _clock(_h, _m),
            style: styles.description().copyWith(fontSize: 14),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 46 * 3.0,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: b.fill,
                    borderRadius: BorderRadius.circular(LuxRadius.card - 4),
                  ),
                ),
                Row(
                  children: [
                    wheel(
                      controller: _hours,
                      count: 24,
                      label: (i) => i.toString().padLeft(2, '0'),
                      onChanged: (i) => setState(() => _h = i),
                    ),
                    Text(':', style: styles.heading(fontSize: 30)),
                    wheel(
                      controller: _mins,
                      count: 12,
                      label: (i) => (i * 5).toString().padLeft(2, '0'),
                      onChanged: (i) => setState(() => _m = i * 5),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, minutes) in shortcuts)
                _NightsChip(
                  label: '$label  ${_clock(minutes ~/ 60, minutes % 60)}',
                  selected: _h * 60 + _m == minutes,
                  onTap: () => _jump(minutes),
                ),
            ],
          ),
          const SizedBox(height: 18),
          CommonButton(
            buttonText: Loc.alized.confirm_time,
            onTap: () => Navigator.pop(context, _h * 60 + _m),
          ),
        ],
      ),
    );
  }
}
