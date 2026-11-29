import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/themes.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/widgets/custom_dialog.dart';

abstract class Helper {
  static Future<bool> showCommonPopup(
    String title,
    String descriptionText,
    BuildContext context, {
    bool isYesOrNoPopup = false,
    bool barrierDismissible = true,
  }) async {
    bool isOkClick = false;
    return await showDialog(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (BuildContext context) => CustomDialog(
        title: title,
        description: descriptionText,
        onCloseClick: () {
          Navigator.of(context).pop();
        },
        actionButtonList: isYesOrNoPopup
            ? <Widget>[
                CustomDialogActionButton(
                  buttonText: "NO",
                  color: LuxColors.green,
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
                CustomDialogActionButton(
                  buttonText: "YES",
                  color: AppTheme.redErrorColor,
                  onPressed: () {
                    isOkClick = true;
                    Navigator.of(context).pop();
                  },
                ),
              ]
            : <Widget>[
                CustomDialogActionButton(
                  buttonText: "OK",
                  color: LuxColors.green,
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                ),
              ],
      ),
    ).then((_) {
      return isOkClick;
    });
  }
}
