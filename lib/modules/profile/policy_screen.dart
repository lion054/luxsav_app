import 'package:flutter/material.dart';
import 'package:luxsav_companion/constants/brand_tokens.dart';
import 'package:luxsav_companion/constants/luxsav_brand.dart';
import 'package:luxsav_companion/constants/text_styles.dart';
import 'package:luxsav_companion/widgets/morph_app_bar.dart';

/// The policies the app carries, and what each one says.
enum PolicyKind { privacy, terms, cancellations, whatsWhat }

class PolicySection {
  const PolicySection(this.heading, this.paragraphs);

  final String heading;
  final List<String> paragraphs;
}

/// The words of each policy. They describe what the app does today (checked
/// against the code: what it stores, which services it calls, what it asks the
/// phone for) and point to LuxSav for anything the platform decides, such as
/// prices and cancellation terms. Policies are shown in English; a change to
/// them starts here.
class PolicyTexts {
  PolicyTexts._();

  static const contact = 'hello@luxsav.com';

  static String title(PolicyKind k) => switch (k) {
    PolicyKind.privacy => 'Privacy policy',
    PolicyKind.terms => 'Terms of use',
    PolicyKind.cancellations => 'Cancellations and refunds',
    PolicyKind.whatsWhat => 'What’s what',
  };

  static String summary(PolicyKind k) => switch (k) {
    PolicyKind.privacy => 'What we keep, what we don’t, and who sees it',
    PolicyKind.terms => 'How to use the app, and what a plan is',
    PolicyKind.cancellations => 'Changing or cancelling a booking',
    PolicyKind.whatsWhat =>
      'Permissions, data sources and credits, in plain words',
  };

  static IconData icon(PolicyKind k) => switch (k) {
    PolicyKind.privacy => Icons.lock_outline,
    PolicyKind.terms => Icons.gavel_outlined,
    PolicyKind.cancellations => Icons.event_repeat_outlined,
    PolicyKind.whatsWhat => Icons.fact_check_outlined,
  };

  static String intro(PolicyKind k) => switch (k) {
    PolicyKind.privacy =>
      'LuxSav Companion is built to keep what it needs on your phone. This page says exactly what that is.',
    PolicyKind.terms =>
      'These terms cover using the LuxSav Companion app. Bookings are made with LuxSav and follow the booking terms shown at checkout.',
    PolicyKind.cancellations =>
      'Every service has its own terms. You always see them before you book.',
    PolicyKind.whatsWhat =>
      'What the app asks your phone for, where its information comes from, and who made what.',
  };

