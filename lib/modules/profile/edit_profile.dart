import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/language/app_localizations.dart';
import 'package:luxsav_companion/logic/controllers/account_controller.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';
import 'package:luxsav_companion/services/customer_api.dart';
import 'package:luxsav_companion/widgets/common_button.dart';

/// The traveller's name, as it appears on bookings and vouchers. The phone
/// number or email they signed in with can't be edited here.
class EditProfile extends StatefulWidget {
  const EditProfile({super.key});

  @override
  State<EditProfile> createState() => _EditProfileState();
}

class _EditProfileState extends State<EditProfile> {
  final _account = Get.find<AccountController>();
  late final _first = TextEditingController(text: _account.first);
  late final _last = TextEditingController(text: _account.last);
  late final _contact = TextEditingController(text: _account.contact);

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _contact.dispose();
    super.dispose();
  }

  InputDecoration _decoration(
    BuildContext context,
    String hint,
  ) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: AppTheme.isLightMode ? LuxColors.tint : LuxColors.darkSurface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(LuxRadius.control + 4),
      borderSide: BorderSide.none,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final valid = _first.text.trim().isNotEmpty;
    return LuxPage(
      title: Loc.alized.edit_profile,
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
      children: [
        TextField(
          controller: _first,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => setState(() {}),
          style: TextStyles(context).regular().copyWith(fontSize: 16),
          decoration: _decoration(context, Loc.alized.first_name),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _last,
          textCapitalization: TextCapitalization.words,
          style: TextStyles(context).regular().copyWith(fontSize: 16),
          decoration: _decoration(context, Loc.alized.last_name),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _contact,
          enabled: false,
          style: TextStyles(context).regular().copyWith(fontSize: 16),
          decoration: _decoration(context, ''),
        ),
        const SizedBox(height: 24),
        Opacity(
          opacity: valid ? 1 : 0.45,
          child: CommonButton(
            buttonText: Loc.alized.save,
            isClickable: valid,
            onTap: valid
                ? () async {
                    try {
                      await _account.updateName(_first.text, _last.text);
                    } on CustomerApiException catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(e.message)));
                      }
                      return;
                    }
                    Get.back();
                  }
                : null,
          ),
        ),
      ],
    );
  }
}
