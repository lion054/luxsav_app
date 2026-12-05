import 'package:flutter/material.dart';
import 'package:luxsav_companion/services/review_prompt.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/widgets/common_button.dart';

/// "How was it?": stars and a comment, sent with [onSend] (a real review on
/// the portal). Closes with true once it is saved; says why if it is not.
class RateSheet extends StatefulWidget {
  const RateSheet({super.key, required this.onSend, this.title});

  /// Saves the review; throws with a message the traveller can read.
  final Future<void> Function(int stars, String comment) onSend;

  /// What is being rated, e.g. the activity's name.
  final String? title;

  @override
  State<RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends State<RateSheet> {
  int _stars = 0;
  bool _sending = false;
  String? _error;
  final _comment = TextEditingController();

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSend(_stars, _comment.text);
      if (mounted) Navigator.pop(context, true);
      // Happy with their trip: the moment to ask for a store rating.
      if (_stars >= 4 && ReviewPrompt.enabled) {
        Future<void>.delayed(
          const Duration(milliseconds: 900),
          ReviewPrompt.goodMoment,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = e is CustomerApiException ? e.message : '$e';
      });
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        20,
        24,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            Loc.alized.how_was_your_trip,
            style: TextStyles(context).heading(fontSize: 26),
          ),
          if (widget.title != null) ...[
            const SizedBox(height: 4),
            Text(
              widget.title!,
              style: TextStyles(context).description().copyWith(fontSize: 14),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  onPressed: () => setState(() => _stars = i),
                  icon: Icon(
                    i <= _stars ? Icons.star : Icons.star_border,
                    size: 32,
                    color: i <= _stars
                        ? LuxColors.gold
                        : AppTheme.secondaryTextColor,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _comment,
            maxLines: 3,
            style: TextStyles(context).regular().copyWith(fontSize: 15),
            decoration: InputDecoration(
              hintText: Loc.alized.review_hint,
              hintStyle: TextStyles(context).description(),
              filled: true,
              fillColor: AppTheme.isLightMode
                  ? LuxColors.tint
                  : LuxColors.darkSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(LuxRadius.control + 4),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: TextStyle(color: AppTheme.redErrorColor, fontSize: 13.5),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: CommonButton(
              buttonText: _sending
                  ? Loc.alized.payment_checking
                  : Loc.alized.send,
              isClickable: _stars > 0 && !_sending,
              onTap: _stars > 0 && !_sending ? _send : null,
            ),
          ),
        ],
      ),
    );
  }
}