  static List<PolicySection> sections(PolicyKind k) => switch (k) {
    PolicyKind.privacy => const [
      PolicySection('What stays on your phone', [
        'Your saved places, trip plans and drafts, your travel companions, your preferences (currency, language, theme) and your notifications are stored on your phone. LuxSav Companion does not upload them to a server.',
        'If you sign in, your name, your email or phone number, how you signed in and the answers you gave in the welcome questions (who you travel with, your pace, what you love) are kept on the phone so you stay signed in. Deleting your account from Login and security removes all of this from the phone.',
      ]),
      PolicySection('Your location', [
        'When you allow it, the app uses your approximate location while it is open, to show the weather and things to do and eat near you. It is not stored.',
        'To do that, a position rounded to about a kilometre is sent to Open-Meteo (the weather) and, for places to eat, to OpenStreetMap’s Overpass service. Neither is told who you are. You can choose a place from a list instead and never share your location.',
      ]),
      PolicySection('Your camera', [
        'The camera is used only on the Import a trip screen, to read a trip QR code. Nothing is recorded or kept.',
      ]),
      PolicySection('Sharing a trip', [
        'A trip QR code or PDF holds the plan itself: the days, what is booked or planned, dates and the people going (first names and ages, so prices and age limits work). It does not hold your email, phone number, payment details or booking reference.',
        'It goes only where you send it. Anyone who has the code or PDF can read the plan, so share it with people you trust.',
      ]),
      PolicySection('What we don’t do', [
        'The app has no advertising and no analytics or tracking tools, and it does not sell or share your information.',
      ]),
      PolicySection('Your choices', [
        'You can change or remove any saved plan, place or companion in the app, turn notifications off, and delete your account. To ask about anything else, write to $contact.',
      ]),
    ],
    PolicyKind.terms => const [
      PolicySection('Using the app', [
        'LuxSav Companion helps you discover, plan and keep track of trips with LuxSav. Use it for your own travel and keep to the law where you travel.',
      ]),
      PolicySection('Plans are not bookings', [
        'A plan or draft, including one Tanova builds for you, is a suggestion and an estimate. It is not a booking until you book it and receive a booking reference.',
        'Prices, availability, opening times and travel times can change. The price that counts is the one shown when you book.',
      ]),
      PolicySection('Bookings', [
        'A booking is made with LuxSav and follows the booking terms shown at checkout and in your confirmation. Vouchers in the Wallet are shown offline for convenience; the booking reference is what LuxSav and its suppliers go by.',
      ]),
      PolicySection('Tanova', [
        'Tanova is LuxSav’s trip-planning assistant. It builds plans from LuxSav’s catalogue and what you tell it. Check a plan suits everyone in your group, including ages and fitness, before you book.',
      ]),
      PolicySection('#LuxuryClub', [
        'Without #LuxuryClub, Tanova builds up to 7 trip plans and 7 day plans for you in any seven days. #LuxuryClub removes that limit.',
        '#LuxuryClub is a yearly subscription bought through Google Play or the App Store, at the price the store shows before you pay. It renews every year until you cancel it in the store, at least a day before it renews. Refunds follow the store’s rules.',
        'If you are signed in, your membership is kept with your LuxSav account, so it counts on any phone you sign in on.',
      ]),
      PolicySection('Weather and places', [
        'Weather, maps and nearby places come from third parties (see What’s what) and may be incomplete or out of date. Use your own judgement, especially for outdoor and water activities.',
      ]),
      PolicySection('Contact', ['Questions about these terms: $contact.']),
    ],
    PolicyKind.cancellations => const [
      PolicySection('Before you book', [
        'Cancellation and change terms are set per service by LuxSav and its suppliers, and are shown on the booking screen before you pay.',
      ]),
      PolicySection('After you book', [
        'Your booking confirmation lists the terms that apply to that booking. Changes to a booked trip, such as dates, people or activities, are made with LuxSav, quoting your booking reference.',
        'Editing a booked trip in the app changes your copy of the plan. It does not change the booking until LuxSav confirms it.',
      ]),
      PolicySection('Refunds', [
        'Where a refund is due, it goes back to the way you paid. How long it takes depends on your bank or card provider.',
      ]),
      PolicySection('Talk to us', [
        'To change or cancel a booking, or to ask about a refund, write to $contact with your booking reference.',
      ]),
    ],
    PolicyKind.whatsWhat => const [
      PolicySection('What the app asks your phone for', [
        'Location (optional): the weather and things to do near you, while the app is open.',
        'Camera (optional): scanning a trip QR code.',
        'Notifications (optional): reminders about your trips.',
        'Network: weather, maps and nearby places. Fonts, photos and your saved plans work without it.',
      ]),
      PolicySection('Where information comes from', [
        'Services, prices and photos: LuxSav (luxsav.com).',
        'Weather and sunrise or sunset: Open-Meteo.',
        'Maps and places to eat: © OpenStreetMap contributors, under the Open Database Licence.',
        'Trip planning: Tanova, LuxSav’s assistant.',
      ]),
      PolicySection('Who made what', [
        'LuxSav is a Tsoka Travel brand. This app was made for Tsoka by Peachpy.',
        'Headings are set in Cormorant Garamond and text in Inter, both under the SIL Open Font Licence. The full licences are on the Legal page in your account.',
      ]),
    ],
  };
}

/// One policy, as a page you scroll.
class PolicyScreen extends StatelessWidget {
  const PolicyScreen({super.key, required this.kind});

  final PolicyKind kind;

  @override
  Widget build(BuildContext context) {
    final b = context.brand;
    final styles = TextStyles(context);
    return LuxPage(
      title: PolicyTexts.title(kind),
      children: [
        Text(
          PolicyTexts.intro(kind),
          style: styles.regular().copyWith(fontSize: 15.5, height: 1.55),
        ),
        for (final s in PolicyTexts.sections(kind)) ...[
          const SizedBox(height: 26),
          Text(s.heading, style: styles.heading(fontSize: 24)),
          const SizedBox(height: 8),
          for (final p in s.paragraphs)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                p,
                style: styles.regular().copyWith(
                  fontSize: 14.5,
                  height: 1.55,
                  color: b.text.withValues(alpha: 0.92),
                ),
              ),
            ),
        ],
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: b.fill,
            borderRadius: BorderRadius.circular(LuxRadius.card - 4),
          ),
          child: Row(
            children: [
              Icon(Icons.mail_outline, size: 20, color: b.accentText),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  PolicyTexts.contact,
                  style: styles.regular().copyWith(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
