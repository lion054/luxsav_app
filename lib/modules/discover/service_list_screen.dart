import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';

/// One category — activities, stays, packages or transport — across every
/// LuxSav destination, filterable by destination.
class ServiceListScreen extends StatefulWidget {
  const ServiceListScreen({super.key, required this.category});

  final ServiceCategory category;

  @override
  State<ServiceListScreen> createState() => _ServiceListScreenState();
}

class _ServiceListScreenState extends State<ServiceListScreen> {
  int? _destinationId;

  @override
  Widget build(BuildContext context) {
    final destinations = Catalogue.destinations
        .where((d) => Catalogue.count(d.id, widget.category) > 0)
        .toList();
    final items = Catalogue.services(
      category: widget.category,
      destinationId: _destinationId,
    );

    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackgroundColor,
      appBar: LuxAppBar(
        title: ServiceLabels.category(widget.category),
        subtitle: Loc.alized.n_results(items.length),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 6),
              children: [
                _FilterChip(
                  label: Loc.alized.all_destinations,
                  selected: _destinationId == null,
                  onTap: () => setState(() => _destinationId = null),
                ),
                for (final d in destinations)
                  _FilterChip(
                    label: d.name,
                    selected: _destinationId == d.id,
                    onTap: () => setState(() => _destinationId = d.id),
                  ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    icon: ServiceLabels.icon(widget.category),
                    title: Loc.alized.no_results_title,
                  )
                : widget.category == ServiceCategory.transport
                ? ListView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
                    children: transportSections(context, items),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => ServiceRowCard(item: items[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.control),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryColor : AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(LuxRadius.control),
          border: Border.all(
            color: selected ? AppTheme.primaryColor : AppTheme.cardBorderColor,
          ),
        ),
        child: Text(
          label,
          style: TextStyles(context).regular().copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: selected
                ? AppTheme.onPrimaryColor
                : AppTheme.primaryTextColor,
          ),
        ),
      ),
    ),
  );
}
