import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/data/catalogue.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/modules/discover/discover_widgets.dart';
import 'package:luxsav_companion/modules/discover/service_detail_screen.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:url_launcher/url_launcher.dart';

/// One line of the conversation; a concierge line may carry LuxSav listings
/// it named (shown as cards) and an offer to talk to a person.
class ChatLine {
  const ChatLine(
    this.fromUser,
    this.text, {
    this.ids = const [],
    this.handoff = false,
    this.failed = false,
  });

  final bool fromUser;
  final String text;
  final List<String> ids;
  final bool handoff;

  /// The concierge could not be reached: the line offers to try again.
  final bool failed;
}

/// The concierge conversation: LuxSav's own AI through luxsav.com, told what
/// LuxSav sells at [destinationId] and the traveller's own bookings. It only
/// names real listings, shown as cards that open them; asked for a person, it
/// offers LuxSav's WhatsApp.
///
/// [local] may answer a message on the phone first (the trip assistant's plan
/// edits); returning null sends it to the concierge.
class ConciergeChat extends StatefulWidget {
  const ConciergeChat({
    super.key,
    required this.greeting,
    required this.hint,
    this.destinationId,
    this.trip,
    this.suggestions = const [],
    this.local,
  });

  final String greeting;
  final String hint;
  final int? destinationId;

  /// The plan being looked at, in words, so answers can be about it.
  final String Function()? trip;
  final List<String> suggestions;
  final String? Function(String text)? local;

  static final whatsApp = Uri.parse('https://wa.me/27646917115');

  @override
  State<ConciergeChat> createState() => _ConciergeChatState();
}

class _ConciergeChatState extends State<ConciergeChat> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  late final List<ChatLine> _lines = [ChatLine(false, widget.greeting)];
  bool _thinking = false;

  @override
  void dispose() {
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  });

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _thinking) return;
    _controller.clear();
    setState(() => _lines.add(ChatLine(true, text)));
    _toEnd();

    final here = widget.local?.call(text);
    if (here != null) {
      setState(() => _lines.add(ChatLine(false, here)));
      _toEnd();
      return;
    }
    await _ask();
  }

  Future<void> _ask() async {
    setState(() => _thinking = true);
    try {
      final account = Get.isRegistered<AccountController>()
          ? Get.find<AccountController>()
          : null;
      final r = await CustomerApi.chat(
        [
          for (final l in _lines.skip(1))
            if (!l.failed) (l.fromUser, l.text),
        ],
        destinationId: widget.destinationId,
        trip: widget.trip?.call(),
        lang: Get.locale?.languageCode,
        token: account?.signedIn == true ? account!.token : null,
      );
      if (!mounted) return;
      setState(() {
        _thinking = false;
        _lines.add(ChatLine(false, r.text, ids: r.ids, handoff: r.handoff));
      });
    } on CustomerApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _thinking = false;
        _lines.add(
          ChatLine(
            false,
            e.isOffline ? Loc.alized.chat_offline : e.message,
            failed: true,
          ),
        );
      });
    }
    _toEnd();
  }

  void _retry() {
    setState(() => _lines.removeWhere((l) => l.failed));
    _ask();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: ListView.builder(
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          itemCount: _lines.length + (_thinking ? 1 : 0),
          itemBuilder: (_, i) => i == _lines.length
              ? _Bubble(
                  line: ChatLine(false, Loc.alized.chat_thinking),
                  quiet: true,
                )
              : _Bubble(line: _lines[i], onRetry: _retry),
        ),
      ),
      if (widget.suggestions.isNotEmpty)
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            itemCount: widget.suggestions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => ActionChip(
              label: Text(widget.suggestions[i]),
              onPressed: () => _send(widget.suggestions[i]),
              backgroundColor: context.brand.surface,
              side: BorderSide(color: context.brand.primary),
              labelStyle: TextStyles(
                context,
              ).regular().copyWith(fontSize: 13, color: context.brand.primary),
            ),
          ),
        ),
      Container(
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          10 + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: context.brand.surface,
          border: Border(top: BorderSide(color: context.brand.hairline)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                onSubmitted: (_) => _send(),
                textInputAction: TextInputAction.send,
                style: TextStyles(context).regular(),
                decoration: InputDecoration(
                  hintText: widget.hint,
                  hintStyle: TextStyles(context).description(),
                  filled: true,
                  fillColor: context.brand.fill,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Semantics(
              button: true,
              label: Loc.alized.send,
              child: Material(
                color: context.brand.ink,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _thinking ? null : _send,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Icon(
                      Icons.arrow_upward,
                      color: context.brand.onInk,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.line, this.onRetry, this.quiet = false});

  final ChatLine line;
  final VoidCallback? onRetry;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final me = line.fromUser;
    final listings = [for (final id in line.ids) ?Catalogue.service(id)];
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        child: Column(
          crossAxisAlignment: me
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: me ? context.brand.ink : context.brand.surface,
                borderRadius: BorderRadius.circular(LuxRadius.card),
                border: me ? null : context.brand.hairlineBorder,
              ),
              child: Text(
                line.text,
                style: TextStyles(context).regular().copyWith(
                  fontSize: 15,
                  fontStyle: quiet ? FontStyle.italic : null,
                  color: me ? context.brand.onInk : context.brand.text,
                ),
              ),
            ),
            for (final s in listings)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _ListingCard(item: s),
              ),
            if (line.handoff)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: OutlinedButton.icon(
                  onPressed: () => launchUrl(
                    ConciergeChat.whatsApp,
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.chat_outlined, size: 18),
                  label: Text(Loc.alized.chat_whatsapp),
                ),
              ),
            if (line.failed && onRetry != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(Loc.alized.boot_retry),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A listing the concierge named: its photo, name and price; opens it.
class _ListingCard extends StatelessWidget {
  const _ListingCard({required this.item});

  final ServiceItem item;

  @override
  Widget build(BuildContext context) => Material(
    color: context.brand.surface,
    borderRadius: BorderRadius.circular(LuxRadius.card),
    child: InkWell(
      borderRadius: BorderRadius.circular(LuxRadius.card),
      onTap: () => Get.to(() => ServiceDetailScreen(item: item)),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(LuxRadius.card),
          border: context.brand.hairlineBorder,
        ),
        child: Row(
          children: [
            ServicePhoto.of(item, width: 64, height: 64, radius: 10),
            const SizedBox(width: 12),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyles(context).bold().copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ServiceLabels.price(item),
                    style: TextStyles(context).description().copyWith(
                      fontSize: 13,
                      color: LuxColors.green,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right, color: context.brand.accentText),
          ],
        ),
      ),
    ),
  );
}
