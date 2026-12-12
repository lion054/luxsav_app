import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localization_ar.dart';
import 'app_localization_en.dart';
import 'app_localization_fr.dart';
import 'app_localization_ja.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localization.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
    Locale('ja'),
  ];

  /// No description provided for @best_hotel_deals.
  ///
  /// In en, this message translates to:
  /// **'The trip that looks after itself'**
  String get best_hotel_deals;

  /// No description provided for @already_have_account.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Log in'**
  String get already_have_account;

  /// No description provided for @get_started.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get get_started;

  /// No description provided for @plan_your_trips.
  ///
  /// In en, this message translates to:
  /// **'Plan with Tanova'**
  String get plan_your_trips;

  /// No description provided for @book_one_of_your.
  ///
  /// In en, this message translates to:
  /// **'Tell Tanova where, when and who’s coming,\nand it builds the whole trip around you'**
  String get book_one_of_your;

  /// No description provided for @find_best_deals.
  ///
  /// In en, this message translates to:
  /// **'Stays and experiences'**
  String get find_best_deals;

  /// No description provided for @find_deals_for_any.
  ///
  /// In en, this message translates to:
  /// **'Handpicked lodges, day trips and adventures,\nfrom Victoria Falls to Zanzibar'**
  String get find_deals_for_any;

  /// No description provided for @best_travelling_all_time.
  ///
  /// In en, this message translates to:
  /// **'Your trip, day by day'**
  String get best_travelling_all_time;

  /// No description provided for @trip_day_by_day_desc.
  ///
  /// In en, this message translates to:
  /// **'Every booking, voucher and pickup time\nin one place, even with no signal'**
  String get trip_day_by_day_desc;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get login;

  /// No description provided for @create_account.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get create_account;

  /// No description provided for @log_with_mail.
  ///
  /// In en, this message translates to:
  /// **'or log in with email'**
  String get log_with_mail;

  /// No description provided for @your_mail.
  ///
  /// In en, this message translates to:
  /// **'Your email'**
  String get your_mail;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @forgot_your_password.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get forgot_your_password;

  /// No description provided for @resend_email_link.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we’ll send you a link to reset your password'**
  String get resend_email_link;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @sign_up.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get sign_up;

  /// No description provided for @first_name.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get first_name;

  /// No description provided for @last_name.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get last_name;

  /// No description provided for @terms_agreed.
  ///
  /// In en, this message translates to:
  /// **'By signing up, you agree to our terms of\nservice and privacy policy'**
  String get terms_agreed;

  /// No description provided for @explore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get explore;

  /// No description provided for @trips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get trips;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @where_are_you_going.
  ///
  /// In en, this message translates to:
  /// **'Where would you like to go?'**
  String get where_are_you_going;

  /// No description provided for @search_hotel.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search_hotel;

  /// No description provided for @hotel_data.
  ///
  /// In en, this message translates to:
  /// **'Hotel'**
  String get hotel_data;

  /// No description provided for @backpacker_data.
  ///
  /// In en, this message translates to:
  /// **'Backpackers'**
  String get backpacker_data;

  /// No description provided for @resort_data.
  ///
  /// In en, this message translates to:
  /// **'Resort'**
  String get resort_data;

  /// No description provided for @villa_data.
  ///
  /// In en, this message translates to:
  /// **'Villa'**
  String get villa_data;

  /// Stay type. Shown as "Lodge", which LuxSav sells; apartments are not offered.
  ///
  /// In en, this message translates to:
  /// **'Lodge'**
  String get apartment;

  /// No description provided for @guest_house.
  ///
  /// In en, this message translates to:
  /// **'Guest house'**
  String get guest_house;

  /// Stay type. LuxSav has no motels; this slot is shown as "Tented camp".
  ///
  /// In en, this message translates to:
  /// **'Tented camp'**
  String get motel;

  /// Stay type. Shown as "Cottage".
  ///
  /// In en, this message translates to:
  /// **'Cottage'**
  String get accommodation;

  /// No description provided for @bed_breakfast.
  ///
  /// In en, this message translates to:
  /// **'Bed & breakfast'**
  String get bed_breakfast;

  /// No description provided for @last_search.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get last_search;

  /// No description provided for @clear_all.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clear_all;

  /// No description provided for @cape_town.
  ///
  /// In en, this message translates to:
  /// **'Cape Town'**
  String get cape_town;

  /// No description provided for @five_star.
  ///
  /// In en, this message translates to:
  /// **'Handpicked experiences'**
  String get five_star;

  /// No description provided for @view_hotel.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get view_hotel;

  /// No description provided for @hotel_found.
  ///
  /// In en, this message translates to:
  /// **'results'**
  String get hotel_found;

  /// No description provided for @filtter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get filtter;

  /// No description provided for @popular_destination.
  ///
  /// In en, this message translates to:
  /// **'Destinations'**
  String get popular_destination;

  /// No description provided for @best_deal.
  ///
  /// In en, this message translates to:
  /// **'Handpicked for you'**
  String get best_deal;

  /// No description provided for @view_all.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get view_all;

  /// No description provided for @km_to_city.
  ///
  /// In en, this message translates to:
  /// **'km to town centre'**
  String get km_to_city;

  /// No description provided for @per_night.
  ///
  /// In en, this message translates to:
  /// **'/per night'**
  String get per_night;

  /// No description provided for @reviews.
  ///
  /// In en, this message translates to:
  /// **'reviews'**
  String get reviews;

  /// No description provided for @book_now.
  ///
  /// In en, this message translates to:
  /// **'Reserve'**
  String get book_now;

  /// No description provided for @payment_confirm_title.
  ///
  /// In en, this message translates to:
  /// **'Complete your payment'**
  String get payment_confirm_title;

  /// No description provided for @payment_confirm_body.
  ///
  /// In en, this message translates to:
  /// **'We opened the payment page in your browser. Once you\'ve paid, come back here and confirm.'**
  String get payment_confirm_body;

  /// No description provided for @payment_checking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get payment_checking;

  /// No description provided for @payment_confirm_button.
  ///
  /// In en, this message translates to:
  /// **'I\'ve paid'**
  String get payment_confirm_button;

  /// No description provided for @payment_pending_message.
  ///
  /// In en, this message translates to:
  /// **'Payment hasn\'t come through yet — give it a moment and try again.'**
  String get payment_pending_message;

  /// No description provided for @payment_failed_message.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t confirm the payment. Please try again.'**
  String get payment_failed_message;

  /// No description provided for @payment_start_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start checkout. Please try again.'**
  String get payment_start_failed;

  /// No description provided for @payment_open_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the payment page.'**
  String get payment_open_failed;

  /// No description provided for @more_details.
  ///
  /// In en, this message translates to:
  /// **'More details'**
  String get more_details;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get summary;

  /// No description provided for @read_more.
  ///
  /// In en, this message translates to:
  /// **'read more'**
  String get read_more;

  /// No description provided for @less.
  ///
  /// In en, this message translates to:
  /// **'less'**
  String get less;

  /// No description provided for @overall_rating.
  ///
  /// In en, this message translates to:
  /// **'Overall rating'**
  String get overall_rating;

  /// No description provided for @room.
  ///
  /// In en, this message translates to:
  /// **'Room'**
  String get room;

  /// No description provided for @service.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get service;

  /// No description provided for @location.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get location;

  /// No description provided for @price.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price;

  /// No description provided for @room_photo.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get room_photo;

  /// No description provided for @last_update.
  ///
  /// In en, this message translates to:
  /// **'Last Update'**
  String get last_update;

  /// No description provided for @reply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get reply;

  /// No description provided for @my_trips.
  ///
  /// In en, this message translates to:
  /// **'My trips'**
  String get my_trips;

  /// No description provided for @upcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get upcoming;

  /// No description provided for @finished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get finished;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get favorites;

  /// No description provided for @price_text.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get price_text;

  /// No description provided for @popular_filter.
  ///
  /// In en, this message translates to:
  /// **'Popular filters'**
  String get popular_filter;

  /// No description provided for @distance_from_city.
  ///
  /// In en, this message translates to:
  /// **'Distance from town centre'**
  String get distance_from_city;

  /// No description provided for @type_of_accommodation.
  ///
  /// In en, this message translates to:
  /// **'Type of stay'**
  String get type_of_accommodation;

  /// No description provided for @apply_text.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply_text;

  /// No description provided for @all_text.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all_text;

  /// No description provided for @home_text.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home_text;

  /// No description provided for @free_breakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast included'**
  String get free_breakfast;

  /// No description provided for @free_Parking.
  ///
  /// In en, this message translates to:
  /// **'Free parking'**
  String get free_Parking;

  /// No description provided for @pool_text.
  ///
  /// In en, this message translates to:
  /// **'Pool'**
  String get pool_text;

  /// No description provided for @pet_friendlly.
  ///
  /// In en, this message translates to:
  /// **'Pet friendly'**
  String get pet_friendlly;

  /// No description provided for @free_wifi.
  ///
  /// In en, this message translates to:
  /// **'Free Wi-Fi'**
  String get free_wifi;

  /// No description provided for @less_than.
  ///
  /// In en, this message translates to:
  /// **'Less than'**
  String get less_than;

  /// No description provided for @km_text.
  ///
  /// In en, this message translates to:
  /// **'Km'**
  String get km_text;

  /// No description provided for @amanda_text.
  ///
  /// In en, this message translates to:
  /// **'Amanda'**
  String get amanda_text;

  /// No description provided for @view_edit.
  ///
  /// In en, this message translates to:
  /// **'View and edit profile'**
  String get view_edit;

  /// No description provided for @edit_profile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get edit_profile;

  /// No description provided for @username_text.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username_text;

  /// No description provided for @phone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get phone;

  /// No description provided for @date_of_birth.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get date_of_birth;

  /// No description provided for @address_text.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address_text;

  /// No description provided for @mail_text.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get mail_text;

  /// No description provided for @change_password.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get change_password;

  /// No description provided for @enter_your_new_password.
  ///
  /// In en, this message translates to:
  /// **'Enter your new password and confirm your password'**
  String get enter_your_new_password;

  /// No description provided for @new_password.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get new_password;

  /// No description provided for @confirm_password.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirm_password;

  /// No description provided for @invite_friend.
  ///
  /// In en, this message translates to:
  /// **'Invite a friend'**
  String get invite_friend;

  /// No description provided for @invite_your_friend.
  ///
  /// In en, this message translates to:
  /// **'Invite a friend'**
  String get invite_your_friend;

  /// No description provided for @invite_friend_desc.
  ///
  /// In en, this message translates to:
  /// **'Share LuxSav with someone planning their next trip'**
  String get invite_friend_desc;

  /// No description provided for @share_text.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share_text;

  /// No description provided for @credit_coupons.
  ///
  /// In en, this message translates to:
  /// **'Credit & coupons'**
  String get credit_coupons;

  /// No description provided for @help_center.
  ///
  /// In en, this message translates to:
  /// **'Help centre'**
  String get help_center;

  /// No description provided for @how_can_help_you.
  ///
  /// In en, this message translates to:
  /// **'How can we help?'**
  String get how_can_help_you;

  /// No description provided for @search_help_artical.
  ///
  /// In en, this message translates to:
  /// **'Search help articles'**
  String get search_help_artical;

  /// No description provided for @paying_for_a_reservation.
  ///
  /// In en, this message translates to:
  /// **'Paying for a booking'**
  String get paying_for_a_reservation;

  /// No description provided for @trust_and_safety.
  ///
  /// In en, this message translates to:
  /// **'Trust and safety'**
  String get trust_and_safety;

  /// No description provided for @how_do_i.
  ///
  /// In en, this message translates to:
  /// **'How do I cancel a booking?'**
  String get how_do_i;

  /// No description provided for @what_methods.
  ///
  /// In en, this message translates to:
  /// **'Which payment methods does LuxSav accept?'**
  String get what_methods;

  /// No description provided for @i_m_a_guest_what.
  ///
  /// In en, this message translates to:
  /// **'I’m travelling. What safety tips should I follow?'**
  String get i_m_a_guest_what;

  /// No description provided for @when_am_i_charged.
  ///
  /// In en, this message translates to:
  /// **'When am I charged for a booking?'**
  String get when_am_i_charged;

  /// No description provided for @how_do_i_edit.
  ///
  /// In en, this message translates to:
  /// **'How do I edit or remove a payment method?'**
  String get how_do_i_edit;

  /// No description provided for @bookings_changes.
  ///
  /// In en, this message translates to:
  /// **'Bookings & changes'**
  String get bookings_changes;

  /// No description provided for @contact_us.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get contact_us;

  /// No description provided for @faq_payment_methods_answer.
  ///
  /// In en, this message translates to:
  /// **'We accept Visa, Mastercard and bank transfer. You choose at checkout, and nothing is charged until you confirm.'**
  String get faq_payment_methods_answer;

  /// No description provided for @faq_when_charged_answer.
  ///
  /// In en, this message translates to:
  /// **'You\'re charged once your booking is confirmed. Some stays are paid on arrival; a few experiences ask for a small deposit first.'**
  String get faq_when_charged_answer;

  /// No description provided for @faq_edit_payment_answer.
  ///
  /// In en, this message translates to:
  /// **'In Payment, choose a saved method to update or remove it. You can add a new method any time before you pay.'**
  String get faq_edit_payment_answer;

  /// No description provided for @faq_safety_answer.
  ///
  /// In en, this message translates to:
  /// **'Book only through LuxSav, keep your tickets and vouchers saved offline, and use the in-app numbers to reach our team any time.'**
  String get faq_safety_answer;

  /// No description provided for @faq_change_booking_answer.
  ///
  /// In en, this message translates to:
  /// **'Yes — open the trip in Trips, choose the booking, and you\'ll see options to change dates or party size.'**
  String get faq_change_booking_answer;

  /// No description provided for @faq_cancel_request_answer.
  ///
  /// In en, this message translates to:
  /// **'Open the trip, choose the booking and tap cancel. We\'ll show your refund before you confirm.'**
  String get faq_cancel_request_answer;

  /// No description provided for @faq_contact_answer.
  ///
  /// In en, this message translates to:
  /// **'Email hello@luxsav.com or call +27 64 691 7115. Our concierge answers around the clock.'**
  String get faq_contact_answer;

  /// No description provided for @chat_with_concierge.
  ///
  /// In en, this message translates to:
  /// **'Chat with your concierge'**
  String get chat_with_concierge;

  /// No description provided for @destination_chat_hint.
  ///
  /// In en, this message translates to:
  /// **'Ask your concierge…'**
  String get destination_chat_hint;

  /// No description provided for @destination_chat_greeting_active.
  ///
  /// In en, this message translates to:
  /// **'You\'re in {destination} — any plans for today? I can book something, change a pickup, or suggest what\'s nearby.'**
  String destination_chat_greeting_active(String destination);

  /// No description provided for @destination_chat_greeting_planning.
  ///
  /// In en, this message translates to:
  /// **'Planning a trip to {destination}? Tell me what you\'re after — an activity, somewhere to stay, or a transfer.'**
  String destination_chat_greeting_planning(String destination);

  /// No description provided for @adults.
  ///
  /// In en, this message translates to:
  /// **'Adults'**
  String get adults;

  /// No description provided for @pickup_label.
  ///
  /// In en, this message translates to:
  /// **'Pickup'**
  String get pickup_label;

  /// No description provided for @dropoff_label.
  ///
  /// In en, this message translates to:
  /// **'Drop-off'**
  String get dropoff_label;

  /// No description provided for @driver_label.
  ///
  /// In en, this message translates to:
  /// **'Driver\'s name (optional)'**
  String get driver_label;

  /// No description provided for @rate_trip.
  ///
  /// In en, this message translates to:
  /// **'Rate this trip'**
  String get rate_trip;

  /// No description provided for @rebook_trip.
  ///
  /// In en, this message translates to:
  /// **'Rebook'**
  String get rebook_trip;

  /// No description provided for @add_activities.
  ///
  /// In en, this message translates to:
  /// **'Add activities'**
  String get add_activities;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @how_was_your_trip.
  ///
  /// In en, this message translates to:
  /// **'How was your trip?'**
  String get how_was_your_trip;

  /// No description provided for @review_hint.
  ///
  /// In en, this message translates to:
  /// **'Share a few words (optional)'**
  String get review_hint;

  /// No description provided for @thanks_for_review.
  ///
  /// In en, this message translates to:
  /// **'Thanks — your review helps other travellers.'**
  String get thanks_for_review;

  /// No description provided for @you_can_cancel.
  ///
  /// In en, this message translates to:
  /// **'You can cancel a booking before or during your trip. To cancel:'**
  String get you_can_cancel;

  /// No description provided for @go_to_trips_and_choose_yotr_trip.
  ///
  /// In en, this message translates to:
  /// **'Go to Trips, choose your trip, then choose the booking you want to cancel.'**
  String get go_to_trips_and_choose_yotr_trip;

  /// No description provided for @you_be_taken_to.
  ///
  /// In en, this message translates to:
  /// **'You’ll see the options to change or cancel it. Choose cancel to start the cancellation.'**
  String get you_be_taken_to;

  /// No description provided for @if_you_cancel_your.
  ///
  /// In en, this message translates to:
  /// **'Your refund depends on the supplier’s cancellation policy. We’ll show you the refund before you confirm.'**
  String get if_you_cancel_your;

  /// No description provided for @give_feedback.
  ///
  /// In en, this message translates to:
  /// **'Give feedback'**
  String get give_feedback;

  /// No description provided for @related_articles.
  ///
  /// In en, this message translates to:
  /// **'Related articles'**
  String get related_articles;

  /// No description provided for @can_i_change.
  ///
  /// In en, this message translates to:
  /// **'Can I change a booking?'**
  String get can_i_change;

  /// No description provided for @how_do_i_cancel.
  ///
  /// In en, this message translates to:
  /// **'How do I cancel a booking request?'**
  String get how_do_i_cancel;

  /// No description provided for @what_is_the.
  ///
  /// In en, this message translates to:
  /// **'How do I reach the LuxSav team?'**
  String get what_is_the;

  /// No description provided for @payment_text.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get payment_text;

  /// No description provided for @setting_text.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get setting_text;

  /// No description provided for @notifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifications;

  /// No description provided for @theme_mode.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get theme_mode;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @fonts.
  ///
  /// In en, this message translates to:
  /// **'Fonts'**
  String get fonts;

  /// No description provided for @selected_fonts.
  ///
  /// In en, this message translates to:
  /// **'Selected fonts'**
  String get selected_fonts;

  /// No description provided for @color.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get color;

  /// No description provided for @selected_color.
  ///
  /// In en, this message translates to:
  /// **'Selected color'**
  String get selected_color;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @selected_language.
  ///
  /// In en, this message translates to:
  /// **'Selected language'**
  String get selected_language;

  /// No description provided for @country.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get country;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @terms_of_services.
  ///
  /// In en, this message translates to:
  /// **'Terms of service'**
  String get terms_of_services;

  /// No description provided for @privacy_policy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacy_policy;

  /// No description provided for @give_us_feedbacks.
  ///
  /// In en, this message translates to:
  /// **'Give us feedback'**
  String get give_us_feedbacks;

  /// No description provided for @log_out.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get log_out;

  /// No description provided for @hello.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get hello;

  /// No description provided for @room_selected.
  ///
  /// In en, this message translates to:
  /// **'Room selected'**
  String get room_selected;

  /// No description provided for @number_room.
  ///
  /// In en, this message translates to:
  /// **'Rooms & guests'**
  String get number_room;

  /// No description provided for @people_data.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get people_data;

  /// No description provided for @room_data.
  ///
  /// In en, this message translates to:
  /// **'Room'**
  String get room_data;

  /// No description provided for @choose_date.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get choose_date;

  /// No description provided for @apply_date.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply_date;

  /// No description provided for @from_text.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get from_text;

  /// No description provided for @to_text.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get to_text;

  /// No description provided for @sleeps.
  ///
  /// In en, this message translates to:
  /// **'sleeps'**
  String get sleeps;

  /// No description provided for @children.
  ///
  /// In en, this message translates to:
  /// **'children'**
  String get children;

  /// No description provided for @enter_new_password.
  ///
  /// In en, this message translates to:
  /// **'enter new password'**
  String get enter_new_password;

  /// No description provided for @enter_confirm_password.
  ///
  /// In en, this message translates to:
  /// **'confirm password'**
  String get enter_confirm_password;

  /// No description provided for @password_cannot_empty.
  ///
  /// In en, this message translates to:
  /// **'Password cannot be empty'**
  String get password_cannot_empty;

  /// No description provided for @valid_new_password.
  ///
  /// In en, this message translates to:
  /// **'Your new password must be at least 6 characters.'**
  String get valid_new_password;

  /// No description provided for @valid_password.
  ///
  /// In en, this message translates to:
  /// **'Your password must be at least 6 characters.'**
  String get valid_password;

  /// No description provided for @password_not_match.
  ///
  /// In en, this message translates to:
  /// **'The passwords don’t match.'**
  String get password_not_match;

  /// No description provided for @enter_your_email.
  ///
  /// In en, this message translates to:
  /// **'enter your email'**
  String get enter_your_email;

  /// No description provided for @email_cannot_empty.
  ///
  /// In en, this message translates to:
  /// **'Email cannot be empty'**
  String get email_cannot_empty;

  /// No description provided for @enter_valid_email.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address, e.g. name@example.com'**
  String get enter_valid_email;

  /// No description provided for @enter_password.
  ///
  /// In en, this message translates to:
  /// **'enter password'**
  String get enter_password;

  /// No description provided for @enter_first_name.
  ///
  /// In en, this message translates to:
  /// **'Enter first name'**
  String get enter_first_name;

  /// No description provided for @enter_last_name.
  ///
  /// In en, this message translates to:
  /// **'Enter last name'**
  String get enter_last_name;

  /// No description provided for @first_name_cannot_empty.
  ///
  /// In en, this message translates to:
  /// **'First Name cannot be empty'**
  String get first_name_cannot_empty;

  /// No description provided for @last_name_cannot_empty.
  ///
  /// In en, this message translates to:
  /// **'Last Name cannot be empty'**
  String get last_name_cannot_empty;

  /// No description provided for @home_tab.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home_tab;

  /// No description provided for @discover_tab.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discover_tab;

  /// No description provided for @discover_title.
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get discover_title;

  /// No description provided for @account_wallet_title.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get account_wallet_title;

  /// No description provided for @account_wallet_row.
  ///
  /// In en, this message translates to:
  /// **'Vouchers & tickets'**
  String get account_wallet_row;

  /// No description provided for @account_wallet_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Available offline'**
  String get account_wallet_subtitle;

  /// No description provided for @trip_tab.
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get trip_tab;

  /// No description provided for @tanova.
  ///
  /// In en, this message translates to:
  /// **'Tanova'**
  String get tanova;

  /// No description provided for @you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get you;

  /// No description provided for @good_morning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get good_morning;

  /// No description provided for @good_afternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get good_afternoon;

  /// No description provided for @good_evening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get good_evening;

  /// No description provided for @where_to_next.
  ///
  /// In en, this message translates to:
  /// **'Where to next?'**
  String get where_to_next;

  /// No description provided for @ask_tanova_desc.
  ///
  /// In en, this message translates to:
  /// **'Tell Tanova where, when and who’s coming, and it builds the whole trip around you.'**
  String get ask_tanova_desc;

  /// No description provided for @start_planning.
  ///
  /// In en, this message translates to:
  /// **'Start planning'**
  String get start_planning;

  /// No description provided for @plan_your_trip.
  ///
  /// In en, this message translates to:
  /// **'Plan your trip'**
  String get plan_your_trip;

  /// No description provided for @multi_day.
  ///
  /// In en, this message translates to:
  /// **'Multi-day'**
  String get multi_day;

  /// No description provided for @day_trip.
  ///
  /// In en, this message translates to:
  /// **'Day trip'**
  String get day_trip;

  /// No description provided for @destination_label.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get destination_label;

  /// No description provided for @search_destination_hint.
  ///
  /// In en, this message translates to:
  /// **'Search a destination'**
  String get search_destination_hint;

  /// No description provided for @no_destination_match.
  ///
  /// In en, this message translates to:
  /// **'No destination matches “{query}”.'**
  String no_destination_match(String query);

  /// No description provided for @travellers_label.
  ///
  /// In en, this message translates to:
  /// **'Travellers'**
  String get travellers_label;

  /// No description provided for @dates_label.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get dates_label;

  /// No description provided for @choose_dates.
  ///
  /// In en, this message translates to:
  /// **'Choose dates'**
  String get choose_dates;

  /// No description provided for @choose_day.
  ///
  /// In en, this message translates to:
  /// **'Choose a day'**
  String get choose_day;

  /// No description provided for @time_of_day_label.
  ///
  /// In en, this message translates to:
  /// **'Time of day'**
  String get time_of_day_label;

  /// No description provided for @morning_window.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get morning_window;

  /// No description provided for @afternoon_window.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get afternoon_window;

  /// No description provided for @full_day_window.
  ///
  /// In en, this message translates to:
  /// **'Full day'**
  String get full_day_window;

  /// No description provided for @budget_label.
  ///
  /// In en, this message translates to:
  /// **'Budget'**
  String get budget_label;

  /// No description provided for @budget_hint.
  ///
  /// In en, this message translates to:
  /// **'Total for your whole party'**
  String get budget_hint;

  /// No description provided for @build_itinerary.
  ///
  /// In en, this message translates to:
  /// **'Build my itinerary'**
  String get build_itinerary;

  /// No description provided for @your_plan.
  ///
  /// In en, this message translates to:
  /// **'Your plan'**
  String get your_plan;

  /// No description provided for @plan_preview_note.
  ///
  /// In en, this message translates to:
  /// **'This preview isn’t connected to luxsav.com yet. Once it is, Tanova sends exactly this request and returns your itinerary options.'**
  String get plan_preview_note;

  /// No description provided for @experiences_count.
  ///
  /// In en, this message translates to:
  /// **'{count} experiences'**
  String experiences_count(int count);

  /// No description provided for @saved_tab.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved_tab;

  /// No description provided for @trips_tab.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get trips_tab;

  /// No description provided for @my_account.
  ///
  /// In en, this message translates to:
  /// **'My Account'**
  String get my_account;

  /// No description provided for @search_hint.
  ///
  /// In en, this message translates to:
  /// **'Search places, stays, activities…'**
  String get search_hint;

  /// No description provided for @browse_by_service.
  ///
  /// In en, this message translates to:
  /// **'Browse by service'**
  String get browse_by_service;

  /// No description provided for @countries_title.
  ///
  /// In en, this message translates to:
  /// **'Countries'**
  String get countries_title;

  /// No description provided for @countries_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Where LuxSav runs trips today'**
  String get countries_subtitle;

  /// No description provided for @tanova_card_title.
  ///
  /// In en, this message translates to:
  /// **'Plan a whole trip in one go'**
  String get tanova_card_title;

  /// No description provided for @tanova_card_desc.
  ///
  /// In en, this message translates to:
  /// **'Tell Tanova where, when and who’s coming. It builds the itinerary from real LuxSav stays, activities and transport.'**
  String get tanova_card_desc;

  /// No description provided for @plan_with_tanova.
  ///
  /// In en, this message translates to:
  /// **'Plan with Tanova'**
  String get plan_with_tanova;

  /// No description provided for @cat_activities.
  ///
  /// In en, this message translates to:
  /// **'Experiences'**
  String get cat_activities;

  /// No description provided for @cat_stays.
  ///
  /// In en, this message translates to:
  /// **'Stays'**
  String get cat_stays;

  /// No description provided for @cat_packages.
  ///
  /// In en, this message translates to:
  /// **'Packages'**
  String get cat_packages;

  /// No description provided for @cat_transport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get cat_transport;

  /// No description provided for @cat_activities_sub.
  ///
  /// In en, this message translates to:
  /// **'Day trips and experiences'**
  String get cat_activities_sub;

  /// No description provided for @cat_stays_sub.
  ///
  /// In en, this message translates to:
  /// **'Hotels and lodges'**
  String get cat_stays_sub;

  /// No description provided for @cat_packages_sub.
  ///
  /// In en, this message translates to:
  /// **'Multi-day, all arranged'**
  String get cat_packages_sub;

  /// No description provided for @cat_transport_sub.
  ///
  /// In en, this message translates to:
  /// **'Transfers, cars and passes'**
  String get cat_transport_sub;

  /// No description provided for @cat_events.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get cat_events;

  /// No description provided for @cat_events_sub.
  ///
  /// In en, this message translates to:
  /// **'Concerts, festivals and nights out'**
  String get cat_events_sub;

  /// No description provided for @event_label.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get event_label;

  /// No description provided for @activity_label.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get activity_label;

  /// No description provided for @package_label.
  ///
  /// In en, this message translates to:
  /// **'Package'**
  String get package_label;

  /// No description provided for @stay_label.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get stay_label;

  /// No description provided for @own_transport.
  ///
  /// In en, this message translates to:
  /// **'Self-drive'**
  String get own_transport;

  /// No description provided for @transfers.
  ///
  /// In en, this message translates to:
  /// **'Simple transfers'**
  String get transfers;

  /// No description provided for @transport_pass.
  ///
  /// In en, this message translates to:
  /// **'Transport pass'**
  String get transport_pass;

  /// No description provided for @car_hire.
  ///
  /// In en, this message translates to:
  /// **'Car hire, no driver'**
  String get car_hire;

  /// No description provided for @chauffeur.
  ///
  /// In en, this message translates to:
  /// **'Car hire with driver'**
  String get chauffeur;

  /// No description provided for @unit_per_person.
  ///
  /// In en, this message translates to:
  /// **'per person'**
  String get unit_per_person;

  /// No description provided for @unit_per_night.
  ///
  /// In en, this message translates to:
  /// **'per night'**
  String get unit_per_night;

  /// No description provided for @unit_per_day.
  ///
  /// In en, this message translates to:
  /// **'per day'**
  String get unit_per_day;

  /// No description provided for @unit_per_trip.
  ///
  /// In en, this message translates to:
  /// **'per trip'**
  String get unit_per_trip;

  /// No description provided for @no_charge.
  ///
  /// In en, this message translates to:
  /// **'No charge'**
  String get no_charge;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @country_capital.
  ///
  /// In en, this message translates to:
  /// **'Capital'**
  String get country_capital;

  /// No description provided for @country_currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get country_currency;

  /// No description provided for @country_languages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get country_languages;

  /// No description provided for @country_time_zone.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get country_time_zone;

  /// No description provided for @country_dialling_code.
  ///
  /// In en, this message translates to:
  /// **'Dialling code'**
  String get country_dialling_code;

  /// No description provided for @destinations_label.
  ///
  /// In en, this message translates to:
  /// **'Destinations'**
  String get destinations_label;

  /// No description provided for @all_destinations.
  ///
  /// In en, this message translates to:
  /// **'All destinations'**
  String get all_destinations;

  /// No description provided for @no_results_title.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get no_results_title;

  /// No description provided for @no_results_desc.
  ///
  /// In en, this message translates to:
  /// **'Try a destination, a country or a kind of trip, like “safari” or “transfer”.'**
  String get no_results_desc;

  /// No description provided for @none_here_yet_desc.
  ///
  /// In en, this message translates to:
  /// **'Tanova can still plan around what LuxSav has nearby.'**
  String get none_here_yet_desc;

  /// No description provided for @vehicles.
  ///
  /// In en, this message translates to:
  /// **'Vehicles'**
  String get vehicles;

  /// No description provided for @room_types.
  ///
  /// In en, this message translates to:
  /// **'Room types'**
  String get room_types;

  /// No description provided for @whats_included.
  ///
  /// In en, this message translates to:
  /// **'What’s included'**
  String get whats_included;

  /// No description provided for @address_label.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address_label;

  /// No description provided for @included_label.
  ///
  /// In en, this message translates to:
  /// **'Included'**
  String get included_label;

  /// No description provided for @saved_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Places and services you’ve loved'**
  String get saved_subtitle;

  /// No description provided for @saved_empty_title.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved yet'**
  String get saved_empty_title;

  /// No description provided for @saved_empty_desc.
  ///
  /// In en, this message translates to:
  /// **'Tap the heart on any stay, activity, package or transfer to keep it here.'**
  String get saved_empty_desc;

  /// No description provided for @start_exploring.
  ///
  /// In en, this message translates to:
  /// **'Start exploring'**
  String get start_exploring;

  /// No description provided for @sample_trips_note.
  ///
  /// In en, this message translates to:
  /// **'Sample trips for this preview.'**
  String get sample_trips_note;

  /// No description provided for @no_upcoming_trips.
  ///
  /// In en, this message translates to:
  /// **'No upcoming trips'**
  String get no_upcoming_trips;

  /// No description provided for @no_finished_trips.
  ///
  /// In en, this message translates to:
  /// **'No finished trips yet'**
  String get no_finished_trips;

  /// No description provided for @check_in.
  ///
  /// In en, this message translates to:
  /// **'Check-in'**
  String get check_in;

  /// No description provided for @check_out.
  ///
  /// In en, this message translates to:
  /// **'Check-out'**
  String get check_out;

  /// No description provided for @whats_your_contact.
  ///
  /// In en, this message translates to:
  /// **'What’s your phone number or email?'**
  String get whats_your_contact;

  /// No description provided for @phone_or_email_hint.
  ///
  /// In en, this message translates to:
  /// **'Phone number or email'**
  String get phone_or_email_hint;

  /// No description provided for @continue_btn.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continue_btn;

  /// No description provided for @or_divider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get or_divider;

  /// No description provided for @continue_google.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continue_google;

  /// No description provided for @continue_apple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get continue_apple;

  /// No description provided for @auth_fine_print.
  ///
  /// In en, this message translates to:
  /// **'By continuing, you agree to LuxSav’s Terms and Privacy Policy. We may send you a one-time code by SMS or email to confirm it’s you.'**
  String get auth_fine_print;

  /// No description provided for @preview_signin_note.
  ///
  /// In en, this message translates to:
  /// **'Preview: sign-in isn’t connected yet, so no code is sent and any code works.'**
  String get preview_signin_note;

  /// No description provided for @enter_code_title.
  ///
  /// In en, this message translates to:
  /// **'Enter the 6-digit code'**
  String get enter_code_title;

  /// No description provided for @resend_code.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resend_code;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verify;

  /// No description provided for @sign_in.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get sign_in;

  /// No description provided for @sign_out.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get sign_out;

  /// No description provided for @sign_in_or_create.
  ///
  /// In en, this message translates to:
  /// **'Sign in or create an account'**
  String get sign_in_or_create;

  /// No description provided for @sign_in_benefit.
  ///
  /// In en, this message translates to:
  /// **'Keep your trips, saved places and bookings on every device.'**
  String get sign_in_benefit;

  /// No description provided for @luxsav_traveller.
  ///
  /// In en, this message translates to:
  /// **'LuxSav traveller'**
  String get luxsav_traveller;

  /// No description provided for @help.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get help;

  /// No description provided for @account_section.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account_section;

  /// No description provided for @preferences_section.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences_section;

  /// No description provided for @support_section.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get support_section;

  /// No description provided for @personal_info.
  ///
  /// In en, this message translates to:
  /// **'Personal info'**
  String get personal_info;

  /// No description provided for @login_security.
  ///
  /// In en, this message translates to:
  /// **'Login and security'**
  String get login_security;

  /// No description provided for @travel_companions.
  ///
  /// In en, this message translates to:
  /// **'Travel companions'**
  String get travel_companions;

  /// No description provided for @about_luxsav.
  ///
  /// In en, this message translates to:
  /// **'About LuxSav'**
  String get about_luxsav;

  /// No description provided for @luxsav_tagline.
  ///
  /// In en, this message translates to:
  /// **'Other apps stop at the sale. LuxSav runs the trip.'**
  String get luxsav_tagline;

  /// No description provided for @about_luxsav_intro.
  ///
  /// In en, this message translates to:
  /// **'LuxSav plans and runs every part of your trip — handpicked stays, experiences and transfers, and a concierge that follows you all the way.'**
  String get about_luxsav_intro;

  /// No description provided for @made_for_tsoka_by_peachpy.
  ///
  /// In en, this message translates to:
  /// **'Made for Tsoka by Peachpy'**
  String get made_for_tsoka_by_peachpy;

  /// No description provided for @version_label.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version_label;

  /// No description provided for @wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get wallet;

  /// No description provided for @wallet_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Your tickets and vouchers, saved to this phone so they work with no signal.'**
  String get wallet_subtitle;

  /// No description provided for @booking_reference.
  ///
  /// In en, this message translates to:
  /// **'Booking reference'**
  String get booking_reference;

  /// No description provided for @no_vouchers_title.
  ///
  /// In en, this message translates to:
  /// **'No tickets yet'**
  String get no_vouchers_title;

  /// No description provided for @no_vouchers_desc.
  ///
  /// In en, this message translates to:
  /// **'Book a trip and your vouchers appear here, ready to show offline.'**
  String get no_vouchers_desc;

  /// No description provided for @legal.
  ///
  /// In en, this message translates to:
  /// **'Legal'**
  String get legal;

  /// No description provided for @places_label.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get places_label;

  /// No description provided for @not_in_preview.
  ///
  /// In en, this message translates to:
  /// **'Not available in this preview yet.'**
  String get not_in_preview;

  /// No description provided for @code_sent_to.
  ///
  /// In en, this message translates to:
  /// **'Sent to {contact}'**
  String code_sent_to(String contact);

  /// No description provided for @destinations_in.
  ///
  /// In en, this message translates to:
  /// **'Destinations in {country}'**
  String destinations_in(String country);

  /// No description provided for @more_in.
  ///
  /// In en, this message translates to:
  /// **'More in {destination}'**
  String more_in(String destination);

  /// No description provided for @no_results_for.
  ///
  /// In en, this message translates to:
  /// **'No results for “{query}”'**
  String no_results_for(String query);

  /// No description provided for @signed_in_with.
  ///
  /// In en, this message translates to:
  /// **'Signed in with {provider}'**
  String signed_in_with(String provider);

  /// No description provided for @in_n_days.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Today} =1{Tomorrow} other{In {count} days}}'**
  String in_n_days(int count);

  /// No description provided for @n_nights.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Day trip} =1{1 night} other{{count} nights}}'**
  String n_nights(int count);

  /// No description provided for @n_services.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 service} other{{count} services}}'**
  String n_services(int count);

  /// No description provided for @n_days.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String n_days(int count);

  /// No description provided for @n_hours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hour} other{{count} hours}}'**
  String n_hours(int count);

  /// No description provided for @n_destinations.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 destination} other{{count} destinations}}'**
  String n_destinations(int count);

  /// No description provided for @n_results.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No results} =1{1 result} other{{count} results}}'**
  String n_results(int count);

  /// No description provided for @n_trips.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 trip} other{{count} trips}}'**
  String n_trips(int count);

  /// No description provided for @n_vouchers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 voucher} other{{count} vouchers}}'**
  String n_vouchers(int count);

  /// No description provided for @n_saved.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 saved} other{{count} saved}}'**
  String n_saved(int count);

  /// No description provided for @n_seats.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 seat} other{{count} seats}}'**
  String n_seats(int count);

  /// No description provided for @resend_code_in.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Resend code in 1 second} other{Resend code in {count} seconds}}'**
  String resend_code_in(int count);

  /// No description provided for @none_here_yet.
  ///
  /// In en, this message translates to:
  /// **'No {category} in {destination} yet'**
  String none_here_yet(String category, String destination);

  /// No description provided for @how_it_runs.
  ///
  /// In en, this message translates to:
  /// **'How it runs'**
  String get how_it_runs;

  /// No description provided for @stage_starts_at.
  ///
  /// In en, this message translates to:
  /// **'Starts at {time}'**
  String stage_starts_at(String time);

  /// No description provided for @ages_from.
  ///
  /// In en, this message translates to:
  /// **'Ages {age}+'**
  String ages_from(int age);

  /// No description provided for @max_group.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} per group'**
  String max_group(int count);

  /// No description provided for @min_group.
  ///
  /// In en, this message translates to:
  /// **'From {count} people'**
  String min_group(int count);

  /// No description provided for @stage_meet.
  ///
  /// In en, this message translates to:
  /// **'Meet your host'**
  String get stage_meet;

  /// No description provided for @stage_meet_desc.
  ///
  /// In en, this message translates to:
  /// **'At the meeting point, with your voucher.'**
  String get stage_meet_desc;

  /// No description provided for @stage_briefing.
  ///
  /// In en, this message translates to:
  /// **'Safety briefing'**
  String get stage_briefing;

  /// No description provided for @stage_briefing_desc.
  ///
  /// In en, this message translates to:
  /// **'Your guide explains what to expect and checks your kit.'**
  String get stage_briefing_desc;

  /// No description provided for @stage_welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome and introduction'**
  String get stage_welcome;

  /// No description provided for @stage_welcome_desc.
  ///
  /// In en, this message translates to:
  /// **'A short introduction before you begin.'**
  String get stage_welcome_desc;

  /// No description provided for @stage_experience.
  ///
  /// In en, this message translates to:
  /// **'The experience'**
  String get stage_experience;

  /// No description provided for @stage_experience_desc.
  ///
  /// In en, this message translates to:
  /// **'Your guide leads the way.'**
  String get stage_experience_desc;

  /// No description provided for @stage_break.
  ///
  /// In en, this message translates to:
  /// **'Break'**
  String get stage_break;

  /// No description provided for @stage_break_desc.
  ///
  /// In en, this message translates to:
  /// **'Time for a drink and a rest.'**
  String get stage_break_desc;

  /// No description provided for @stage_wrap.
  ///
  /// In en, this message translates to:
  /// **'Wrap-up and photos'**
  String get stage_wrap;

  /// No description provided for @stage_wrap_desc.
  ///
  /// In en, this message translates to:
  /// **'Collect your photos and thank the team.'**
  String get stage_wrap_desc;

  /// No description provided for @stage_finish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get stage_finish;

  /// No description provided for @stage_finish_desc.
  ///
  /// In en, this message translates to:
  /// **'Head back or carry on with your day.'**
  String get stage_finish_desc;

  /// No description provided for @stage_pickup.
  ///
  /// In en, this message translates to:
  /// **'Pick-up from your lodge'**
  String get stage_pickup;

  /// No description provided for @stage_pickup_desc.
  ///
  /// In en, this message translates to:
  /// **'Your driver collects you at the agreed time.'**
  String get stage_pickup_desc;

  /// No description provided for @stage_travel.
  ///
  /// In en, this message translates to:
  /// **'Travel to the venue'**
  String get stage_travel;

  /// No description provided for @stage_travel_desc.
  ///
  /// In en, this message translates to:
  /// **'Sit back and enjoy the scenery.'**
  String get stage_travel_desc;

  /// No description provided for @stage_main.
  ///
  /// In en, this message translates to:
  /// **'Main activity'**
  String get stage_main;

  /// No description provided for @stage_main_desc.
  ///
  /// In en, this message translates to:
  /// **'The heart of the day, with your guide.'**
  String get stage_main_desc;

  /// No description provided for @stage_lunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get stage_lunch;

  /// No description provided for @stage_lunch_desc.
  ///
  /// In en, this message translates to:
  /// **'A meal break with the group.'**
  String get stage_lunch_desc;

  /// No description provided for @stage_return.
  ///
  /// In en, this message translates to:
  /// **'Return journey'**
  String get stage_return;

  /// No description provided for @stage_return_desc.
  ///
  /// In en, this message translates to:
  /// **'Heading back with a story to tell.'**
  String get stage_return_desc;

  /// No description provided for @stage_dropoff.
  ///
  /// In en, this message translates to:
  /// **'Drop-off at your lodge'**
  String get stage_dropoff;

  /// No description provided for @stage_dropoff_desc.
  ///
  /// In en, this message translates to:
  /// **'Back where you started.'**
  String get stage_dropoff_desc;

  /// No description provided for @party_title.
  ///
  /// In en, this message translates to:
  /// **'Who’s travelling?'**
  String get party_title;

  /// No description provided for @party_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Up to {max} travellers. Children’s ages set their rates.'**
  String party_subtitle(int max);

  /// No description provided for @add_adult.
  ///
  /// In en, this message translates to:
  /// **'Add adult'**
  String get add_adult;

  /// No description provided for @add_child.
  ///
  /// In en, this message translates to:
  /// **'Add child'**
  String get add_child;

  /// No description provided for @from_companions.
  ///
  /// In en, this message translates to:
  /// **'Add from your companions'**
  String get from_companions;

  /// No description provided for @quick_fill.
  ///
  /// In en, this message translates to:
  /// **'Quick fill'**
  String get quick_fill;

  /// No description provided for @traveller_name_hint.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get traveller_name_hint;

  /// No description provided for @kind_adult.
  ///
  /// In en, this message translates to:
  /// **'Adult'**
  String get kind_adult;

  /// No description provided for @kind_child.
  ///
  /// In en, this message translates to:
  /// **'Child'**
  String get kind_child;

  /// No description provided for @age_n.
  ///
  /// In en, this message translates to:
  /// **'Age {age}'**
  String age_n(int age);

  /// No description provided for @n_adults.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 adult} other{{count} adults}}'**
  String n_adults(int count);

  /// No description provided for @n_children.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 child} other{{count} children}}'**
  String n_children(int count);

  /// No description provided for @party_full.
  ///
  /// In en, this message translates to:
  /// **'Up to {max} travellers per trip.'**
  String party_full(int max);

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @change_party_hint.
  ///
  /// In en, this message translates to:
  /// **'Tap to change who’s coming'**
  String get change_party_hint;

  /// No description provided for @not_for_traveller.
  ///
  /// In en, this message translates to:
  /// **'{name} is under the minimum age ({age}+)'**
  String not_for_traveller(String name, int age);

  /// No description provided for @add_companion.
  ///
  /// In en, this message translates to:
  /// **'Add companion'**
  String get add_companion;

  /// No description provided for @edit_companion.
  ///
  /// In en, this message translates to:
  /// **'Edit companion'**
  String get edit_companion;

  /// No description provided for @relation_label.
  ///
  /// In en, this message translates to:
  /// **'Relationship'**
  String get relation_label;

  /// No description provided for @name_label.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name_label;

  /// No description provided for @companions_empty.
  ///
  /// In en, this message translates to:
  /// **'No companions yet. Add the people you travel with.'**
  String get companions_empty;

  /// No description provided for @companions_intro.
  ///
  /// In en, this message translates to:
  /// **'The people you usually travel with. Children’s ages matter for rates, so they’re saved here.'**
  String get companions_intro;

  /// No description provided for @adult_required.
  ///
  /// In en, this message translates to:
  /// **'At least one adult needs to travel.'**
  String get adult_required;

  /// No description provided for @sign_in_for_companions.
  ///
  /// In en, this message translates to:
  /// **'Sign in to add your companions in one tap.'**
  String get sign_in_for_companions;

  /// No description provided for @slot_morning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get slot_morning;

  /// No description provided for @slot_afternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get slot_afternoon;

  /// No description provided for @slot_evening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get slot_evening;

  /// No description provided for @slot_full_day.
  ///
  /// In en, this message translates to:
  /// **'All day'**
  String get slot_full_day;

  /// No description provided for @plan_day_n.
  ///
  /// In en, this message translates to:
  /// **'Day {n}'**
  String plan_day_n(int n);

  /// No description provided for @add_to_slot.
  ///
  /// In en, this message translates to:
  /// **'Add to {slot}'**
  String add_to_slot(String slot);

  /// No description provided for @add_to_this_day.
  ///
  /// In en, this message translates to:
  /// **'Add to this day'**
  String get add_to_this_day;

  /// No description provided for @everyone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get everyone;

  /// No description provided for @n_going.
  ///
  /// In en, this message translates to:
  /// **'{count} going'**
  String n_going(int count);

  /// No description provided for @x_of_y.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total}'**
  String x_of_y(int count, int total);

  /// No description provided for @just_me.
  ///
  /// In en, this message translates to:
  /// **'Just me'**
  String get just_me;

  /// No description provided for @whos_going.
  ///
  /// In en, this message translates to:
  /// **'Who’s going?'**
  String get whos_going;

  /// No description provided for @whos_going_hint.
  ///
  /// In en, this message translates to:
  /// **'Tick the people doing this. The others can do something else at the same time.'**
  String get whos_going_hint;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @item_move.
  ///
  /// In en, this message translates to:
  /// **'Move to another day…'**
  String get item_move;

  /// No description provided for @item_start_time.
  ///
  /// In en, this message translates to:
  /// **'Change start time'**
  String get item_start_time;

  /// No description provided for @item_swap.
  ///
  /// In en, this message translates to:
  /// **'Swap for something similar'**
  String get item_swap;

  /// No description provided for @item_note_add.
  ///
  /// In en, this message translates to:
  /// **'Add a note'**
  String get item_note_add;

  /// No description provided for @item_note_edit.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get item_note_edit;

  /// No description provided for @item_lock.
  ///
  /// In en, this message translates to:
  /// **'Lock this'**
  String get item_lock;

  /// No description provided for @item_unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get item_unlock;

  /// No description provided for @item_unschedule.
  ///
  /// In en, this message translates to:
  /// **'Move to unscheduled'**
  String get item_unschedule;

  /// No description provided for @item_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get item_remove;

  /// No description provided for @item_details.
  ///
  /// In en, this message translates to:
  /// **'View details'**
  String get item_details;

  /// No description provided for @unscheduled.
  ///
  /// In en, this message translates to:
  /// **'Unscheduled ideas'**
  String get unscheduled;

  /// No description provided for @unscheduled_hint.
  ///
  /// In en, this message translates to:
  /// **'Added to this trip, but not on a day yet.'**
  String get unscheduled_hint;

  /// No description provided for @place_on_day.
  ///
  /// In en, this message translates to:
  /// **'Place on a day'**
  String get place_on_day;

  /// No description provided for @day_add_after.
  ///
  /// In en, this message translates to:
  /// **'Add a day after this'**
  String get day_add_after;

  /// No description provided for @day_remove.
  ///
  /// In en, this message translates to:
  /// **'Remove this day'**
  String get day_remove;

  /// No description provided for @day_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear this day'**
  String get day_clear;

  /// No description provided for @day_copy.
  ///
  /// In en, this message translates to:
  /// **'Copy this day'**
  String get day_copy;

  /// No description provided for @day_note.
  ///
  /// In en, this message translates to:
  /// **'Day note'**
  String get day_note;

  /// No description provided for @day_note_hint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Regroup for lunch at 13:00'**
  String get day_note_hint;

  /// No description provided for @add_day.
  ///
  /// In en, this message translates to:
  /// **'Add a day'**
  String get add_day;

  /// No description provided for @view_as.
  ///
  /// In en, this message translates to:
  /// **'View as'**
  String get view_as;

  /// No description provided for @budget_spent_of.
  ///
  /// In en, this message translates to:
  /// **'{total} of {budget}'**
  String budget_spent_of(String total, String budget);

  /// No description provided for @budget_left.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String budget_left(String amount);

  /// No description provided for @budget_over.
  ///
  /// In en, this message translates to:
  /// **'{amount} over budget'**
  String budget_over(String amount);

  /// No description provided for @cost_split.
  ///
  /// In en, this message translates to:
  /// **'Who pays what'**
  String get cost_split;

  /// No description provided for @cost_split_hint.
  ///
  /// In en, this message translates to:
  /// **'Each person’s own activities, plus an equal share of stays and transport.'**
  String get cost_split_hint;

  /// No description provided for @where_it_goes.
  ///
  /// In en, this message translates to:
  /// **'Where it goes'**
  String get where_it_goes;

  /// No description provided for @needs_attention.
  ///
  /// In en, this message translates to:
  /// **'Needs attention'**
  String get needs_attention;

  /// No description provided for @n_to_fix.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 thing to fix} other{{count} things to fix}}'**
  String n_to_fix(int count);

  /// No description provided for @issue_no_participants.
  ///
  /// In en, this message translates to:
  /// **'{item}: nobody is going.'**
  String issue_no_participants(String item);

  /// No description provided for @issue_min_age.
  ///
  /// In en, this message translates to:
  /// **'{item}: {traveller} is under the minimum age ({age}+).'**
  String issue_min_age(String item, String traveller, int age);

  /// No description provided for @issue_min_pax.
  ///
  /// In en, this message translates to:
  /// **'{item} needs at least {min} people. You have {actual} going.'**
  String issue_min_pax(String item, int min, int actual);

  /// No description provided for @issue_max_pax.
  ///
  /// In en, this message translates to:
  /// **'{item} takes at most {max} people. You have {actual} going.'**
  String issue_max_pax(String item, int max, int actual);

  /// No description provided for @issue_vehicle.
  ///
  /// In en, this message translates to:
  /// **'{item}: the vehicle seats {seats}, but {count} are riding.'**
  String issue_vehicle(String item, int seats, int count);

  /// No description provided for @issue_overlap.
  ///
  /// In en, this message translates to:
  /// **'{traveller} is down for both {a} and {b} at the same time.'**
  String issue_overlap(String traveller, String a, String b);

  /// No description provided for @issue_over_budget.
  ///
  /// In en, this message translates to:
  /// **'Over budget by {amount}.'**
  String issue_over_budget(String amount);

  /// No description provided for @issue_long_day.
  ///
  /// In en, this message translates to:
  /// **'{traveller} has {hours} hours of activities on Day {day}.'**
  String issue_long_day(String traveller, int hours, int day);

  /// No description provided for @issue_nothing_planned.
  ///
  /// In en, this message translates to:
  /// **'{traveller} has nothing planned on Day {day}.'**
  String issue_nothing_planned(String traveller, int day);

  /// No description provided for @issue_empty_day.
  ///
  /// In en, this message translates to:
  /// **'Day {day} is empty.'**
  String issue_empty_day(int day);

  /// No description provided for @issue_stay_gap.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 night has} other{{count} nights have}} no stay.'**
  String issue_stay_gap(int count);

  /// No description provided for @change_stay.
  ///
  /// In en, this message translates to:
  /// **'Change stay'**
  String get change_stay;

  /// No description provided for @choose_stay.
  ///
  /// In en, this message translates to:
  /// **'Choose a stay'**
  String get choose_stay;

  /// No description provided for @no_stay.
  ///
  /// In en, this message translates to:
  /// **'No stay yet'**
  String get no_stay;

  /// No description provided for @n_rooms.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 room} other{{count} rooms}}'**
  String n_rooms(int count);

  /// No description provided for @save_plan.
  ///
  /// In en, this message translates to:
  /// **'Save plan'**
  String get save_plan;

  /// No description provided for @plan_saved.
  ///
  /// In en, this message translates to:
  /// **'Saved to your trips'**
  String get plan_saved;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @redo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get redo;

  /// No description provided for @reset_plan.
  ///
  /// In en, this message translates to:
  /// **'Reset to Tanova’s plan'**
  String get reset_plan;

  /// No description provided for @booked_changes_note.
  ///
  /// In en, this message translates to:
  /// **'Changes to a booked trip are confirmed by LuxSav.'**
  String get booked_changes_note;

  /// No description provided for @finished_readonly.
  ///
  /// In en, this message translates to:
  /// **'This trip has finished, so it can’t be edited.'**
  String get finished_readonly;

  /// No description provided for @add_sheet_title.
  ///
  /// In en, this message translates to:
  /// **'Add to Day {n} · {slot}'**
  String add_sheet_title(int n, String slot);

  /// No description provided for @search_activities.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search_activities;

  /// No description provided for @tab_all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get tab_all;

  /// No description provided for @add_n.
  ///
  /// In en, this message translates to:
  /// **'Add {count}'**
  String add_n(int count);

  /// No description provided for @for_who.
  ///
  /// In en, this message translates to:
  /// **'For'**
  String get for_who;

  /// No description provided for @fit_fits_slot.
  ///
  /// In en, this message translates to:
  /// **'Fits {slot}'**
  String fit_fits_slot(String slot);

  /// No description provided for @fit_fills_day.
  ///
  /// In en, this message translates to:
  /// **'Fills the day'**
  String get fit_fills_day;

  /// No description provided for @fit_already.
  ///
  /// In en, this message translates to:
  /// **'Already in this trip'**
  String get fit_already;

  /// No description provided for @fit_over_budget.
  ///
  /// In en, this message translates to:
  /// **'Over budget by {amount}'**
  String fit_over_budget(String amount);

  /// No description provided for @fit_clash.
  ///
  /// In en, this message translates to:
  /// **'Clashes with {name}'**
  String fit_clash(String name);

  /// No description provided for @fit_under_age.
  ///
  /// In en, this message translates to:
  /// **'Not for {name} ({age}+)'**
  String fit_under_age(String name, int age);

  /// No description provided for @fit_group_size.
  ///
  /// In en, this message translates to:
  /// **'Needs {min}–{max} people'**
  String fit_group_size(int min, int max);

  /// No description provided for @fit_vehicle.
  ///
  /// In en, this message translates to:
  /// **'Too small for the group'**
  String get fit_vehicle;

  /// No description provided for @nothing_to_add.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get nothing_to_add;

  /// No description provided for @removed_item.
  ///
  /// In en, this message translates to:
  /// **'Removed {name}'**
  String removed_item(String name);

  /// No description provided for @move_to_title.
  ///
  /// In en, this message translates to:
  /// **'Move to'**
  String get move_to_title;

  /// No description provided for @add_to_trip.
  ///
  /// In en, this message translates to:
  /// **'Add to trip'**
  String get add_to_trip;

  /// No description provided for @choose_trip.
  ///
  /// In en, this message translates to:
  /// **'Which trip?'**
  String get choose_trip;

  /// No description provided for @decide_later.
  ///
  /// In en, this message translates to:
  /// **'Decide later'**
  String get decide_later;

  /// No description provided for @use_as_stay.
  ///
  /// In en, this message translates to:
  /// **'Use as your stay'**
  String get use_as_stay;

  /// No description provided for @which_day.
  ///
  /// In en, this message translates to:
  /// **'Which day?'**
  String get which_day;

  /// No description provided for @when_label.
  ///
  /// In en, this message translates to:
  /// **'When?'**
  String get when_label;

  /// No description provided for @added_to_day.
  ///
  /// In en, this message translates to:
  /// **'Added to Day {n}'**
  String added_to_day(int n);

  /// No description provided for @added_to_unscheduled.
  ///
  /// In en, this message translates to:
  /// **'Saved for later'**
  String get added_to_unscheduled;

  /// No description provided for @stay_updated.
  ///
  /// In en, this message translates to:
  /// **'Stay updated'**
  String get stay_updated;

  /// No description provided for @view_action.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get view_action;

  /// No description provided for @no_trip_here.
  ///
  /// In en, this message translates to:
  /// **'You don’t have a trip to {destination} yet.'**
  String no_trip_here(String destination);

  /// No description provided for @start_day_plan.
  ///
  /// In en, this message translates to:
  /// **'Start a plan for this day'**
  String get start_day_plan;

  /// No description provided for @plan_started.
  ///
  /// In en, this message translates to:
  /// **'Plan started'**
  String get plan_started;

  /// No description provided for @lead_time_note.
  ///
  /// In en, this message translates to:
  /// **'Starts {time}'**
  String lead_time_note(String time);

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @total_label.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total_label;

  /// No description provided for @share_of_total.
  ///
  /// In en, this message translates to:
  /// **'{name}’s share'**
  String share_of_total(String name);

  /// No description provided for @edit_budget.
  ///
  /// In en, this message translates to:
  /// **'Edit budget'**
  String get edit_budget;

  /// No description provided for @budget_optional_hint.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for no budget'**
  String get budget_optional_hint;

  /// No description provided for @unsaved_plan_hint.
  ///
  /// In en, this message translates to:
  /// **'Save this plan to keep your changes.'**
  String get unsaved_plan_hint;

  /// No description provided for @booked_ref.
  ///
  /// In en, this message translates to:
  /// **'Booked · {ref}'**
  String booked_ref(String ref);

  /// No description provided for @status_draft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get status_draft;

  /// No description provided for @status_booked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get status_booked;

  /// No description provided for @style_balanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get style_balanced;

  /// No description provided for @style_value.
  ///
  /// In en, this message translates to:
  /// **'Best value'**
  String get style_value;

  /// No description provided for @style_adventure.
  ///
  /// In en, this message translates to:
  /// **'Adventure'**
  String get style_adventure;

  /// No description provided for @style_relaxed.
  ///
  /// In en, this message translates to:
  /// **'Relaxed'**
  String get style_relaxed;

  /// No description provided for @style_explorer.
  ///
  /// In en, this message translates to:
  /// **'Explorer'**
  String get style_explorer;

  /// No description provided for @trim_to_budget.
  ///
  /// In en, this message translates to:
  /// **'Trim to budget'**
  String get trim_to_budget;

  /// No description provided for @replan_rest.
  ///
  /// In en, this message translates to:
  /// **'Re-plan around what’s locked'**
  String get replan_rest;

  /// No description provided for @replan_hint.
  ///
  /// In en, this message translates to:
  /// **'Locked activities stay put. Tanova plans the rest again.'**
  String get replan_hint;

  /// No description provided for @suggest_something.
  ///
  /// In en, this message translates to:
  /// **'Find something'**
  String get suggest_something;

  /// No description provided for @share_itinerary.
  ///
  /// In en, this message translates to:
  /// **'Copy itinerary'**
  String get share_itinerary;

  /// No description provided for @itinerary_copied.
  ///
  /// In en, this message translates to:
  /// **'Itinerary copied'**
  String get itinerary_copied;

  /// No description provided for @ask_tanova.
  ///
  /// In en, this message translates to:
  /// **'Ask Tanova'**
  String get ask_tanova;

  /// No description provided for @compare.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get compare;

  /// No description provided for @compare_n.
  ///
  /// In en, this message translates to:
  /// **'Compare {count}'**
  String compare_n(int count);

  /// No description provided for @compare_pick.
  ///
  /// In en, this message translates to:
  /// **'Pick two or three options to compare.'**
  String get compare_pick;

  /// No description provided for @highlights.
  ///
  /// In en, this message translates to:
  /// **'Highlights'**
  String get highlights;

  /// No description provided for @trip_length.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get trip_length;

  /// No description provided for @plan_first_trip.
  ///
  /// In en, this message translates to:
  /// **'Plan my first trip'**
  String get plan_first_trip;

  /// No description provided for @browse_first.
  ///
  /// In en, this message translates to:
  /// **'Browse first'**
  String get browse_first;

  /// No description provided for @welcome_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell Tanova where, when and who’s coming, and it builds the whole trip around you.'**
  String get welcome_subtitle;

  /// No description provided for @skip_label.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip_label;

  /// No description provided for @next_label.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next_label;

  /// No description provided for @back_label.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back_label;

  /// No description provided for @pers_who.
  ///
  /// In en, this message translates to:
  /// **'Who do you usually travel with?'**
  String get pers_who;

  /// No description provided for @group_solo.
  ///
  /// In en, this message translates to:
  /// **'Just me'**
  String get group_solo;

  /// No description provided for @group_couple.
  ///
  /// In en, this message translates to:
  /// **'The two of us'**
  String get group_couple;

  /// No description provided for @group_family.
  ///
  /// In en, this message translates to:
  /// **'Family with kids'**
  String get group_family;

  /// No description provided for @group_friends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get group_friends;

  /// No description provided for @pers_love.
  ///
  /// In en, this message translates to:
  /// **'What do you love?'**
  String get pers_love;

  /// No description provided for @int_safari.
  ///
  /// In en, this message translates to:
  /// **'Safari'**
  String get int_safari;

  /// No description provided for @int_adventure.
  ///
  /// In en, this message translates to:
  /// **'Adventure'**
  String get int_adventure;

  /// No description provided for @int_beach.
  ///
  /// In en, this message translates to:
  /// **'Beach and sea'**
  String get int_beach;

  /// No description provided for @int_culture.
  ///
  /// In en, this message translates to:
  /// **'Culture'**
  String get int_culture;

  /// No description provided for @int_food.
  ///
  /// In en, this message translates to:
  /// **'Food and wine'**
  String get int_food;

  /// No description provided for @int_relaxing.
  ///
  /// In en, this message translates to:
  /// **'Relaxing'**
  String get int_relaxing;

  /// No description provided for @pers_pace.
  ///
  /// In en, this message translates to:
  /// **'How do you like to travel?'**
  String get pers_pace;

  /// No description provided for @pace_relaxed.
  ///
  /// In en, this message translates to:
  /// **'Relaxed'**
  String get pace_relaxed;

  /// No description provided for @pace_relaxed_desc.
  ///
  /// In en, this message translates to:
  /// **'A little each day, and time to breathe.'**
  String get pace_relaxed_desc;

  /// No description provided for @pace_balanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get pace_balanced;

  /// No description provided for @pace_balanced_desc.
  ///
  /// In en, this message translates to:
  /// **'A good mix of doing and resting.'**
  String get pace_balanced_desc;

  /// No description provided for @pace_packed.
  ///
  /// In en, this message translates to:
  /// **'Packed'**
  String get pace_packed;

  /// No description provided for @pace_packed_desc.
  ///
  /// In en, this message translates to:
  /// **'See and do as much as possible.'**
  String get pace_packed_desc;

  /// No description provided for @pers_done.
  ///
  /// In en, this message translates to:
  /// **'Start planning'**
  String get pers_done;

  /// No description provided for @auth_title.
  ///
  /// In en, this message translates to:
  /// **'Log in or sign up'**
  String get auth_title;

  /// No description provided for @auth_reason_save.
  ///
  /// In en, this message translates to:
  /// **'Sign in to save your trip.'**
  String get auth_reason_save;

  /// No description provided for @auth_reason_book.
  ///
  /// In en, this message translates to:
  /// **'Sign in to book your trip.'**
  String get auth_reason_book;

  /// No description provided for @auth_reason_wallet.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your vouchers.'**
  String get auth_reason_wallet;

  /// No description provided for @country_code_label.
  ///
  /// In en, this message translates to:
  /// **'Country code'**
  String get country_code_label;

  /// No description provided for @use_passkey.
  ///
  /// In en, this message translates to:
  /// **'Use a passkey'**
  String get use_passkey;

  /// No description provided for @code_wrong.
  ///
  /// In en, this message translates to:
  /// **'That code isn’t right. Check it and try again.'**
  String get code_wrong;

  /// No description provided for @code_expired.
  ///
  /// In en, this message translates to:
  /// **'That code has expired.'**
  String get code_expired;

  /// No description provided for @code_locked.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Send a new code to try again.'**
  String get code_locked;

  /// No description provided for @send_new_code.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get send_new_code;

  /// No description provided for @change_contact.
  ///
  /// In en, this message translates to:
  /// **'Wrong number or email? Change it'**
  String get change_contact;

  /// No description provided for @about_you_title.
  ///
  /// In en, this message translates to:
  /// **'Nice to meet you'**
  String get about_you_title;

  /// No description provided for @marketing_optin.
  ///
  /// In en, this message translates to:
  /// **'Send me trip ideas and offers. I can stop any time.'**
  String get marketing_optin;

  /// No description provided for @biometrics_title.
  ///
  /// In en, this message translates to:
  /// **'Turn on Face ID?'**
  String get biometrics_title;

  /// No description provided for @biometrics_body.
  ///
  /// In en, this message translates to:
  /// **'Open LuxSav and your vouchers without waiting for a code next time.'**
  String get biometrics_body;

  /// No description provided for @turn_on.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turn_on;

  /// No description provided for @not_now.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get not_now;

  /// No description provided for @kept_your_stuff.
  ///
  /// In en, this message translates to:
  /// **'Kept {drafts, plural, =1{1 draft} other{{drafts} drafts}} and {saved, plural, =1{1 saved place} other{{saved} saved places}}.'**
  String kept_your_stuff(int drafts, int saved);

  /// No description provided for @passkey_label.
  ///
  /// In en, this message translates to:
  /// **'Passkey'**
  String get passkey_label;

  /// No description provided for @face_id_label.
  ///
  /// In en, this message translates to:
  /// **'Face ID'**
  String get face_id_label;

  /// No description provided for @marketing_label.
  ///
  /// In en, this message translates to:
  /// **'Trip ideas and offers'**
  String get marketing_label;

  /// No description provided for @delete_account.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get delete_account;

  /// No description provided for @delete_account_title.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get delete_account_title;

  /// No description provided for @delete_account_body.
  ///
  /// In en, this message translates to:
  /// **'This removes your profile, saved places, companions and trips from this phone. It can’t be undone.'**
  String get delete_account_body;

  /// No description provided for @delete_confirm.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get delete_confirm;

  /// No description provided for @signed_in_as.
  ///
  /// In en, this message translates to:
  /// **'Signed in as'**
  String get signed_in_as;

  /// No description provided for @notif_title.
  ///
  /// In en, this message translates to:
  /// **'Stay in the loop'**
  String get notif_title;

  /// No description provided for @notif_body.
  ///
  /// In en, this message translates to:
  /// **'Get a heads-up about pick-up times and changes to your trip. Nothing else.'**
  String get notif_body;

  /// No description provided for @allow_notifications.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get allow_notifications;

  /// No description provided for @nu_morning_h.
  ///
  /// In en, this message translates to:
  /// **'Plan your day in {city}'**
  String nu_morning_h(String city);

  /// No description provided for @nu_afternoon_h.
  ///
  /// In en, this message translates to:
  /// **'Need an excursion in {city}, today?'**
  String nu_afternoon_h(String city);

  /// No description provided for @nu_afternoon_cta.
  ///
  /// In en, this message translates to:
  /// **'Plan my afternoon'**
  String get nu_afternoon_cta;

  /// No description provided for @nu_late_h.
  ///
  /// In en, this message translates to:
  /// **'Still time for an excursion in {city}?'**
  String nu_late_h(String city);

  /// No description provided for @nu_late_cta.
  ///
  /// In en, this message translates to:
  /// **'Plan the rest of today'**
  String get nu_late_cta;

  /// No description provided for @nu_evening_h.
  ///
  /// In en, this message translates to:
  /// **'Tonight in {city}?'**
  String nu_evening_h(String city);

  /// No description provided for @nu_evening_cta.
  ///
  /// In en, this message translates to:
  /// **'Plan my evening'**
  String get nu_evening_cta;

  /// No description provided for @nu_tomorrow_h.
  ///
  /// In en, this message translates to:
  /// **'Plan tomorrow in {city}'**
  String nu_tomorrow_h(String city);

  /// No description provided for @nu_tomorrow_cta.
  ///
  /// In en, this message translates to:
  /// **'Plan tomorrow'**
  String get nu_tomorrow_cta;

  /// No description provided for @nu_rain_h.
  ///
  /// In en, this message translates to:
  /// **'Rain in {city}? Here are dry ideas.'**
  String nu_rain_h(String city);

  /// No description provided for @nu_rain_cta.
  ///
  /// In en, this message translates to:
  /// **'Plan a dry day'**
  String get nu_rain_cta;

  /// No description provided for @nu_heat_h.
  ///
  /// In en, this message translates to:
  /// **'Hot in {city}? Get out on the water.'**
  String nu_heat_h(String city);

  /// No description provided for @nu_heat_cta.
  ///
  /// In en, this message translates to:
  /// **'Plan a cool day'**
  String get nu_heat_cta;

  /// No description provided for @nu_cold_h.
  ///
  /// In en, this message translates to:
  /// **'Chilly in {city}? Warm, indoor picks.'**
  String nu_cold_h(String city);

  /// No description provided for @nu_cold_cta.
  ///
  /// In en, this message translates to:
  /// **'Plan a warm day'**
  String get nu_cold_cta;

  /// No description provided for @nu_storm_h.
  ///
  /// In en, this message translates to:
  /// **'Storms in {city}. Indoor ideas, or wait it out.'**
  String nu_storm_h(String city);

  /// No description provided for @nu_storm_cta.
  ///
  /// In en, this message translates to:
  /// **'Plan an indoor day'**
  String get nu_storm_cta;

  /// No description provided for @nu_dur_hm.
  ///
  /// In en, this message translates to:
  /// **'{h} h {m} min'**
  String nu_dur_hm(int h, int m);

  /// No description provided for @nu_dur_h.
  ///
  /// In en, this message translates to:
  /// **'{h} h'**
  String nu_dur_h(int h);

  /// No description provided for @nu_dur_m.
  ///
  /// In en, this message translates to:
  /// **'{m} min'**
  String nu_dur_m(int m);

  /// No description provided for @wx_sunny.
  ///
  /// In en, this message translates to:
  /// **'Sunny'**
  String get wx_sunny;

  /// No description provided for @wx_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get wx_clear;

  /// No description provided for @wx_partly_cloudy.
  ///
  /// In en, this message translates to:
  /// **'Partly cloudy'**
  String get wx_partly_cloudy;

  /// No description provided for @wx_cloudy.
  ///
  /// In en, this message translates to:
  /// **'Cloudy'**
  String get wx_cloudy;

  /// No description provided for @wx_foggy.
  ///
  /// In en, this message translates to:
  /// **'Foggy'**
  String get wx_foggy;

  /// No description provided for @wx_rainy.
  ///
  /// In en, this message translates to:
  /// **'Rain'**
  String get wx_rainy;

  /// No description provided for @wx_snowy.
  ///
  /// In en, this message translates to:
  /// **'Snow'**
  String get wx_snowy;

  /// No description provided for @wx_stormy.
  ///
  /// In en, this message translates to:
  /// **'Thunderstorms'**
  String get wx_stormy;

  /// No description provided for @wx_feels_hilo.
  ///
  /// In en, this message translates to:
  /// **'Feels {feels}° · H {hi}° · L {lo}°'**
  String wx_feels_hilo(int feels, int hi, int lo);

  /// No description provided for @wx_wind.
  ///
  /// In en, this message translates to:
  /// **'Wind {kph} km/h'**
  String wx_wind(int kph);

  /// No description provided for @wx_rain_chance.
  ///
  /// In en, this message translates to:
  /// **'{p}% chance of rain'**
  String wx_rain_chance(int p);

  /// No description provided for @nu_why_outdoor.
  ///
  /// In en, this message translates to:
  /// **'Good conditions for getting out and about.'**
  String get nu_why_outdoor;

  /// No description provided for @nu_why_rain.
  ///
  /// In en, this message translates to:
  /// **'Indoors while it rains: aquariums, museums, tastings.'**
  String get nu_why_rain;

  /// No description provided for @nu_why_heat.
  ///
  /// In en, this message translates to:
  /// **'On the water while it’s hot: cruises, rivers, pools.'**
  String get nu_why_heat;

  /// No description provided for @nu_why_cold.
  ///
  /// In en, this message translates to:
  /// **'Warm and indoors while it’s cold.'**
  String get nu_why_cold;

  /// No description provided for @nu_why_storm.
  ///
  /// In en, this message translates to:
  /// **'Storms about. Stay under cover.'**
  String get nu_why_storm;

  /// No description provided for @pick_rain.
  ///
  /// In en, this message translates to:
  /// **'Indoors while it rains'**
  String get pick_rain;

  /// No description provided for @pick_cold.
  ///
  /// In en, this message translates to:
  /// **'Warm and indoors'**
  String get pick_cold;

  /// No description provided for @pick_heat.
  ///
  /// In en, this message translates to:
  /// **'On the water in the heat'**
  String get pick_heat;

  /// No description provided for @pick_sunset.
  ///
  /// In en, this message translates to:
  /// **'Best around sunset'**
  String get pick_sunset;

  /// No description provided for @pick_fits_time.
  ///
  /// In en, this message translates to:
  /// **'Fits the time you have'**
  String get pick_fits_time;

  /// No description provided for @pick_interest.
  ///
  /// In en, this message translates to:
  /// **'Matches what you love'**
  String get pick_interest;

  /// No description provided for @pick_near.
  ///
  /// In en, this message translates to:
  /// **'Close by'**
  String get pick_near;

  /// No description provided for @nu_see_all.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get nu_see_all;

  /// No description provided for @nu_where_title.
  ///
  /// In en, this message translates to:
  /// **'Where are you today?'**
  String get nu_where_title;

  /// No description provided for @nu_where_body.
  ///
  /// In en, this message translates to:
  /// **'We only use your location to find what’s near you. It isn’t stored.'**
  String get nu_where_body;

  /// No description provided for @nu_use_location.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get nu_use_location;

  /// No description provided for @nu_choose_place.
  ///
  /// In en, this message translates to:
  /// **'Or choose where you are'**
  String get nu_choose_place;

  /// No description provided for @nu_denied_body.
  ///
  /// In en, this message translates to:
  /// **'Location is off for LuxSav. Choose where you are, or turn it on in settings.'**
  String get nu_denied_body;

  /// No description provided for @nu_open_settings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get nu_open_settings;

  /// No description provided for @nu_far_title.
  ///
  /// In en, this message translates to:
  /// **'Not in a LuxSav destination yet'**
  String get nu_far_title;

  /// No description provided for @nu_far_body.
  ///
  /// In en, this message translates to:
  /// **'Planning a trip? {city} is {temp}° and {cond}.'**
  String nu_far_body(String city, int temp, String cond);

  /// No description provided for @nu_far_cta.
  ///
  /// In en, this message translates to:
  /// **'Plan a trip'**
  String get nu_far_cta;

  /// No description provided for @nu_no_weather.
  ///
  /// In en, this message translates to:
  /// **'Weather isn’t available right now.'**
  String get nu_no_weather;

  /// No description provided for @nu_updated_ago.
  ///
  /// In en, this message translates to:
  /// **'Updated {ago} ago'**
  String nu_updated_ago(String ago);

  /// No description provided for @nu_try_again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get nu_try_again;

  /// No description provided for @nu_place_time.
  ///
  /// In en, this message translates to:
  /// **'{city} time'**
  String nu_place_time(String city);

  /// No description provided for @nu_today_in.
  ///
  /// In en, this message translates to:
  /// **'Today in {city}'**
  String nu_today_in(String city);

  /// No description provided for @nu_next_up.
  ///
  /// In en, this message translates to:
  /// **'Next up · {time}'**
  String nu_next_up(String time);

  /// No description provided for @nu_change_place.
  ///
  /// In en, this message translates to:
  /// **'Change place'**
  String get nu_change_place;

  /// No description provided for @dp_title.
  ///
  /// In en, this message translates to:
  /// **'Plan my day'**
  String get dp_title;

  /// No description provided for @dp_day_label.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get dp_day_label;

  /// No description provided for @dp_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dp_today;

  /// No description provided for @dp_tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get dp_tomorrow;

  /// No description provided for @dp_when_label.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get dp_when_label;

  /// No description provided for @dp_when_now.
  ///
  /// In en, this message translates to:
  /// **'From now'**
  String get dp_when_now;

  /// No description provided for @dp_when_anytime.
  ///
  /// In en, this message translates to:
  /// **'Any time'**
  String get dp_when_anytime;

  /// No description provided for @dp_when_morning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get dp_when_morning;

  /// No description provided for @dp_when_afternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get dp_when_afternoon;

  /// No description provided for @dp_when_full.
  ///
  /// In en, this message translates to:
  /// **'Full day'**
  String get dp_when_full;

  /// No description provided for @dp_when_past.
  ///
  /// In en, this message translates to:
  /// **'{when}, already past'**
  String dp_when_past(String when);

  /// No description provided for @dp_who_label.
  ///
  /// In en, this message translates to:
  /// **'Who’s going'**
  String get dp_who_label;

  /// No description provided for @dp_vibe_label.
  ///
  /// In en, this message translates to:
  /// **'What you like'**
  String get dp_vibe_label;

  /// No description provided for @dp_vibe_hint.
  ///
  /// In en, this message translates to:
  /// **'Pick a few, or none.'**
  String get dp_vibe_hint;

  /// No description provided for @dp_budget_label.
  ///
  /// In en, this message translates to:
  /// **'Budget for the group'**
  String get dp_budget_label;

  /// No description provided for @dp_budget_optional.
  ///
  /// In en, this message translates to:
  /// **'Optional. Leave empty for no limit.'**
  String get dp_budget_optional;

  /// No description provided for @dp_build.
  ///
  /// In en, this message translates to:
  /// **'Build my day'**
  String get dp_build;

  /// No description provided for @dp_no_weather.
  ///
  /// In en, this message translates to:
  /// **'We need the weather to plan a day. Try again in a moment.'**
  String get dp_no_weather;

  /// No description provided for @dp_building_1.
  ///
  /// In en, this message translates to:
  /// **'Checking the weather in {city}…'**
  String dp_building_1(String city);

  /// No description provided for @dp_building_2.
  ///
  /// In en, this message translates to:
  /// **'Picking things that fit your time…'**
  String get dp_building_2;

  /// No description provided for @dp_building_3.
  ///
  /// In en, this message translates to:
  /// **'Working out the travel between them…'**
  String get dp_building_3;

  /// No description provided for @dp_options_h.
  ///
  /// In en, this message translates to:
  /// **'Ways to spend your day'**
  String get dp_options_h;

  /// No description provided for @dp_options_sub.
  ///
  /// In en, this message translates to:
  /// **'Chosen for the weather and the time left in {city}.'**
  String dp_options_sub(String city);

  /// No description provided for @dp_style_best.
  ///
  /// In en, this message translates to:
  /// **'Best fit'**
  String get dp_style_best;

  /// No description provided for @dp_style_easy.
  ///
  /// In en, this message translates to:
  /// **'Easiest'**
  String get dp_style_easy;

  /// No description provided for @dp_style_adv.
  ///
  /// In en, this message translates to:
  /// **'Adventurous'**
  String get dp_style_adv;

  /// No description provided for @dp_total_for.
  ///
  /// In en, this message translates to:
  /// **'{total} for {count, plural, =1{1 person} other{{count} people}}'**
  String dp_total_for(String total, int count);

  /// No description provided for @dp_travel_min.
  ///
  /// In en, this message translates to:
  /// **'{m} min travel'**
  String dp_travel_min(int m);

  /// No description provided for @dp_travel_unknown.
  ///
  /// In en, this message translates to:
  /// **'Allow time between stops'**
  String get dp_travel_unknown;

  /// No description provided for @dp_stops_n.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 stop} other{{count} stops}}'**
  String dp_stops_n(int count);

  /// No description provided for @dp_rain_likely.
  ///
  /// In en, this message translates to:
  /// **'Rain likely'**
  String get dp_rain_likely;

  /// No description provided for @dp_none_h.
  ///
  /// In en, this message translates to:
  /// **'Nothing fits that time'**
  String get dp_none_h;

  /// No description provided for @dp_none_body.
  ///
  /// In en, this message translates to:
  /// **'Try another part of the day, or plan tomorrow.'**
  String get dp_none_body;

  /// No description provided for @dp_change_time.
  ///
  /// In en, this message translates to:
  /// **'Change the time'**
  String get dp_change_time;

  /// No description provided for @dp_plan_tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Plan tomorrow'**
  String get dp_plan_tomorrow;

  /// No description provided for @dp_title_today_rest.
  ///
  /// In en, this message translates to:
  /// **'Rest of today in {city}'**
  String dp_title_today_rest(String city);

  /// No description provided for @dp_title_today_morning.
  ///
  /// In en, this message translates to:
  /// **'This morning in {city}'**
  String dp_title_today_morning(String city);

  /// No description provided for @dp_title_today_afternoon.
  ///
  /// In en, this message translates to:
  /// **'This afternoon in {city}'**
  String dp_title_today_afternoon(String city);

  /// No description provided for @dp_title_today_full.
  ///
  /// In en, this message translates to:
  /// **'Today in {city}'**
  String dp_title_today_full(String city);

  /// No description provided for @dp_title_tom_rest.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow in {city}'**
  String dp_title_tom_rest(String city);

  /// No description provided for @dp_title_tom_morning.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow morning in {city}'**
  String dp_title_tom_morning(String city);

  /// No description provided for @dp_title_tom_afternoon.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow afternoon in {city}'**
  String dp_title_tom_afternoon(String city);

  /// No description provided for @dp_title_tom_full.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow, all day in {city}'**
  String dp_title_tom_full(String city);

  /// No description provided for @dp_map_label.
  ///
  /// In en, this message translates to:
  /// **'Map of your day, {count, plural, =1{1 stop} other{{count} stops}}'**
  String dp_map_label(int count);

  /// No description provided for @dp_route.
  ///
  /// In en, this message translates to:
  /// **'Your route'**
  String get dp_route;

  /// No description provided for @dp_travel_drive.
  ///
  /// In en, this message translates to:
  /// **'≈ {m} min by car'**
  String dp_travel_drive(int m);

  /// No description provided for @dp_travel_walk.
  ///
  /// In en, this message translates to:
  /// **'≈ {m} min on foot'**
  String dp_travel_walk(int m);

  /// No description provided for @dp_swap_indoor.
  ///
  /// In en, this message translates to:
  /// **'Swap for an indoor option'**
  String get dp_swap_indoor;

  /// No description provided for @dp_swapped_indoor.
  ///
  /// In en, this message translates to:
  /// **'Swapped for {name}'**
  String dp_swapped_indoor(String name);

  /// No description provided for @dp_no_indoor.
  ///
  /// In en, this message translates to:
  /// **'No indoor option fits this time.'**
  String get dp_no_indoor;

  /// No description provided for @dp_rain_at.
  ///
  /// In en, this message translates to:
  /// **'Rain chance {p}% around this time.'**
  String dp_rain_at(int p);

  /// No description provided for @dp_no_positions.
  ///
  /// In en, this message translates to:
  /// **'Map pins arrive with live data. Times here are estimates.'**
  String get dp_no_positions;

  /// No description provided for @dp_show_on_map.
  ///
  /// In en, this message translates to:
  /// **'Show on map'**
  String get dp_show_on_map;

  /// No description provided for @nu_live_now.
  ///
  /// In en, this message translates to:
  /// **'Happening now · until {time}'**
  String nu_live_now(String time);

  /// No description provided for @nu_leave_by.
  ///
  /// In en, this message translates to:
  /// **'Leave by {time}'**
  String nu_leave_by(String time);

  /// No description provided for @nu_leave_by_travel.
  ///
  /// In en, this message translates to:
  /// **'Leave by {time} · {travel}'**
  String nu_leave_by_travel(String time, String travel);

  /// No description provided for @nu_directions.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get nu_directions;

  /// No description provided for @nu_voucher.
  ///
  /// In en, this message translates to:
  /// **'Voucher'**
  String get nu_voucher;

  /// No description provided for @nu_later.
  ///
  /// In en, this message translates to:
  /// **'Later: {time} {name}'**
  String nu_later(String time, String name);

  /// No description provided for @nu_day_done.
  ///
  /// In en, this message translates to:
  /// **'That’s everything for today. Enjoy your evening.'**
  String get nu_day_done;

  /// No description provided for @nu_live_rain.
  ///
  /// In en, this message translates to:
  /// **'Rain around this time ({p}%). Review your day?'**
  String nu_live_rain(int p);

  /// No description provided for @nu_review_day.
  ///
  /// In en, this message translates to:
  /// **'Review day'**
  String get nu_review_day;

  /// No description provided for @nu_no_voucher.
  ///
  /// In en, this message translates to:
  /// **'No voucher for this stop.'**
  String get nu_no_voucher;

  /// No description provided for @nu_close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get nu_close;

  /// No description provided for @hub_h.
  ///
  /// In en, this message translates to:
  /// **'What are we planning?'**
  String get hub_h;

  /// No description provided for @hub_plan_trip.
  ///
  /// In en, this message translates to:
  /// **'Plan a trip'**
  String get hub_plan_trip;

  /// No description provided for @hub_recent.
  ///
  /// In en, this message translates to:
  /// **'Recent plans'**
  String get hub_recent;

  /// No description provided for @meet_title.
  ///
  /// In en, this message translates to:
  /// **'Meet Tanova'**
  String get meet_title;

  /// No description provided for @meet_1.
  ///
  /// In en, this message translates to:
  /// **'Plans a day, or a whole trip, around the weather, the time and who’s coming.'**
  String get meet_1;

  /// No description provided for @meet_2.
  ///
  /// In en, this message translates to:
  /// **'Splits the group when you want to do different things, and keeps to your budget.'**
  String get meet_2;

  /// No description provided for @meet_3.
  ///
  /// In en, this message translates to:
  /// **'You’re always in charge: change anything, undo it, or just ask.'**
  String get meet_3;

  /// No description provided for @meet_start.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get meet_start;

  /// No description provided for @wx_hilo.
  ///
  /// In en, this message translates to:
  /// **'H {hi}° · L {lo}°'**
  String wx_hilo(int hi, int lo);

  /// No description provided for @day_add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get day_add;

  /// No description provided for @day_n_things.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing yet} =1{1 thing} other{{count} things}}'**
  String day_n_things(int count);

  /// No description provided for @day_open.
  ///
  /// In en, this message translates to:
  /// **'Show day'**
  String get day_open;

  /// No description provided for @day_close.
  ///
  /// In en, this message translates to:
  /// **'Hide day'**
  String get day_close;

  /// No description provided for @trip_where.
  ///
  /// In en, this message translates to:
  /// **'Where to?'**
  String get trip_where;

  /// No description provided for @trip_hint_incomplete.
  ///
  /// In en, this message translates to:
  /// **'Choose where and when to continue'**
  String get trip_hint_incomplete;

  /// No description provided for @trip_quick_budget.
  ///
  /// In en, this message translates to:
  /// **'Quick pick'**
  String get trip_quick_budget;

  /// No description provided for @nu_food_none.
  ///
  /// In en, this message translates to:
  /// **'No restaurants found close by.'**
  String get nu_food_none;

  /// No description provided for @nu_food_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load places. Check your connection.'**
  String get nu_food_failed;

  /// No description provided for @nu_kind_restaurant.
  ///
  /// In en, this message translates to:
  /// **'Restaurant'**
  String get nu_kind_restaurant;

  /// No description provided for @nu_kind_cafe.
  ///
  /// In en, this message translates to:
  /// **'Café'**
  String get nu_kind_cafe;

  /// No description provided for @nu_places_credit.
  ///
  /// In en, this message translates to:
  /// **'LuxSav’s own places come first. The others are not listed by LuxSav. Places © OpenStreetMap contributors'**
  String get nu_places_credit;

  /// No description provided for @wallet_add_google.
  ///
  /// In en, this message translates to:
  /// **'Add to Google Wallet'**
  String get wallet_add_google;

  /// No description provided for @wallet_add_apple.
  ///
  /// In en, this message translates to:
  /// **'Add to Apple Wallet'**
  String get wallet_add_apple;

  /// No description provided for @wallet_added_google.
  ///
  /// In en, this message translates to:
  /// **'In Google Wallet'**
  String get wallet_added_google;

  /// No description provided for @wallet_added_apple.
  ///
  /// In en, this message translates to:
  /// **'In Apple Wallet'**
  String get wallet_added_apple;

  /// No description provided for @wallet_add_all_google.
  ///
  /// In en, this message translates to:
  /// **'Add all to Google Wallet'**
  String get wallet_add_all_google;

  /// No description provided for @wallet_add_all_apple.
  ///
  /// In en, this message translates to:
  /// **'Add all to Apple Wallet'**
  String get wallet_add_all_apple;

  /// No description provided for @wallet_all_added_google.
  ///
  /// In en, this message translates to:
  /// **'All in Google Wallet'**
  String get wallet_all_added_google;

  /// No description provided for @wallet_all_added_apple.
  ///
  /// In en, this message translates to:
  /// **'All in Apple Wallet'**
  String get wallet_all_added_apple;

  /// No description provided for @wallet_show_code.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get wallet_show_code;

  /// No description provided for @wallet_copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get wallet_copy;

  /// No description provided for @wallet_share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get wallet_share;

  /// No description provided for @wallet_pdf_note.
  ///
  /// In en, this message translates to:
  /// **'Show this code at check-in. It works on paper or on a phone.'**
  String get wallet_pdf_note;

  /// No description provided for @wallet_ref_copied.
  ///
  /// In en, this message translates to:
  /// **'Reference copied'**
  String get wallet_ref_copied;

  /// No description provided for @wallet_preview_note.
  ///
  /// In en, this message translates to:
  /// **'Preview: the pass is created once LuxSav’s wallet service is connected.'**
  String get wallet_preview_note;

  /// No description provided for @wallet_stays.
  ///
  /// In en, this message translates to:
  /// **'Stays'**
  String get wallet_stays;

  /// No description provided for @wallet_scan_hint.
  ///
  /// In en, this message translates to:
  /// **'Show this code at the gate or the lodge.'**
  String get wallet_scan_hint;

  /// No description provided for @wallet_ticket.
  ///
  /// In en, this message translates to:
  /// **'Ticket'**
  String get wallet_ticket;

  /// No description provided for @wallet_all_trips.
  ///
  /// In en, this message translates to:
  /// **'All trips'**
  String get wallet_all_trips;

  /// No description provided for @wallet_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t add it to your wallet. Try again.'**
  String get wallet_failed;

  /// No description provided for @pick_start_day.
  ///
  /// In en, this message translates to:
  /// **'Pick your first day'**
  String get pick_start_day;

  /// No description provided for @pick_end_day.
  ///
  /// In en, this message translates to:
  /// **'Now pick your last day'**
  String get pick_end_day;

  /// No description provided for @from_label.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get from_label;

  /// No description provided for @to_label.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get to_label;

  /// No description provided for @confirm_dates.
  ///
  /// In en, this message translates to:
  /// **'Confirm dates'**
  String get confirm_dates;

  /// No description provided for @confirm_day.
  ///
  /// In en, this message translates to:
  /// **'Confirm day'**
  String get confirm_day;

  /// No description provided for @choose_time.
  ///
  /// In en, this message translates to:
  /// **'Choose a time'**
  String get choose_time;

  /// No description provided for @confirm_time.
  ///
  /// In en, this message translates to:
  /// **'Confirm time'**
  String get confirm_time;

  /// No description provided for @midday.
  ///
  /// In en, this message translates to:
  /// **'Midday'**
  String get midday;

  /// No description provided for @evening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get evening;

  /// No description provided for @nu_sunrise_line.
  ///
  /// In en, this message translates to:
  /// **'Sunrise {time}'**
  String nu_sunrise_line(String time);

  /// No description provided for @nu_sunset_line.
  ///
  /// In en, this message translates to:
  /// **'Sunset {time}'**
  String nu_sunset_line(String time);

  /// No description provided for @nu_full_board.
  ///
  /// In en, this message translates to:
  /// **'Full board'**
  String get nu_full_board;

  /// No description provided for @nu_package_nights.
  ///
  /// In en, this message translates to:
  /// **'{nights} nights · full board'**
  String nu_package_nights(int nights);

  /// No description provided for @notif_settings.
  ///
  /// In en, this message translates to:
  /// **'Notification settings'**
  String get notif_settings;

  /// No description provided for @notif_empty_title.
  ///
  /// In en, this message translates to:
  /// **'You’re all caught up'**
  String get notif_empty_title;

  /// No description provided for @notif_empty_body.
  ///
  /// In en, this message translates to:
  /// **'Trip updates, pickup reminders and offers will show up here.'**
  String get notif_empty_body;

  /// No description provided for @notif_mark_all_read.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get notif_mark_all_read;

  /// No description provided for @notif_clear_all.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get notif_clear_all;

  /// No description provided for @notif_today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get notif_today;

  /// No description provided for @notif_earlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get notif_earlier;

  /// No description provided for @notif_new.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get notif_new;

  /// No description provided for @notif_settings_intro.
  ///
  /// In en, this message translates to:
  /// **'Choose what Tanova tells you, and when.'**
  String get notif_settings_intro;

  /// No description provided for @notif_pref_trip_updates.
  ///
  /// In en, this message translates to:
  /// **'Trip updates'**
  String get notif_pref_trip_updates;

  /// No description provided for @notif_pref_bookings.
  ///
  /// In en, this message translates to:
  /// **'Booking confirmations'**
  String get notif_pref_bookings;

  /// No description provided for @notif_pref_pickup.
  ///
  /// In en, this message translates to:
  /// **'Reminders before pickup'**
  String get notif_pref_pickup;

  /// No description provided for @notif_pref_offers.
  ///
  /// In en, this message translates to:
  /// **'Offers and inspiration'**
  String get notif_pref_offers;

  /// No description provided for @saved_drafts_title.
  ///
  /// In en, this message translates to:
  /// **'Trip drafts'**
  String get saved_drafts_title;

  /// No description provided for @saved_drafts_sub.
  ///
  /// In en, this message translates to:
  /// **'Plans you haven’t booked yet'**
  String get saved_drafts_sub;

  /// No description provided for @saved_places_title.
  ///
  /// In en, this message translates to:
  /// **'Places and services'**
  String get saved_places_title;

  /// No description provided for @saved_import_trip.
  ///
  /// In en, this message translates to:
  /// **'Import a trip'**
  String get saved_import_trip;

  /// No description provided for @trips_empty_booked.
  ///
  /// In en, this message translates to:
  /// **'No booked trips yet'**
  String get trips_empty_booked;

  /// No description provided for @trips_empty_booked_hint.
  ///
  /// In en, this message translates to:
  /// **'Book a plan and it lands here. Drafts stay in Saved.'**
  String get trips_empty_booked_hint;

  /// No description provided for @trips_see_drafts.
  ///
  /// In en, this message translates to:
  /// **'See my drafts'**
  String get trips_see_drafts;

  /// No description provided for @draft_n_days.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1-day draft} other{{count}-day draft}}'**
  String draft_n_days(int count);

  /// No description provided for @plan_transport_title.
  ///
  /// In en, this message translates to:
  /// **'Getting about'**
  String get plan_transport_title;

  /// No description provided for @plan_transport_sub.
  ///
  /// In en, this message translates to:
  /// **'Transfers, or a car with or without a driver'**
  String get plan_transport_sub;

  /// No description provided for @transport_mode_transfer.
  ///
  /// In en, this message translates to:
  /// **'Simple transfers'**
  String get transport_mode_transfer;

  /// No description provided for @transport_mode_driver.
  ///
  /// In en, this message translates to:
  /// **'Car hire with driver'**
  String get transport_mode_driver;

  /// No description provided for @transport_mode_self.
  ///
  /// In en, this message translates to:
  /// **'Car hire, no driver'**
  String get transport_mode_self;

  /// No description provided for @transport_mode_transfer_sub.
  ///
  /// In en, this message translates to:
  /// **'Airport and activity pickups, one price each'**
  String get transport_mode_transfer_sub;

  /// No description provided for @transport_mode_driver_sub.
  ///
  /// In en, this message translates to:
  /// **'A driver and a car, fuel included'**
  String get transport_mode_driver_sub;

  /// No description provided for @transport_mode_self_sub.
  ///
  /// In en, this message translates to:
  /// **'A car for you to drive'**
  String get transport_mode_self_sub;

  /// No description provided for @transport_from_price.
  ///
  /// In en, this message translates to:
  /// **'From {price}'**
  String transport_from_price(String price);

  /// No description provided for @n_transfers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transfer} other{{count} transfers}}'**
  String n_transfers(int count);

  /// No description provided for @remove_transport.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove_transport;

  /// No description provided for @no_transport.
  ///
  /// In en, this message translates to:
  /// **'No transport yet'**
  String get no_transport;

  /// No description provided for @transport_group_other.
  ///
  /// In en, this message translates to:
  /// **'Passes and own transport'**
  String get transport_group_other;

  /// No description provided for @notif_n_new.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new} other{{count} new}}'**
  String notif_n_new(int count);

  /// No description provided for @notif_booking_title.
  ///
  /// In en, this message translates to:
  /// **'Booking confirmed'**
  String get notif_booking_title;

  /// No description provided for @notif_booking_body.
  ///
  /// In en, this message translates to:
  /// **'{title} is booked. Your reference is {reference}.'**
  String notif_booking_body(String title, String reference);

  /// No description provided for @notif_today_title.
  ///
  /// In en, this message translates to:
  /// **'Your trip to {city} starts today'**
  String notif_today_title(String city);

  /// No description provided for @notif_today_body.
  ///
  /// In en, this message translates to:
  /// **'Your vouchers are in Wallet, ready to show, even offline.'**
  String get notif_today_body;

  /// No description provided for @notif_soon_title.
  ///
  /// In en, this message translates to:
  /// **'{city} is {days, plural, =1{tomorrow} other{{days} days away}}'**
  String notif_soon_title(String city, int days);

  /// No description provided for @notif_soon_body.
  ///
  /// In en, this message translates to:
  /// **'Check your plan and pickup times, and have your vouchers to hand.'**
  String get notif_soon_body;

  /// No description provided for @notif_welcome_title.
  ///
  /// In en, this message translates to:
  /// **'Welcome to LuxSav'**
  String get notif_welcome_title;

  /// No description provided for @notif_welcome_body.
  ///
  /// In en, this message translates to:
  /// **'Tell Tanova where you’re going and it builds the trip. Booking reminders will show up here.'**
  String get notif_welcome_body;

  /// No description provided for @saved_remove_draft_title.
  ///
  /// In en, this message translates to:
  /// **'Remove this draft?'**
  String get saved_remove_draft_title;

  /// No description provided for @saved_remove_draft_body.
  ///
  /// In en, this message translates to:
  /// **'“{title}” will be deleted from this phone.'**
  String saved_remove_draft_body(String title);

  /// No description provided for @saved_remove_draft.
  ///
  /// In en, this message translates to:
  /// **'Remove draft'**
  String get saved_remove_draft;

  /// No description provided for @pdf_trip_plan.
  ///
  /// In en, this message translates to:
  /// **'Trip plan'**
  String get pdf_trip_plan;

  /// No description provided for @pdf_scan_to_import.
  ///
  /// In en, this message translates to:
  /// **'Scan in the LuxSav app to import this trip'**
  String get pdf_scan_to_import;

  /// No description provided for @pdf_nothing_planned.
  ///
  /// In en, this message translates to:
  /// **'Nothing planned yet'**
  String get pdf_nothing_planned;

  /// No description provided for @pdf_stay_and_travel.
  ///
  /// In en, this message translates to:
  /// **'Where you stay and how you get about'**
  String get pdf_stay_and_travel;

  /// No description provided for @pdf_cost.
  ///
  /// In en, this message translates to:
  /// **'What it costs'**
  String get pdf_cost;

  /// No description provided for @pdf_import_eyebrow.
  ///
  /// In en, this message translates to:
  /// **'Take it with you'**
  String get pdf_import_eyebrow;

  /// No description provided for @pdf_import_title.
  ///
  /// In en, this message translates to:
  /// **'Import this trip into LuxSav'**
  String get pdf_import_title;

  /// No description provided for @pdf_import_steps.
  ///
  /// In en, this message translates to:
  /// **'1. Open LuxSav Companion.\n2. Go to Saved and tap the scan icon.\n3. Scan this code. The trip arrives as a draft you can edit.'**
  String get pdf_import_steps;

  /// No description provided for @pdf_made_for.
  ///
  /// In en, this message translates to:
  /// **'Made for'**
  String get pdf_made_for;

  /// No description provided for @pdf_by.
  ///
  /// In en, this message translates to:
  /// **'by'**
  String get pdf_by;

  /// No description provided for @policies_title.
  ///
  /// In en, this message translates to:
  /// **'Privacy and policies'**
  String get policies_title;

  /// No description provided for @share_trip_title.
  ///
  /// In en, this message translates to:
  /// **'Share this trip'**
  String get share_trip_title;

  /// No description provided for @share_failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t share it. Try again.'**
  String get share_failed;

  /// No description provided for @share_code_copied.
  ///
  /// In en, this message translates to:
  /// **'Trip code copied'**
  String get share_code_copied;

  /// No description provided for @share_qr_label.
  ///
  /// In en, this message translates to:
  /// **'QR code for this trip'**
  String get share_qr_label;

  /// No description provided for @share_too_long.
  ///
  /// In en, this message translates to:
  /// **'This trip is too big for a QR code. Share the PDF, or copy the trip code and send it.'**
  String get share_too_long;

  /// No description provided for @share_scan_hint.
  ///
  /// In en, this message translates to:
  /// **'Anyone can scan this with their phone’s camera: it opens the trip in LuxSav, as their own draft.'**
  String get share_scan_hint;

  /// No description provided for @share_pdf.
  ///
  /// In en, this message translates to:
  /// **'Share as PDF'**
  String get share_pdf;

  /// No description provided for @share_as_text.
  ///
  /// In en, this message translates to:
  /// **'Send as text'**
  String get share_as_text;

  /// No description provided for @share_copy_code.
  ///
  /// In en, this message translates to:
  /// **'Copy trip code'**
  String get share_copy_code;

  /// No description provided for @share_privacy.
  ///
  /// In en, this message translates to:
  /// **'The link, the code and the PDF hold the plan and first names, never your contact details or booking reference. The link’s trip is read on the phone that opens it, not by LuxSav.'**
  String get share_privacy;

  /// No description provided for @import_not_luxsav.
  ///
  /// In en, this message translates to:
  /// **'That isn’t a LuxSav trip code.'**
  String get import_not_luxsav;

  /// No description provided for @import_intro.
  ///
  /// In en, this message translates to:
  /// **'Scan a friend’s trip code, or paste it'**
  String get import_intro;

  /// No description provided for @import_camera_off.
  ///
  /// In en, this message translates to:
  /// **'The camera isn’t available. Paste the trip code below instead.'**
  String get import_camera_off;

  /// No description provided for @import_paste_title.
  ///
  /// In en, this message translates to:
  /// **'Or paste a trip code'**
  String get import_paste_title;

  /// No description provided for @import_paste_hint.
  ///
  /// In en, this message translates to:
  /// **'luxsav://trip/…'**
  String get import_paste_hint;

  /// No description provided for @import_paste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get import_paste;

  /// No description provided for @import_button.
  ///
  /// In en, this message translates to:
  /// **'Import trip'**
  String get import_button;

  /// No description provided for @import_found.
  ///
  /// In en, this message translates to:
  /// **'Trip found'**
  String get import_found;

  /// No description provided for @import_add.
  ///
  /// In en, this message translates to:
  /// **'Add to my drafts'**
  String get import_add;

  /// No description provided for @package_itinerary.
  ///
  /// In en, this message translates to:
  /// **'Itinerary'**
  String get package_itinerary;

  /// No description provided for @package_day_n.
  ///
  /// In en, this message translates to:
  /// **'Day {day}'**
  String package_day_n(int day);

  /// No description provided for @package_included.
  ///
  /// In en, this message translates to:
  /// **'What’s included'**
  String get package_included;

  /// No description provided for @package_inc_stay.
  ///
  /// In en, this message translates to:
  /// **'{nights, plural, =1{1 night} other{{nights} nights}} of accommodation, {board}'**
  String package_inc_stay(int nights, String board);

  /// No description provided for @package_inc_transfers.
  ///
  /// In en, this message translates to:
  /// **'Airport and other transfers as listed'**
  String get package_inc_transfers;

  /// No description provided for @package_inc_meals.
  ///
  /// In en, this message translates to:
  /// **'Meals as listed in the itinerary'**
  String get package_inc_meals;

  /// No description provided for @package_view_activity.
  ///
  /// In en, this message translates to:
  /// **'View activity'**
  String get package_view_activity;

  /// No description provided for @package_times_note.
  ///
  /// In en, this message translates to:
  /// **'Times are a guide. Your guide or lodge confirms them when you book.'**
  String get package_times_note;

  /// No description provided for @board_full.
  ///
  /// In en, this message translates to:
  /// **'Full board'**
  String get board_full;

  /// No description provided for @board_half.
  ///
  /// In en, this message translates to:
  /// **'Half board'**
  String get board_half;

  /// No description provided for @board_bnb.
  ///
  /// In en, this message translates to:
  /// **'Bed and breakfast'**
  String get board_bnb;

  /// No description provided for @transport_group_transfers.
  ///
  /// In en, this message translates to:
  /// **'Airport & border transfers'**
  String get transport_group_transfers;

  /// No description provided for @transport_group_driver.
  ///
  /// In en, this message translates to:
  /// **'Car hire with driver'**
  String get transport_group_driver;

  /// No description provided for @transport_group_self.
  ///
  /// In en, this message translates to:
  /// **'Car hire, no driver'**
  String get transport_group_self;

  /// No description provided for @pdf_travellers.
  ///
  /// In en, this message translates to:
  /// **'Travellers'**
  String get pdf_travellers;

  /// No description provided for @today_next_trip.
  ///
  /// In en, this message translates to:
  /// **'Your next trip'**
  String get today_next_trip;

  /// No description provided for @today_wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get today_wallet;

  /// No description provided for @policies_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy, terms, cancellations and what’s what'**
  String get policies_subtitle;

  /// No description provided for @notif_inbox_title.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notif_inbox_title;

  /// No description provided for @transport_short_transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfers'**
  String get transport_short_transfer;

  /// No description provided for @transport_short_driver.
  ///
  /// In en, this message translates to:
  /// **'With driver'**
  String get transport_short_driver;

  /// No description provided for @transport_short_self.
  ///
  /// In en, this message translates to:
  /// **'No driver'**
  String get transport_short_self;

  /// No description provided for @notif_birthday_title.
  ///
  /// In en, this message translates to:
  /// **'It\'s {name}\'s birthday'**
  String notif_birthday_title(String name);

  /// No description provided for @notif_birthday_body.
  ///
  /// In en, this message translates to:
  /// **'{date}, during your trip to {city}. Worth marking with a nice dinner?'**
  String notif_birthday_body(String date, String city);

  /// No description provided for @notif_occasion_title.
  ///
  /// In en, this message translates to:
  /// **'{occasion} is coming up'**
  String notif_occasion_title(String occasion);

  /// No description provided for @notif_occasion_body.
  ///
  /// In en, this message translates to:
  /// **'{country} marks it on {date}.'**
  String notif_occasion_body(String country, String date);

  /// No description provided for @nu_tonight_heading.
  ///
  /// In en, this message translates to:
  /// **'Tonight'**
  String get nu_tonight_heading;

  /// No description provided for @nu_tonight_birthday.
  ///
  /// In en, this message translates to:
  /// **'It\'s {name}\'s birthday today'**
  String nu_tonight_birthday(String name);

  /// No description provided for @occasion_banner_today.
  ///
  /// In en, this message translates to:
  /// **'Today is {occasion} in {country}'**
  String occasion_banner_today(String occasion, String country);

  /// No description provided for @occasion_banner_soon.
  ///
  /// In en, this message translates to:
  /// **'{occasion} in {days, plural, =1{1 day} other{{days} days}}, in {country}'**
  String occasion_banner_soon(String occasion, int days, String country);

  /// No description provided for @plan_birthday_note.
  ///
  /// In en, this message translates to:
  /// **'It\'s {name}\'s birthday on {date}, during this trip.'**
  String plan_birthday_note(String name, String date);

  /// No description provided for @birthday_label.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get birthday_label;

  /// No description provided for @add_birthday.
  ///
  /// In en, this message translates to:
  /// **'Add a birthday'**
  String get add_birthday;

  /// No description provided for @nu_add_stop.
  ///
  /// In en, this message translates to:
  /// **'Add a stop'**
  String get nu_add_stop;

  /// No description provided for @nu_suggested_today.
  ///
  /// In en, this message translates to:
  /// **'Suggested for today'**
  String get nu_suggested_today;

  /// No description provided for @nu_suggested_tomorrow.
  ///
  /// In en, this message translates to:
  /// **'Suggested for tomorrow'**
  String get nu_suggested_tomorrow;

  /// No description provided for @nu_eat_nearby.
  ///
  /// In en, this message translates to:
  /// **'Eat nearby'**
  String get nu_eat_nearby;

  /// No description provided for @pkg_from.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get pkg_from;

  /// No description provided for @pkg_view_all.
  ///
  /// In en, this message translates to:
  /// **'View all packages'**
  String get pkg_view_all;

  /// No description provided for @pkg_handpicked_sub.
  ///
  /// In en, this message translates to:
  /// **'Stays with everything arranged'**
  String get pkg_handpicked_sub;

  /// No description provided for @rest_pick.
  ///
  /// In en, this message translates to:
  /// **'LuxSav pick'**
  String get rest_pick;

  /// No description provided for @rest_open_until.
  ///
  /// In en, this message translates to:
  /// **'Open until {time}'**
  String rest_open_until(String time);

  /// No description provided for @rest_opens_at.
  ///
  /// In en, this message translates to:
  /// **'Opens {time}'**
  String rest_opens_at(String time);

  /// No description provided for @rest_hours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get rest_hours;

  /// No description provided for @rest_website.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get rest_website;

  /// No description provided for @rest_typical_dish.
  ///
  /// In en, this message translates to:
  /// **'Typical dish: {dish}'**
  String rest_typical_dish(String dish);

  /// No description provided for @meal_suggestion.
  ///
  /// In en, this message translates to:
  /// **'Suggestion'**
  String get meal_suggestion;

  /// No description provided for @meal_breakfast.
  ///
  /// In en, this message translates to:
  /// **'Breakfast'**
  String get meal_breakfast;

  /// No description provided for @meal_lunch.
  ///
  /// In en, this message translates to:
  /// **'Lunch'**
  String get meal_lunch;

  /// No description provided for @meal_dinner.
  ///
  /// In en, this message translates to:
  /// **'Dinner'**
  String get meal_dinner;

  /// No description provided for @meal_suggestion_note.
  ///
  /// In en, this message translates to:
  /// **'Not booked · pay at the restaurant'**
  String get meal_suggestion_note;

  /// No description provided for @rest_where_to_eat.
  ///
  /// In en, this message translates to:
  /// **'Where to eat'**
  String get rest_where_to_eat;

  /// No description provided for @rest_where_to_eat_sub.
  ///
  /// In en, this message translates to:
  /// **'Photos, menus and hours. Add one to your trip or save it for later.'**
  String get rest_where_to_eat_sub;

  /// No description provided for @rest_shut_today.
  ///
  /// In en, this message translates to:
  /// **'Closed today'**
  String get rest_shut_today;

  /// No description provided for @rest_menu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get rest_menu;

  /// No description provided for @rest_menu_note.
  ///
  /// In en, this message translates to:
  /// **'Menus and prices may have changed since. Check with the restaurant before you go.'**
  String get rest_menu_note;

  /// No description provided for @rest_no_menu.
  ///
  /// In en, this message translates to:
  /// **'No menu to show yet. Call or message them to ask what they\'re serving.'**
  String get rest_no_menu;

  /// No description provided for @rest_menu_online.
  ///
  /// In en, this message translates to:
  /// **'See the menu online'**
  String get rest_menu_online;

  /// No description provided for @rest_hours_unknown.
  ///
  /// In en, this message translates to:
  /// **'Hours not known. Call ahead to check.'**
  String get rest_hours_unknown;

  /// No description provided for @rest_closed_day.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get rest_closed_day;

  /// No description provided for @rest_today.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get rest_today;

  /// No description provided for @rest_call.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get rest_call;

  /// No description provided for @rest_whatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get rest_whatsapp;

  /// No description provided for @rest_email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get rest_email;

  /// No description provided for @rest_order_in.
  ///
  /// In en, this message translates to:
  /// **'Order in'**
  String get rest_order_in;

  /// No description provided for @rest_uber_eats.
  ///
  /// In en, this message translates to:
  /// **'Find on Uber Eats'**
  String get rest_uber_eats;

  /// No description provided for @rest_doordash.
  ///
  /// In en, this message translates to:
  /// **'Find on DoorDash'**
  String get rest_doordash;

  /// No description provided for @rest_osm.
  ///
  /// In en, this message translates to:
  /// **'Details from OpenStreetMap contributors. They may be out of date.'**
  String get rest_osm;

  /// No description provided for @rest_good_to_know.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get rest_good_to_know;

  /// No description provided for @rest_delivery.
  ///
  /// In en, this message translates to:
  /// **'Delivers'**
  String get rest_delivery;

  /// No description provided for @rest_takeaway.
  ///
  /// In en, this message translates to:
  /// **'Takeaway'**
  String get rest_takeaway;

  /// No description provided for @rest_outdoor.
  ///
  /// In en, this message translates to:
  /// **'Outdoor seating'**
  String get rest_outdoor;

  /// No description provided for @rest_offered_by.
  ///
  /// In en, this message translates to:
  /// **'Offered by {name}'**
  String rest_offered_by(String name);

  /// No description provided for @rest_pay_there.
  ///
  /// In en, this message translates to:
  /// **'Pay at the restaurant'**
  String get rest_pay_there;

  /// No description provided for @rest_price_from_us.
  ///
  /// In en, this message translates to:
  /// **'About {price} per person'**
  String rest_price_from_us(String price);

  /// No description provided for @dp_when_evening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get dp_when_evening;

  /// No description provided for @dp_title_today_evening.
  ///
  /// In en, this message translates to:
  /// **'This evening in {city}'**
  String dp_title_today_evening(String city);

  /// No description provided for @dp_title_tom_evening.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow evening in {city}'**
  String dp_title_tom_evening(String city);

  /// No description provided for @dp_occasion_label.
  ///
  /// In en, this message translates to:
  /// **'What’s the occasion?'**
  String get dp_occasion_label;

  /// No description provided for @dp_occasion_hint.
  ///
  /// In en, this message translates to:
  /// **'Optional. Tanova plans around it, and books a table where it fits.'**
  String get dp_occasion_hint;

  /// No description provided for @dp_occasion_any.
  ///
  /// In en, this message translates to:
  /// **'Just a day out'**
  String get dp_occasion_any;

  /// No description provided for @dp_th_night_out.
  ///
  /// In en, this message translates to:
  /// **'Night out'**
  String get dp_th_night_out;

  /// No description provided for @dp_th_night_out_sub.
  ///
  /// In en, this message translates to:
  /// **'Dinner, drinks and something lively'**
  String get dp_th_night_out_sub;

  /// No description provided for @dp_th_dinner_date.
  ///
  /// In en, this message translates to:
  /// **'Dinner date'**
  String get dp_th_dinner_date;

  /// No description provided for @dp_th_dinner_date_sub.
  ///
  /// In en, this message translates to:
  /// **'Something scenic, then a table for two'**
  String get dp_th_dinner_date_sub;

  /// No description provided for @dp_th_picnic.
  ///
  /// In en, this message translates to:
  /// **'Picnic'**
  String get dp_th_picnic;

  /// No description provided for @dp_th_picnic_sub.
  ///
  /// In en, this message translates to:
  /// **'A lovely spot, and lunch to match'**
  String get dp_th_picnic_sub;

  /// No description provided for @dp_th_event.
  ///
  /// In en, this message translates to:
  /// **'Live event'**
  String get dp_th_event;

  /// No description provided for @dp_th_event_sub.
  ///
  /// In en, this message translates to:
  /// **'Shows, markets and festivals'**
  String get dp_th_event_sub;

  /// No description provided for @dp_th_family.
  ///
  /// In en, this message translates to:
  /// **'Family day'**
  String get dp_th_family;

  /// No description provided for @dp_th_family_sub.
  ///
  /// In en, this message translates to:
  /// **'Easy for all ages, lunch included'**
  String get dp_th_family_sub;

  /// No description provided for @dp_th_celebration.
  ///
  /// In en, this message translates to:
  /// **'Celebration'**
  String get dp_th_celebration;

  /// No description provided for @dp_th_celebration_sub.
  ///
  /// In en, this message translates to:
  /// **'A special evening, done properly'**
  String get dp_th_celebration_sub;

  /// No description provided for @dp_th_foodie.
  ///
  /// In en, this message translates to:
  /// **'Foodie day'**
  String get dp_th_foodie;

  /// No description provided for @dp_th_foodie_sub.
  ///
  /// In en, this message translates to:
  /// **'Lunch, dinner and what’s in between'**
  String get dp_th_foodie_sub;

  /// No description provided for @dp_title_theme.
  ///
  /// In en, this message translates to:
  /// **'{label} in {city}'**
  String dp_title_theme(String label, String city);

  /// No description provided for @dp_title_theme_tom.
  ///
  /// In en, this message translates to:
  /// **'{label} in {city}, tomorrow'**
  String dp_title_theme_tom(String label, String city);

  /// No description provided for @dp_excl_meals.
  ///
  /// In en, this message translates to:
  /// **'excluding meals'**
  String get dp_excl_meals;

  /// No description provided for @budget_min_note.
  ///
  /// In en, this message translates to:
  /// **'The minimum is {amount}, so that is what we’ll plan with.'**
  String budget_min_note(String amount);

  /// No description provided for @dp_th_any.
  ///
  /// In en, this message translates to:
  /// **'Anything'**
  String get dp_th_any;

  /// No description provided for @dp_th_any_sub.
  ///
  /// In en, this message translates to:
  /// **'No occasion, just a great day'**
  String get dp_th_any_sub;

  /// No description provided for @dt_eat_heading.
  ///
  /// In en, this message translates to:
  /// **'Where to eat'**
  String get dt_eat_heading;

  /// No description provided for @dt_trips_heading.
  ///
  /// In en, this message translates to:
  /// **'Day trips'**
  String get dt_trips_heading;

  /// No description provided for @dt_only_note.
  ///
  /// In en, this message translates to:
  /// **'Day trips run five hours or more, so none fit this time of day.'**
  String get dt_only_note;

  /// No description provided for @dt_only_heading.
  ///
  /// In en, this message translates to:
  /// **'Try one of these tables instead'**
  String get dt_only_heading;

  /// No description provided for @dt_try_full_day.
  ///
  /// In en, this message translates to:
  /// **'See full-day trips'**
  String get dt_try_full_day;

  /// No description provided for @boot_offline_title.
  ///
  /// In en, this message translates to:
  /// **'Let’s get you connected'**
  String get boot_offline_title;

  /// No description provided for @boot_offline_body.
  ///
  /// In en, this message translates to:
  /// **'LuxSav needs to load its destinations, stays and experiences once. After that it works with what it has saved, even with no signal.'**
  String get boot_offline_body;

  /// No description provided for @boot_retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get boot_retry;

  /// No description provided for @boot_loading.
  ///
  /// In en, this message translates to:
  /// **'Loading LuxSav…'**
  String get boot_loading;

  /// No description provided for @stage_offset_start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get stage_offset_start;

  /// No description provided for @stage_offset_min.
  ///
  /// In en, this message translates to:
  /// **'+{minutes} min'**
  String stage_offset_min(int minutes);

  /// No description provided for @nu_plan_with_tanova.
  ///
  /// In en, this message translates to:
  /// **'Plan with Tanova'**
  String get nu_plan_with_tanova;

  /// No description provided for @results_built_for_you.
  ///
  /// In en, this message translates to:
  /// **'Built for you'**
  String get results_built_for_you;

  /// No description provided for @results_ready_made.
  ///
  /// In en, this message translates to:
  /// **'Ready-made packages'**
  String get results_ready_made;

  /// No description provided for @results_ready_made_note.
  ///
  /// In en, this message translates to:
  /// **'Bookable as they are, and short enough to fit your dates and budget.'**
  String get results_ready_made_note;

  /// No description provided for @tanova_unreachable.
  ///
  /// In en, this message translates to:
  /// **'Tanova couldn’t reach the planner just now. Check your connection and try again.'**
  String get tanova_unreachable;

  /// No description provided for @dp_unreachable_h.
  ///
  /// In en, this message translates to:
  /// **'Tanova couldn’t plan your day'**
  String get dp_unreachable_h;

  /// No description provided for @dp_unreachable_body.
  ///
  /// In en, this message translates to:
  /// **'The planner didn’t answer. Check your connection and try again.'**
  String get dp_unreachable_body;

  /// No description provided for @dp_try_again.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get dp_try_again;

  /// No description provided for @auth_tab_login.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get auth_tab_login;

  /// No description provided for @auth_tab_signup.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get auth_tab_signup;

  /// No description provided for @auth_email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get auth_email;

  /// No description provided for @auth_password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get auth_password;

  /// No description provided for @auth_password_new.
  ///
  /// In en, this message translates to:
  /// **'Choose a password'**
  String get auth_password_new;

  /// No description provided for @auth_password_rule.
  ///
  /// In en, this message translates to:
  /// **'At least 8 characters.'**
  String get auth_password_rule;

  /// No description provided for @auth_phone_optional.
  ///
  /// In en, this message translates to:
  /// **'Phone number (optional)'**
  String get auth_phone_optional;

  /// No description provided for @auth_terms_agree.
  ///
  /// In en, this message translates to:
  /// **'I agree to the'**
  String get auth_terms_agree;

  /// No description provided for @auth_terms_link.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get auth_terms_link;

  /// No description provided for @auth_terms_and.
  ///
  /// In en, this message translates to:
  /// **'and'**
  String get auth_terms_and;

  /// No description provided for @auth_privacy_link.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get auth_privacy_link;

  /// No description provided for @auth_forgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get auth_forgot;

  /// No description provided for @auth_forgot_sent.
  ///
  /// In en, this message translates to:
  /// **'If there is an account for that email, we’ve sent a link to choose a new password.'**
  String get auth_forgot_sent;

  /// No description provided for @auth_email_first.
  ///
  /// In en, this message translates to:
  /// **'Enter your email first.'**
  String get auth_email_first;

  /// No description provided for @auth_login_cta.
  ///
  /// In en, this message translates to:
  /// **'Log in'**
  String get auth_login_cta;

  /// No description provided for @auth_signup_cta.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get auth_signup_cta;

  /// No description provided for @auth_email_invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email.'**
  String get auth_email_invalid;

  /// No description provided for @auth_name_needed.
  ///
  /// In en, this message translates to:
  /// **'Enter your first and last name.'**
  String get auth_name_needed;

  /// No description provided for @auth_terms_needed.
  ///
  /// In en, this message translates to:
  /// **'Please agree to the terms to continue.'**
  String get auth_terms_needed;

  /// No description provided for @auth_password_short.
  ///
  /// In en, this message translates to:
  /// **'Use at least 8 characters.'**
  String get auth_password_short;

  /// No description provided for @auth_show.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get auth_show;

  /// No description provided for @auth_hide.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get auth_hide;

  /// No description provided for @auth_signup_note.
  ///
  /// In en, this message translates to:
  /// **'We’ll use your email for booking confirmations and receipts.'**
  String get auth_signup_note;

  /// No description provided for @delete_account_password.
  ///
  /// In en, this message translates to:
  /// **'Your password'**
  String get delete_account_password;

  /// No description provided for @delete_account_password_needed.
  ///
  /// In en, this message translates to:
  /// **'Enter your password to delete your account.'**
  String get delete_account_password_needed;

  /// No description provided for @save_failed.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t save that. Check your connection and try again.'**
  String get save_failed;

  /// No description provided for @signed_in_email.
  ///
  /// In en, this message translates to:
  /// **'Signed in with your email and password'**
  String get signed_in_email;

  /// No description provided for @payment_wait_body.
  ///
  /// In en, this message translates to:
  /// **'We opened the payment page in your browser. Once you’ve paid, come back here. We’ll check for you.'**
  String get payment_wait_body;

  /// No description provided for @payment_later.
  ///
  /// In en, this message translates to:
  /// **'Pay later'**
  String get payment_later;

  /// No description provided for @payment_later_note.
  ///
  /// In en, this message translates to:
  /// **'Your booking is saved. You can pay for it any time from My bookings.'**
  String get payment_later_note;

  /// No description provided for @payment_secure_note.
  ///
  /// In en, this message translates to:
  /// **'You’ll pay on a secure page and choose how. Nothing is charged until you pay there.'**
  String get payment_secure_note;

  /// No description provided for @book_signin_reason.
  ///
  /// In en, this message translates to:
  /// **'Sign in to book. Your bookings are kept with your account.'**
  String get book_signin_reason;

  /// No description provided for @book_not_here_title.
  ///
  /// In en, this message translates to:
  /// **'Nothing to pay ahead'**
  String get book_not_here_title;

  /// No description provided for @book_not_here_body.
  ///
  /// In en, this message translates to:
  /// **'Nothing in this plan is booked ahead: meals are paid at the restaurant. Add a stay or an activity and the whole trip books here on one bill.'**
  String get book_not_here_body;

  /// No description provided for @book_not_here_ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get book_not_here_ok;

  /// No description provided for @book_not_bookable.
  ///
  /// In en, this message translates to:
  /// **'This one can’t be booked online right now. Please try another date or choose something else.'**
  String get book_not_bookable;

  /// No description provided for @book_pick_date.
  ///
  /// In en, this message translates to:
  /// **'Choose a date first.'**
  String get book_pick_date;

  /// No description provided for @phone_use_instead.
  ///
  /// In en, this message translates to:
  /// **'Use my phone instead'**
  String get phone_use_instead;

  /// No description provided for @phone_title.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your phone'**
  String get phone_title;

  /// No description provided for @phone_intro.
  ///
  /// In en, this message translates to:
  /// **'We\'ll send you a six-digit code on WhatsApp.'**
  String get phone_intro;

  /// No description provided for @phone_number_label.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phone_number_label;

  /// No description provided for @phone_send_code.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get phone_send_code;

  /// No description provided for @phone_send_again.
  ///
  /// In en, this message translates to:
  /// **'Send a new code'**
  String get phone_send_again;

  /// No description provided for @phone_code_label.
  ///
  /// In en, this message translates to:
  /// **'Six-digit code'**
  String get phone_code_label;

  /// No description provided for @phone_sent_whatsapp.
  ///
  /// In en, this message translates to:
  /// **'We sent a code on WhatsApp to {to}.'**
  String phone_sent_whatsapp(String to);

  /// No description provided for @phone_sent_email.
  ///
  /// In en, this message translates to:
  /// **'We sent a code to your email, {to}.'**
  String phone_sent_email(String to);

  /// No description provided for @phone_details_needed.
  ///
  /// In en, this message translates to:
  /// **'This number is new to LuxSav: add your name and email, and accept the terms.'**
  String get phone_details_needed;

  /// No description provided for @cancellation_title.
  ///
  /// In en, this message translates to:
  /// **'Cancellation'**
  String get cancellation_title;

  /// No description provided for @cancel_free_now.
  ///
  /// In en, this message translates to:
  /// **'Cancelling now would be free of charge. Message LuxSav to cancel.'**
  String get cancel_free_now;

  /// No description provided for @cancel_costs_now.
  ///
  /// In en, this message translates to:
  /// **'Cancelling now costs {percent} of the price; {refund} would come back. Message LuxSav to cancel.'**
  String cancel_costs_now(String percent, String refund);

  /// No description provided for @booking_message.
  ///
  /// In en, this message translates to:
  /// **'Message LuxSav about it'**
  String get booking_message;

  /// No description provided for @booking_message_text.
  ///
  /// In en, this message translates to:
  /// **'Hello LuxSav, about my booking {title} ({reference}):'**
  String booking_message_text(String title, String reference);

  /// No description provided for @chat_offline.
  ///
  /// In en, this message translates to:
  /// **'I could not reach LuxSav just now. Check your connection and try again.'**
  String get chat_offline;

  /// No description provided for @chat_thinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get chat_thinking;

  /// No description provided for @chat_whatsapp.
  ///
  /// In en, this message translates to:
  /// **'Talk to LuxSav on WhatsApp'**
  String get chat_whatsapp;

  /// No description provided for @n_reviews.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 review} other{{count} reviews}}'**
  String n_reviews(int count);

  /// No description provided for @rating_semantics.
  ///
  /// In en, this message translates to:
  /// **'Rated {score} out of 5 from {count, plural, =1{1 review} other{{count} reviews}}'**
  String rating_semantics(String score, int count);

  /// No description provided for @rate_booking.
  ///
  /// In en, this message translates to:
  /// **'Rate it'**
  String get rate_booking;

  /// No description provided for @review_pending_note.
  ///
  /// In en, this message translates to:
  /// **'Thank you! LuxSav will publish your review shortly.'**
  String get review_pending_note;

  /// No description provided for @wallet_pickup.
  ///
  /// In en, this message translates to:
  /// **'Pick-up: {place}'**
  String wallet_pickup(String place);

  /// No description provided for @wallet_checked_in.
  ///
  /// In en, this message translates to:
  /// **'Checked in'**
  String get wallet_checked_in;

  /// No description provided for @book_busy.
  ///
  /// In en, this message translates to:
  /// **'Booking…'**
  String get book_busy;

  /// No description provided for @pay_bank_transfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get pay_bank_transfer;

  /// No description provided for @payment_cancelled_message.
  ///
  /// In en, this message translates to:
  /// **'You left the payment page without paying. Nothing was charged. Open it again when you are ready.'**
  String get payment_cancelled_message;

  /// No description provided for @open_in_maps.
  ///
  /// In en, this message translates to:
  /// **'Open in Maps'**
  String get open_in_maps;

  /// No description provided for @my_bookings.
  ///
  /// In en, this message translates to:
  /// **'My bookings'**
  String get my_bookings;

  /// No description provided for @my_bookings_none_h.
  ///
  /// In en, this message translates to:
  /// **'No bookings yet'**
  String get my_bookings_none_h;

  /// No description provided for @my_bookings_none_body.
  ///
  /// In en, this message translates to:
  /// **'When you book an activity, it appears here with its status.'**
  String get my_bookings_none_body;

  /// No description provided for @booking_status_awaiting.
  ///
  /// In en, this message translates to:
  /// **'Awaiting payment'**
  String get booking_status_awaiting;

  /// No description provided for @booking_status_partial.
  ///
  /// In en, this message translates to:
  /// **'Part paid'**
  String get booking_status_partial;

  /// No description provided for @booking_status_paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get booking_status_paid;

  /// No description provided for @booking_status_confirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get booking_status_confirmed;

  /// No description provided for @booking_status_completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get booking_status_completed;

  /// No description provided for @booking_status_cancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get booking_status_cancelled;

  /// No description provided for @booking_pay_now.
  ///
  /// In en, this message translates to:
  /// **'Pay now'**
  String get booking_pay_now;

  /// No description provided for @booking_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel booking'**
  String get booking_cancel;

  /// No description provided for @booking_cancel_confirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel this booking? Nothing has been charged.'**
  String get booking_cancel_confirm;

  /// No description provided for @booking_load_failed.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t load your bookings. Check your connection and try again.'**
  String get booking_load_failed;

  /// No description provided for @book_pay_now.
  ///
  /// In en, this message translates to:
  /// **'Confirm & pay'**
  String get book_pay_now;

  /// No description provided for @waitlist_title.
  ///
  /// In en, this message translates to:
  /// **'That day is full'**
  String get waitlist_title;

  /// No description provided for @waitlist_offer.
  ///
  /// In en, this message translates to:
  /// **'Want us to tell you if a place opens up?'**
  String get waitlist_offer;

  /// No description provided for @waitlist_yes.
  ///
  /// In en, this message translates to:
  /// **'Tell me'**
  String get waitlist_yes;

  /// No description provided for @waitlist_no.
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get waitlist_no;

  /// No description provided for @waitlist_joined.
  ///
  /// In en, this message translates to:
  /// **'You’re on the list. We’ll tell you if a place opens up.'**
  String get waitlist_joined;

  /// No description provided for @book_charged_usd_note.
  ///
  /// In en, this message translates to:
  /// **'Prices in other currencies are a guide. You’re charged in US dollars: {amount}.'**
  String book_charged_usd_note(String amount);

  /// No description provided for @payment_step_of.
  ///
  /// In en, this message translates to:
  /// **'Payment {n} of {total}'**
  String payment_step_of(int n, int total);

  /// No description provided for @payment_step_next.
  ///
  /// In en, this message translates to:
  /// **'Paid. Opening the next payment page…'**
  String get payment_step_next;

  /// No description provided for @payment_open_again.
  ///
  /// In en, this message translates to:
  /// **'Open the payment page again'**
  String get payment_open_again;

  /// No description provided for @payment_bank_note.
  ///
  /// In en, this message translates to:
  /// **'If you chose a bank transfer, your booking stays awaiting payment until the business confirms it arrived.'**
  String get payment_bank_note;

  /// No description provided for @home_plan_prompt.
  ///
  /// In en, this message translates to:
  /// **'Plan a trip with Tanova'**
  String get home_plan_prompt;

  /// No description provided for @home_plan_prompt_sub.
  ///
  /// In en, this message translates to:
  /// **'Where, when and who’s coming'**
  String get home_plan_prompt_sub;

  /// No description provided for @home_featured.
  ///
  /// In en, this message translates to:
  /// **'Featured · {place}'**
  String home_featured(String place);

  /// No description provided for @home_quick_plan.
  ///
  /// In en, this message translates to:
  /// **'Plan a trip'**
  String get home_quick_plan;

  /// No description provided for @home_destinations_title.
  ///
  /// In en, this message translates to:
  /// **'Destinations'**
  String get home_destinations_title;

  /// No description provided for @home_destinations_sub.
  ///
  /// In en, this message translates to:
  /// **'Where LuxSav takes you'**
  String get home_destinations_sub;

  /// No description provided for @home_experiences_title.
  ///
  /// In en, this message translates to:
  /// **'Experiences you’ll love'**
  String get home_experiences_title;

  /// No description provided for @home_experiences_sub.
  ///
  /// In en, this message translates to:
  /// **'Hand-picked, priced and ready to book'**
  String get home_experiences_sub;

  /// No description provided for @home_near_title.
  ///
  /// In en, this message translates to:
  /// **'Travelling now?'**
  String get home_near_title;

  /// No description provided for @home_near_sub.
  ///
  /// In en, this message translates to:
  /// **'See what’s good near you today'**
  String get home_near_sub;

  /// No description provided for @home_concierge_title.
  ///
  /// In en, this message translates to:
  /// **'Talk to a LuxSav concierge'**
  String get home_concierge_title;

  /// No description provided for @home_concierge_sub.
  ///
  /// In en, this message translates to:
  /// **'Real people on WhatsApp, day and night'**
  String get home_concierge_sub;

  /// No description provided for @onb_skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onb_skip;

  /// No description provided for @onb_page.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total}'**
  String onb_page(int n, int total);

  /// No description provided for @onb_transport_eyebrow.
  ///
  /// In en, this message translates to:
  /// **'Seamless transport'**
  String get onb_transport_eyebrow;

  /// No description provided for @onb_transport_title.
  ///
  /// In en, this message translates to:
  /// **'Elegance at\nevery mile'**
  String get onb_transport_title;

  /// No description provided for @onb_transport_body.
  ///
  /// In en, this message translates to:
  /// **'From helicopter transfers to chauffeured cars and private drivers, every journey between your stay and your experiences is as refined as the places themselves.'**
  String get onb_transport_body;

  /// No description provided for @onb_transport_f1.
  ///
  /// In en, this message translates to:
  /// **'Helicopter transfers and scenic flights'**
  String get onb_transport_f1;

  /// No description provided for @onb_transport_f2.
  ///
  /// In en, this message translates to:
  /// **'A car with driver, or self-drive'**
  String get onb_transport_f2;

  /// No description provided for @onb_transport_f3.
  ///
  /// In en, this message translates to:
  /// **'Every pick-up includes your return'**
  String get onb_transport_f3;

  /// No description provided for @onb_safari_eyebrow.
  ///
  /// In en, this message translates to:
  /// **'Wild, up close'**
  String get onb_safari_eyebrow;

  /// No description provided for @onb_safari_title.
  ///
  /// In en, this message translates to:
  /// **'Days you’ll talk\nabout for years'**
  String get onb_safari_title;

  /// No description provided for @onb_safari_body.
  ///
  /// In en, this message translates to:
  /// **'Game drives, walking safaris and sundowner cruises, chosen for your dates and priced before you book.'**
  String get onb_safari_body;

  /// No description provided for @onb_safari_f1.
  ///
  /// In en, this message translates to:
  /// **'Game drives at first light'**
  String get onb_safari_f1;

  /// No description provided for @onb_safari_f2.
  ///
  /// In en, this message translates to:
  /// **'Guides who know every track'**
  String get onb_safari_f2;

  /// No description provided for @onb_safari_f3.
  ///
  /// In en, this message translates to:
  /// **'Sundowners on the water'**
  String get onb_safari_f3;

  /// No description provided for @onb_stays_eyebrow.
  ///
  /// In en, this message translates to:
  /// **'Where you’ll wake up'**
  String get onb_stays_eyebrow;

  /// No description provided for @onb_stays_title.
  ///
  /// In en, this message translates to:
  /// **'Stays worth\nthe journey'**
  String get onb_stays_title;

  /// No description provided for @onb_stays_body.
  ///
  /// In en, this message translates to:
  /// **'Lodges, desert camps and suites, matched to your budget, with every night, meal and transfer on one bill.'**
  String get onb_stays_body;

  /// No description provided for @onb_stays_f1.
  ///
  /// In en, this message translates to:
  /// **'Hand-picked lodges, camps and suites'**
  String get onb_stays_f1;

  /// No description provided for @onb_stays_f2.
  ///
  /// In en, this message translates to:
  /// **'Meals and transfers arranged'**
  String get onb_stays_f2;

  /// No description provided for @onb_stays_f3.
  ///
  /// In en, this message translates to:
  /// **'One bill, paid once'**
  String get onb_stays_f3;

  /// No description provided for @home_daytrips_title.
  ///
  /// In en, this message translates to:
  /// **'Day trips'**
  String get home_daytrips_title;

  /// No description provided for @home_daytrips_sub.
  ///
  /// In en, this message translates to:
  /// **'Out by morning, back by sundowners'**
  String get home_daytrips_sub;

  /// No description provided for @home_quick_daytrips.
  ///
  /// In en, this message translates to:
  /// **'Day trips'**
  String get home_quick_daytrips;

  /// No description provided for @club_day_pass.
  ///
  /// In en, this message translates to:
  /// **'Day pass'**
  String get club_day_pass;

  /// No description provided for @club_how_to_join.
  ///
  /// In en, this message translates to:
  /// **'How to join'**
  String get club_how_to_join;

  /// No description provided for @club_apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get club_apply;

  /// No description provided for @club_enquire.
  ///
  /// In en, this message translates to:
  /// **'Enquire'**
  String get club_enquire;

  /// No description provided for @clubs_near.
  ///
  /// In en, this message translates to:
  /// **'Clubs near {place}'**
  String clubs_near(String place);

  /// No description provided for @clubs_near_sub.
  ///
  /// In en, this message translates to:
  /// **'Day pass or membership'**
  String get clubs_near_sub;

  /// No description provided for @saved_explore.
  ///
  /// In en, this message translates to:
  /// **'Explore Discover'**
  String get saved_explore;

  /// No description provided for @saved_added.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved_added;

  /// No description provided for @saved_removed.
  ///
  /// In en, this message translates to:
  /// **'Removed from Saved'**
  String get saved_removed;

  /// No description provided for @saved_view.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get saved_view;

  /// No description provided for @phone_country_label.
  ///
  /// In en, this message translates to:
  /// **'Country: {name}. Tap to change.'**
  String phone_country_label(String name);

  /// No description provided for @phone_country_search.
  ///
  /// In en, this message translates to:
  /// **'Search country or code'**
  String get phone_country_search;

  /// No description provided for @phone_invalid.
  ///
  /// In en, this message translates to:
  /// **'That number looks too short. Check it and its country.'**
  String get phone_invalid;

  /// No description provided for @phone_paste_code.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get phone_paste_code;

  /// No description provided for @phone_paste_none.
  ///
  /// In en, this message translates to:
  /// **'No six-digit code was copied. In WhatsApp, tap “Copy code”, then Paste.'**
  String get phone_paste_none;

  /// No description provided for @social_continue_apple.
  ///
  /// In en, this message translates to:
  /// **'Continue with Apple'**
  String get social_continue_apple;

  /// No description provided for @social_continue_google.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get social_continue_google;

  /// No description provided for @social_terms.
  ///
  /// In en, this message translates to:
  /// **'New to LuxSav? Continuing makes your account and accepts our terms and privacy policy.'**
  String get social_terms;

  /// No description provided for @social_failed.
  ///
  /// In en, this message translates to:
  /// **'That sign-in did not work. Please try again, or use email or phone.'**
  String get social_failed;

  /// No description provided for @delete_account_email.
  ///
  /// In en, this message translates to:
  /// **'Type your account’s email'**
  String get delete_account_email;

  /// No description provided for @delete_account_email_hint.
  ///
  /// In en, this message translates to:
  /// **'Signed in with your phone and never set a password? Type your account’s email instead.'**
  String get delete_account_email_hint;

  /// No description provided for @share_send_link.
  ///
  /// In en, this message translates to:
  /// **'Send a link'**
  String get share_send_link;

  /// No description provided for @share_copy_link.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get share_copy_link;

  /// No description provided for @share_listing.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share_listing;

  /// No description provided for @offline_bar.
  ///
  /// In en, this message translates to:
  /// **'You’re offline. LuxSav shows what’s saved on this phone.'**
  String get offline_bar;

  /// No description provided for @update_title.
  ///
  /// In en, this message translates to:
  /// **'Time to update'**
  String get update_title;

  /// No description provided for @update_body.
  ///
  /// In en, this message translates to:
  /// **'This version of LuxSav can no longer book or pay safely. The update takes a minute, and your trips and tickets stay as they are.'**
  String get update_body;

  /// No description provided for @update_cta.
  ///
  /// In en, this message translates to:
  /// **'Update LuxSav'**
  String get update_cta;

  /// No description provided for @sort_recommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get sort_recommended;

  /// No description provided for @sort_price_low.
  ///
  /// In en, this message translates to:
  /// **'Lowest price'**
  String get sort_price_low;

  /// No description provided for @sort_price_high.
  ///
  /// In en, this message translates to:
  /// **'Highest price'**
  String get sort_price_high;

  /// No description provided for @people_you.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get people_you;

  /// No description provided for @people_add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get people_add;

  /// No description provided for @people_yours.
  ///
  /// In en, this message translates to:
  /// **'Your people'**
  String get people_yours;

  /// No description provided for @people_hint.
  ///
  /// In en, this message translates to:
  /// **'Tap the people who are coming.'**
  String get people_hint;

  /// No description provided for @companions_add_hint.
  ///
  /// In en, this message translates to:
  /// **'Add the people you travel with in Account › Travel companions, then pick them here in one tap.'**
  String get companions_add_hint;

  /// No description provided for @companions_whos_next.
  ///
  /// In en, this message translates to:
  /// **'Who’s travelling with you?'**
  String get companions_whos_next;

  /// No description provided for @companions_whos_next_sub.
  ///
  /// In en, this message translates to:
  /// **'Pick them once: every plan and booking starts with them.'**
  String get companions_whos_next_sub;

  /// No description provided for @companions_travel_with.
  ///
  /// In en, this message translates to:
  /// **'Travel with {who}'**
  String companions_travel_with(String who);

  /// No description provided for @companions_plan_with.
  ///
  /// In en, this message translates to:
  /// **'Plan a trip with them'**
  String get companions_plan_with;

  /// No description provided for @companions_save_group.
  ///
  /// In en, this message translates to:
  /// **'Save as quick fill'**
  String get companions_save_group;

  /// No description provided for @companions_group_name.
  ///
  /// In en, this message translates to:
  /// **'Name this quick fill'**
  String get companions_group_name;

  /// No description provided for @companions_group_hint.
  ///
  /// In en, this message translates to:
  /// **'e.g. The family'**
  String get companions_group_hint;

  /// No description provided for @companions_group_saved.
  ///
  /// In en, this message translates to:
  /// **'Saved. Tap it whenever they’re coming.'**
  String get companions_group_saved;

  /// No description provided for @companions_group_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete this quick fill?'**
  String get companions_group_delete;

  /// No description provided for @companions_quick_fill_sub.
  ///
  /// In en, this message translates to:
  /// **'Tap one to travel with them.'**
  String get companions_quick_fill_sub;

  /// No description provided for @companions_set.
  ///
  /// In en, this message translates to:
  /// **'Every plan and booking now starts with {who}.'**
  String companions_set(String who);

  /// No description provided for @wallet_scan.
  ///
  /// In en, this message translates to:
  /// **'Add a ticket'**
  String get wallet_scan;

  /// No description provided for @wallet_scan_intro.
  ///
  /// In en, this message translates to:
  /// **'Scan the barcode or QR code of any ticket: a boarding pass, a park entry, a train seat. It is kept on this phone and shows the same code at the gate, with no signal.'**
  String get wallet_scan_intro;

  /// No description provided for @wallet_scan_camera_off.
  ///
  /// In en, this message translates to:
  /// **'The camera isn’t available. Type the ticket’s code below instead.'**
  String get wallet_scan_camera_off;

  /// No description provided for @wallet_scan_type.
  ///
  /// In en, this message translates to:
  /// **'Or type the code'**
  String get wallet_scan_type;

  /// No description provided for @wallet_scan_code_hint.
  ///
  /// In en, this message translates to:
  /// **'The code on the ticket'**
  String get wallet_scan_code_hint;

  /// No description provided for @wallet_scan_add.
  ///
  /// In en, this message translates to:
  /// **'Add to wallet'**
  String get wallet_scan_add;

  /// No description provided for @wallet_scan_already.
  ///
  /// In en, this message translates to:
  /// **'That ticket is already in your wallet'**
  String get wallet_scan_already;

  /// No description provided for @wallet_scan_booking_added.
  ///
  /// In en, this message translates to:
  /// **'Your LuxSav booking is now in your wallet'**
  String get wallet_scan_booking_added;

  /// No description provided for @wallet_pass_name.
  ///
  /// In en, this message translates to:
  /// **'What is this ticket for?'**
  String get wallet_pass_name;

  /// No description provided for @wallet_pass_name_hint.
  ///
  /// In en, this message translates to:
  /// **'Flight to Victoria Falls'**
  String get wallet_pass_name_hint;

  /// No description provided for @wallet_pass_default.
  ///
  /// In en, this message translates to:
  /// **'Ticket'**
  String get wallet_pass_default;

  /// No description provided for @wallet_pass_rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get wallet_pass_rename;

  /// No description provided for @wallet_pass_delete.
  ///
  /// In en, this message translates to:
  /// **'Remove from wallet'**
  String get wallet_pass_delete;

  /// No description provided for @wallet_pass_show.
  ///
  /// In en, this message translates to:
  /// **'Turn your screen brightness up and hold the code flat to the scanner.'**
  String get wallet_pass_show;

  /// No description provided for @wallet_pass_unreadable.
  ///
  /// In en, this message translates to:
  /// **'This code can’t be drawn again. Show the code written below.'**
  String get wallet_pass_unreadable;

  /// No description provided for @wallet_pass_added.
  ///
  /// In en, this message translates to:
  /// **'Added {date}'**
  String wallet_pass_added(String date);

  /// No description provided for @wallet_passes.
  ///
  /// In en, this message translates to:
  /// **'Your other tickets'**
  String get wallet_passes;

  /// No description provided for @wallet_on_way.
  ///
  /// In en, this message translates to:
  /// **'{name} is on the way to collect you'**
  String wallet_on_way(String name);

  /// No description provided for @wallet_meet_at.
  ///
  /// In en, this message translates to:
  /// **'Meet at: {place}'**
  String wallet_meet_at(String place);

  /// No description provided for @wallet_room.
  ///
  /// In en, this message translates to:
  /// **'Your room: {room}'**
  String wallet_room(String room);

  /// No description provided for @wallet_guide.
  ///
  /// In en, this message translates to:
  /// **'Your guide: {name}'**
  String wallet_guide(String name);

  /// No description provided for @wallet_driver.
  ///
  /// In en, this message translates to:
  /// **'Your driver: {name}'**
  String wallet_driver(String name);

  /// No description provided for @wallet_vehicle.
  ///
  /// In en, this message translates to:
  /// **'Your vehicle: {name}'**
  String wallet_vehicle(String name);

  /// No description provided for @wallet_pass_until.
  ///
  /// In en, this message translates to:
  /// **'{name}, good until {date}'**
  String wallet_pass_until(String name, String date);

  /// No description provided for @wallet_pass_rides.
  ///
  /// In en, this message translates to:
  /// **'{n} rides left'**
  String wallet_pass_rides(int n);

  /// No description provided for @wallet_parking.
  ///
  /// In en, this message translates to:
  /// **'Parking: {text}'**
  String wallet_parking(String text);

  /// No description provided for @wallet_wifi.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi: {name} · {password}'**
  String wallet_wifi(String name, String password);

  /// No description provided for @wallet_wifi_open.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi: {name}'**
  String wallet_wifi_open(String name);

  /// No description provided for @wallet_wifi_copied.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi password copied'**
  String get wallet_wifi_copied;

  /// No description provided for @wallet_arrival_prompt.
  ///
  /// In en, this message translates to:
  /// **'Tell us when you arrive and add your passports'**
  String get wallet_arrival_prompt;

  /// No description provided for @wallet_arrival_status.
  ///
  /// In en, this message translates to:
  /// **'Arriving about {time} · {n} of {total} IDs in'**
  String wallet_arrival_status(String time, int n, int total);

  /// No description provided for @wallet_picked_up.
  ///
  /// In en, this message translates to:
  /// **'Picked up at {time}'**
  String wallet_picked_up(String time);

  /// No description provided for @wallet_dropped_off.
  ///
  /// In en, this message translates to:
  /// **'Dropped off at {time}'**
  String wallet_dropped_off(String time);

  /// No description provided for @tip_team.
  ///
  /// In en, this message translates to:
  /// **'Tip the team'**
  String get tip_team;

  /// No description provided for @tip_sub.
  ///
  /// In en, this message translates to:
  /// **'Every cent goes to the guide and driver who looked after you.'**
  String get tip_sub;

  /// No description provided for @tip_other.
  ///
  /// In en, this message translates to:
  /// **'Other amount'**
  String get tip_other;

  /// No description provided for @tip_send.
  ///
  /// In en, this message translates to:
  /// **'Tip {amount}'**
  String tip_send(String amount);

  /// No description provided for @tip_given.
  ///
  /// In en, this message translates to:
  /// **'You tipped {amount}. Thank you!'**
  String tip_given(String amount);

  /// No description provided for @tip_thanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you! The team gets it once it is paid.'**
  String get tip_thanks;

  /// No description provided for @timeline_title.
  ///
  /// In en, this message translates to:
  /// **'Step by step'**
  String get timeline_title;

  /// No description provided for @tl_paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get tl_paid;

  /// No description provided for @tl_guide.
  ///
  /// In en, this message translates to:
  /// **'Your guide: {name}'**
  String tl_guide(String name);

  /// No description provided for @tl_driver.
  ///
  /// In en, this message translates to:
  /// **'Your driver: {name}'**
  String tl_driver(String name);

  /// No description provided for @tl_team_wait.
  ///
  /// In en, this message translates to:
  /// **'Your guide is being confirmed'**
  String get tl_team_wait;

  /// No description provided for @tl_brief.
  ///
  /// In en, this message translates to:
  /// **'The evening before: your brief'**
  String get tl_brief;

  /// No description provided for @tl_on_the_way_done.
  ///
  /// In en, this message translates to:
  /// **'Your driver set off'**
  String get tl_on_the_way_done;

  /// No description provided for @tl_on_the_way.
  ///
  /// In en, this message translates to:
  /// **'Your driver tells you when they set off'**
  String get tl_on_the_way;

  /// No description provided for @tl_checked_in.
  ///
  /// In en, this message translates to:
  /// **'Checked in'**
  String get tl_checked_in;

  /// No description provided for @tl_check_in.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get tl_check_in;

  /// No description provided for @tl_missed.
  ///
  /// In en, this message translates to:
  /// **'We missed you. Call us if you are on your way.'**
  String get tl_missed;

  /// No description provided for @tl_finished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get tl_finished;

  /// No description provided for @tl_review.
  ///
  /// In en, this message translates to:
  /// **'Rate it and thank the team'**
  String get tl_review;

  /// No description provided for @tl_reviewed.
  ///
  /// In en, this message translates to:
  /// **'Rated. Thank you!'**
  String get tl_reviewed;

  /// No description provided for @tl_partners.
  ///
  /// In en, this message translates to:
  /// **'Also on your trip'**
  String get tl_partners;

  /// No description provided for @tl_partner_by.
  ///
  /// In en, this message translates to:
  /// **'{service} with {company}'**
  String tl_partner_by(String service, String company);

  /// No description provided for @transport_group_routes.
  ///
  /// In en, this message translates to:
  /// **'Airport & border transfers'**
  String get transport_group_routes;

  /// No description provided for @route_fares.
  ///
  /// In en, this message translates to:
  /// **'Routes and fares'**
  String get route_fares;

  /// No description provided for @per_person_one_way.
  ///
  /// In en, this message translates to:
  /// **'per person, one way'**
  String get per_person_one_way;

  /// No description provided for @child_fare.
  ///
  /// In en, this message translates to:
  /// **'Child {price}'**
  String child_fare(String price);

  /// No description provided for @request_on_whatsapp.
  ///
  /// In en, this message translates to:
  /// **'Request on WhatsApp'**
  String get request_on_whatsapp;

  /// No description provided for @transfer_request_text.
  ///
  /// In en, this message translates to:
  /// **'Hello LuxSav, I would like to book this transfer: {route}.'**
  String transfer_request_text(String route);

  /// No description provided for @car_day_rate.
  ///
  /// In en, this message translates to:
  /// **'{price} a day'**
  String car_day_rate(String price);

  /// No description provided for @how_it_goes.
  ///
  /// In en, this message translates to:
  /// **'How it goes'**
  String get how_it_goes;

  /// No description provided for @not_included.
  ///
  /// In en, this message translates to:
  /// **'Not included'**
  String get not_included;

  /// No description provided for @good_to_know.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get good_to_know;

  /// No description provided for @minimum_age_q.
  ///
  /// In en, this message translates to:
  /// **'Minimum age'**
  String get minimum_age_q;

  /// No description provided for @n_years.
  ///
  /// In en, this message translates to:
  /// **'{count} years'**
  String n_years(int count);

  /// No description provided for @you_might_also_like.
  ///
  /// In en, this message translates to:
  /// **'You might also like'**
  String get you_might_also_like;

  /// No description provided for @more_places_to_stay.
  ///
  /// In en, this message translates to:
  /// **'More places to stay'**
  String get more_places_to_stay;

  /// No description provided for @house_rules.
  ///
  /// In en, this message translates to:
  /// **'House rules'**
  String get house_rules;

  /// No description provided for @all_countries.
  ///
  /// In en, this message translates to:
  /// **'All countries'**
  String get all_countries;

  /// No description provided for @any_price.
  ///
  /// In en, this message translates to:
  /// **'Any price'**
  String get any_price;

  /// No description provided for @up_to_price.
  ///
  /// In en, this message translates to:
  /// **'Up to {price}'**
  String up_to_price(String price);

  /// No description provided for @max_price_title.
  ///
  /// In en, this message translates to:
  /// **'Maximum price'**
  String get max_price_title;

  /// No description provided for @show_n_results.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 result} other{Show {count} results}}'**
  String show_n_results(int count);

  /// No description provided for @concierge_arranges_desc.
  ///
  /// In en, this message translates to:
  /// **'Tell our concierge what you\'d like to do here and they will arrange it.'**
  String get concierge_arranges_desc;

  /// No description provided for @club_name.
  ///
  /// In en, this message translates to:
  /// **'#LuxuryClub'**
  String get club_name;

  /// No description provided for @club_headline.
  ///
  /// In en, this message translates to:
  /// **'Plan without limits'**
  String get club_headline;

  /// No description provided for @club_out_trip.
  ///
  /// In en, this message translates to:
  /// **'You\'ve built your 7 free trip plans this week.'**
  String get club_out_trip;

  /// No description provided for @club_out_day.
  ///
  /// In en, this message translates to:
  /// **'You\'ve built your 7 free day plans this week.'**
  String get club_out_day;

  /// No description provided for @club_next_free.
  ///
  /// In en, this message translates to:
  /// **'Your next free plan is ready {when}.'**
  String club_next_free(String when);

  /// No description provided for @club_pitch.
  ///
  /// In en, this message translates to:
  /// **'Join #LuxuryClub to plan as often as you like, all year.'**
  String get club_pitch;

  /// No description provided for @club_benefit_trips.
  ///
  /// In en, this message translates to:
  /// **'Unlimited trip plans'**
  String get club_benefit_trips;

  /// No description provided for @club_benefit_days.
  ///
  /// In en, this message translates to:
  /// **'Unlimited day trips and Plan my day'**
  String get club_benefit_days;

  /// No description provided for @club_benefit_keep.
  ///
  /// In en, this message translates to:
  /// **'Your membership counts on every phone you sign in on'**
  String get club_benefit_keep;

  /// No description provided for @club_price_year.
  ///
  /// In en, this message translates to:
  /// **'{price} a year'**
  String club_price_year(String price);

  /// No description provided for @club_join.
  ///
  /// In en, this message translates to:
  /// **'Join #LuxuryClub'**
  String get club_join;

  /// No description provided for @club_restore.
  ///
  /// In en, this message translates to:
  /// **'Restore purchase'**
  String get club_restore;

  /// No description provided for @club_not_now.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get club_not_now;

  /// No description provided for @club_unavailable.
  ///
  /// In en, this message translates to:
  /// **'#LuxuryClub can\'t be bought on this device yet. Try again from the LuxSav app on your phone.'**
  String get club_unavailable;

  /// No description provided for @club_failed.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t go through. You haven\'t been charged.'**
  String get club_failed;

  /// No description provided for @club_fine_print_android.
  ///
  /// In en, this message translates to:
  /// **'Renews every year until you cancel. Cancel any time in Google Play, under Subscriptions.'**
  String get club_fine_print_android;

  /// No description provided for @club_fine_print_ios.
  ///
  /// In en, this message translates to:
  /// **'Renews every year until you cancel. Cancel any time in your Apple ID settings, under Subscriptions.'**
  String get club_fine_print_ios;

  /// No description provided for @club_welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to #LuxuryClub. Plan as much as you like.'**
  String get club_welcome;

  /// No description provided for @club_member.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get club_member;

  /// No description provided for @club_member_until.
  ///
  /// In en, this message translates to:
  /// **'Member until {date}'**
  String club_member_until(String date);

  /// No description provided for @club_left.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No free plans left this week} =1{1 of 7 free plans left this week} other{{count} of 7 free plans left this week}}'**
  String club_left(int count);

  /// No description provided for @club_row_free.
  ///
  /// In en, this message translates to:
  /// **'7 trip plans and 7 day plans a week, free'**
  String get club_row_free;

  /// No description provided for @club_terms.
  ///
  /// In en, this message translates to:
  /// **'Terms'**
  String get club_terms;

  /// No description provided for @club_privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get club_privacy;

  /// No description provided for @club_when_today.
  ///
  /// In en, this message translates to:
  /// **'today at {time}'**
  String club_when_today(String time);

  /// No description provided for @club_when_tomorrow.
  ///
  /// In en, this message translates to:
  /// **'tomorrow at {time}'**
  String club_when_tomorrow(String time);

  /// No description provided for @club_when_on.
  ///
  /// In en, this message translates to:
  /// **'on {day} at {time}'**
  String club_when_on(String day, String time);

  /// No description provided for @route_label.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get route_label;

  /// No description provided for @route_choose.
  ///
  /// In en, this message translates to:
  /// **'Choose a route.'**
  String get route_choose;

  /// No description provided for @home_journeys_title.
  ///
  /// In en, this message translates to:
  /// **'Journeys, all arranged'**
  String get home_journeys_title;

  /// No description provided for @home_journeys_sub.
  ///
  /// In en, this message translates to:
  /// **'Stays, transfers and days out in one booking'**
  String get home_journeys_sub;

  /// No description provided for @home_stays_title.
  ///
  /// In en, this message translates to:
  /// **'Signature stays'**
  String get home_stays_title;

  /// No description provided for @home_stays_sub.
  ///
  /// In en, this message translates to:
  /// **'Lodges and hotels we know well'**
  String get home_stays_sub;

  /// No description provided for @home_events_title.
  ///
  /// In en, this message translates to:
  /// **'What’s on'**
  String get home_events_title;

  /// No description provided for @home_events_sub.
  ///
  /// In en, this message translates to:
  /// **'Concerts, festivals and nights out'**
  String get home_events_sub;

  /// No description provided for @home_eat_title.
  ///
  /// In en, this message translates to:
  /// **'Where to eat in {place}'**
  String home_eat_title(String place);

  /// No description provided for @home_around_title.
  ///
  /// In en, this message translates to:
  /// **'Getting around'**
  String get home_around_title;

  /// No description provided for @home_around_sub.
  ///
  /// In en, this message translates to:
  /// **'Transfers, a car with a driver, or one to drive yourself'**
  String get home_around_sub;

  /// No description provided for @home_club_cta.
  ///
  /// In en, this message translates to:
  /// **'See what’s included'**
  String get home_club_cta;

  /// No description provided for @home_eb_daytrips.
  ///
  /// In en, this message translates to:
  /// **'Out for the day'**
  String get home_eb_daytrips;

  /// No description provided for @home_eb_destinations.
  ///
  /// In en, this message translates to:
  /// **'Where we go'**
  String get home_eb_destinations;

  /// No description provided for @home_eb_experiences.
  ///
  /// In en, this message translates to:
  /// **'Hand-picked'**
  String get home_eb_experiences;

  /// No description provided for @home_eb_around.
  ///
  /// In en, this message translates to:
  /// **'Door to door'**
  String get home_eb_around;

  /// No description provided for @home_eb_journeys.
  ///
  /// In en, this message translates to:
  /// **'Multi-day'**
  String get home_eb_journeys;

  /// No description provided for @home_eb_stays.
  ///
  /// In en, this message translates to:
  /// **'Rest well'**
  String get home_eb_stays;

  /// No description provided for @home_eb_events.
  ///
  /// In en, this message translates to:
  /// **'In the diary'**
  String get home_eb_events;

  /// No description provided for @home_eb_eat.
  ///
  /// In en, this message translates to:
  /// **'Table for two'**
  String get home_eb_eat;

  /// No description provided for @deposit_title.
  ///
  /// In en, this message translates to:
  /// **'Refundable security deposit'**
  String get deposit_title;

  /// No description provided for @deposit_body.
  ///
  /// In en, this message translates to:
  /// **'Paid with your rental and held while you have the car. It is returned in full when the car comes back as it left: same fuel, no new damage, on time.'**
  String get deposit_body;

  /// No description provided for @deposit_short.
  ///
  /// In en, this message translates to:
  /// **'Not part of the total above. Paid at pick-up and returned when the car comes back as it left.'**
  String get deposit_short;

  /// No description provided for @home_far_sub.
  ///
  /// In en, this message translates to:
  /// **'Choose a place to see what is on there today'**
  String get home_far_sub;

  /// No description provided for @home_pick_place.
  ///
  /// In en, this message translates to:
  /// **'Choose a place'**
  String get home_pick_place;

  /// No description provided for @home_open_now.
  ///
  /// In en, this message translates to:
  /// **'Open now'**
  String get home_open_now;

  /// No description provided for @home_none_open.
  ///
  /// In en, this message translates to:
  /// **'Nothing here is open right now.'**
  String get home_none_open;

  /// No description provided for @home_tonight_title.
  ///
  /// In en, this message translates to:
  /// **'Tonight'**
  String get home_tonight_title;

  /// No description provided for @home_tonight_sub.
  ///
  /// In en, this message translates to:
  /// **'Golden hour first, then a table'**
  String get home_tonight_sub;

  /// No description provided for @home_tonight_then.
  ///
  /// In en, this message translates to:
  /// **'Then dinner'**
  String get home_tonight_then;

  /// No description provided for @occasion_book.
  ///
  /// In en, this message translates to:
  /// **'Book tickets'**
  String get occasion_book;

  /// No description provided for @club_benefit_discounts.
  ///
  /// In en, this message translates to:
  /// **'Qualify for more discounts'**
  String get club_benefit_discounts;

  /// No description provided for @club_benefit_trips_sub.
  ///
  /// In en, this message translates to:
  /// **'Build as many trips as you like'**
  String get club_benefit_trips_sub;

  /// No description provided for @club_benefit_days_sub.
  ///
  /// In en, this message translates to:
  /// **'A new day, any day'**
  String get club_benefit_days_sub;

  /// No description provided for @club_benefit_discounts_sub.
  ///
  /// In en, this message translates to:
  /// **'Members\' offers on stays and experiences'**
  String get club_benefit_discounts_sub;

  /// No description provided for @pmd_place_title.
  ///
  /// In en, this message translates to:
  /// **'Where shall we plan your day?'**
  String get pmd_place_title;

  /// No description provided for @pmd_place_body.
  ///
  /// In en, this message translates to:
  /// **'Use your location or choose a place, and Tanova plans today around its weather.'**
  String get pmd_place_body;

  /// No description provided for @pmd_weather_title.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t get the weather'**
  String get pmd_weather_title;

  /// No description provided for @pmd_weather_body.
  ///
  /// In en, this message translates to:
  /// **'Plan my day needs today’s forecast for {city}. Check your connection and try again.'**
  String pmd_weather_body(String city);

  /// No description provided for @pmd_other_place.
  ///
  /// In en, this message translates to:
  /// **'Choose another place'**
  String get pmd_other_place;

  /// No description provided for @search_destinations_hint.
  ///
  /// In en, this message translates to:
  /// **'Search destinations…'**
  String get search_destinations_hint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'fr', 'ja'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
    case 'ja':
      return AppLocalizationsJa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
