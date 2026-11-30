import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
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

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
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
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// App name. Must stay "Easy Farm" in every language.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm'**
  String get appTitle;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @exitDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Are you sure?'**
  String get exitDialogTitle;

  /// No description provided for @exitDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Do you want to exit Easy Farm'**
  String get exitDialogBody;

  /// No description provided for @drawerHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get drawerHome;

  /// No description provided for @drawerContactUs.
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get drawerContactUs;

  /// No description provided for @drawerHelpSupport.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get drawerHelpSupport;

  /// No description provided for @myProvince.
  ///
  /// In en, this message translates to:
  /// **'My Province'**
  String get myProvince;

  /// No description provided for @myRegion.
  ///
  /// In en, this message translates to:
  /// **'My Region'**
  String get myRegion;

  /// No description provided for @selectYourProvince.
  ///
  /// In en, this message translates to:
  /// **'Select Your Province'**
  String get selectYourProvince;

  /// No description provided for @selectYourRegion.
  ///
  /// In en, this message translates to:
  /// **'Select Your Region'**
  String get selectYourRegion;

  /// No description provided for @regionOption.
  ///
  /// In en, this message translates to:
  /// **'Region {code}'**
  String regionOption(String code);

  /// Shown under the province picker. code is empty until a province is chosen.
  ///
  /// In en, this message translates to:
  /// **'Estimate Region {code}'**
  String estimateRegion(String code);

  /// No description provided for @recommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get recommended;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchHint;

  /// No description provided for @contactUsTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get contactUsTitle;

  /// No description provided for @callUs.
  ///
  /// In en, this message translates to:
  /// **'Call Us'**
  String get callUs;

  /// No description provided for @emailUs.
  ///
  /// In en, this message translates to:
  /// **'Email Us'**
  String get emailUs;

  /// No description provided for @callSeedCo.
  ///
  /// In en, this message translates to:
  /// **'Call SeedCo'**
  String get callSeedCo;

  /// No description provided for @callFarmAndCity.
  ///
  /// In en, this message translates to:
  /// **'Call Farm and City'**
  String get callFarmAndCity;

  /// No description provided for @callAma.
  ///
  /// In en, this message translates to:
  /// **'Call AMA'**
  String get callAma;

  /// No description provided for @couldNotOpen.
  ///
  /// In en, this message translates to:
  /// **'Could not open {target}'**
  String couldNotOpen(String target);

  /// No description provided for @helpSupportTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get helpSupportTitle;

  /// No description provided for @faqTitle.
  ///
  /// In en, this message translates to:
  /// **'Frequently Asked Questions'**
  String get faqTitle;

  /// No description provided for @faqSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Do you have any questions for Easy Farm? Use the answers below.'**
  String get faqSubtitle;

  /// No description provided for @faq1Question.
  ///
  /// In en, this message translates to:
  /// **'Where can I get the appropriate fertilizers, seeds and agrochemicals?'**
  String get faq1Question;

  /// No description provided for @faq1Answer.
  ///
  /// In en, this message translates to:
  /// **'There are a number of shops that sell fertilizers, seeds and agrochemicals in Zimbabwe. Amongst them are:\nSeedco\nFarm and City\nVeterinary\n\nYou can contact your regional farmer for more assistance.'**
  String get faq1Answer;

  /// No description provided for @faq2Question.
  ///
  /// In en, this message translates to:
  /// **'Who do I contact when I want to sell my produce?'**
  String get faq2Question;

  /// No description provided for @faq2Answer.
  ///
  /// In en, this message translates to:
  /// **'After harvesting your crops, you can sell your produce to the Grain Marketing Board.\nYou can contact them on the following numbers:\n+263 24 2701870-95,\n+263 24 2701898\n\nAlternatively you can contact your regional farmer for assistance.'**
  String get faq2Answer;

  /// No description provided for @faq3Question.
  ///
  /// In en, this message translates to:
  /// **'Is the Easy Farm app right for me?'**
  String get faq3Question;

  /// No description provided for @faq3Answer.
  ///
  /// In en, this message translates to:
  /// **'The Easy Farm app is a MUST for all the youth in farming and farmers wishing to improve the quality of their produce and increase productivity.\n\nTalk of FARMING MADE EASY!'**
  String get faq3Answer;

  /// No description provided for @cantFindAnswer.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get your answer?'**
  String get cantFindAnswer;

  /// No description provided for @submitQueryBelow.
  ///
  /// In en, this message translates to:
  /// **'Submit your query below.'**
  String get submitQueryBelow;

  /// No description provided for @enterYourName.
  ///
  /// In en, this message translates to:
  /// **'Enter Your Name'**
  String get enterYourName;

  /// No description provided for @enterYourContact.
  ///
  /// In en, this message translates to:
  /// **'Enter Your Contact'**
  String get enterYourContact;

  /// No description provided for @enterYourQuery.
  ///
  /// In en, this message translates to:
  /// **'Enter Your Query'**
  String get enterYourQuery;

  /// No description provided for @queryEmailSubject.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm query'**
  String get queryEmailSubject;

  /// No description provided for @queryEmailBody.
  ///
  /// In en, this message translates to:
  /// **'Name: {name}\nContact: {contact}\n\n{query}'**
  String queryEmailBody(String name, String contact, String query);

  /// No description provided for @loadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load farm information. Please restart Easy Farm.'**
  String get loadError;

  /// No description provided for @sourceRef.
  ///
  /// In en, this message translates to:
  /// **'Source: {file}, page {page}'**
  String sourceRef(String file, int page);

  /// No description provided for @guidanceNote.
  ///
  /// In en, this message translates to:
  /// **'This is guidance, not a guarantee. For advice on your farm, talk to your AGRITEX extension officer or a seed company agronomist.'**
  String get guidanceNote;

  /// No description provided for @soilAndLimeTitle.
  ///
  /// In en, this message translates to:
  /// **'Soil and lime'**
  String get soilAndLimeTitle;

  /// No description provided for @soilAndLimeOpen.
  ///
  /// In en, this message translates to:
  /// **'Soil and lime: why pH matters'**
  String get soilAndLimeOpen;

  /// No description provided for @calculatorsTitle.
  ///
  /// In en, this message translates to:
  /// **'Farm calculators'**
  String get calculatorsTitle;

  /// No description provided for @calcEnterNumbers.
  ///
  /// In en, this message translates to:
  /// **'Enter numbers to see the answer.'**
  String get calcEnterNumbers;

  /// No description provided for @calcPopulationTitle.
  ///
  /// In en, this message translates to:
  /// **'Plant population'**
  String get calcPopulationTitle;

  /// No description provided for @calcRowSpacingCm.
  ///
  /// In en, this message translates to:
  /// **'Row spacing (cm)'**
  String get calcRowSpacingCm;

  /// No description provided for @calcStationSpacingCm.
  ///
  /// In en, this message translates to:
  /// **'Spacing between plant stations (cm)'**
  String get calcStationSpacingCm;

  /// No description provided for @calcPlantsPerStation.
  ///
  /// In en, this message translates to:
  /// **'Plants per station'**
  String get calcPlantsPerStation;

  /// No description provided for @calcPopulationResult.
  ///
  /// In en, this message translates to:
  /// **'{plants} plants per hectare'**
  String calcPopulationResult(String plants);

  /// No description provided for @calcFertilizerTitle.
  ///
  /// In en, this message translates to:
  /// **'Fertiliser converter'**
  String get calcFertilizerTitle;

  /// No description provided for @calcKgPerHa.
  ///
  /// In en, this message translates to:
  /// **'kg per hectare'**
  String get calcKgPerHa;

  /// No description provided for @calcFertilizerResult.
  ///
  /// In en, this message translates to:
  /// **'{bags} bags (50 kg) per hectare\n{kgAcre} kg per acre'**
  String calcFertilizerResult(String bags, String kgAcre);

  /// No description provided for @calcKnapsackTitle.
  ///
  /// In en, this message translates to:
  /// **'Knapsack mix'**
  String get calcKnapsackTitle;

  /// No description provided for @calcSprayVolume.
  ///
  /// In en, this message translates to:
  /// **'Spray volume (litres per hectare)'**
  String get calcSprayVolume;

  /// No description provided for @calcTankSize.
  ///
  /// In en, this message translates to:
  /// **'Knapsack size (litres)'**
  String get calcTankSize;

  /// No description provided for @calcLabelRate.
  ///
  /// In en, this message translates to:
  /// **'Label rate per hectare (mL or g)'**
  String get calcLabelRate;

  /// No description provided for @calcLabelRateNote.
  ///
  /// In en, this message translates to:
  /// **'Use the rate printed on the product label. Easy Farm never suggests a rate.'**
  String get calcLabelRateNote;

  /// No description provided for @calcKnapsackResult.
  ///
  /// In en, this message translates to:
  /// **'{tanks} knapsacks per hectare\n{product} mL or g of product per knapsack'**
  String calcKnapsackResult(String tanks, String product);

  /// No description provided for @calcYieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Maize yield forecast'**
  String get calcYieldTitle;

  /// No description provided for @calcYieldHelp.
  ///
  /// In en, this message translates to:
  /// **'Reap the cobs from 20 m² (22 m of row at 90 cm, or 26.6 m at 75 cm). Shell, weigh and measure moisture. Do 3–4 samples far apart.'**
  String get calcYieldHelp;

  /// No description provided for @calcYieldSample.
  ///
  /// In en, this message translates to:
  /// **'Sample {n}: grain from 20 m² (kg)'**
  String calcYieldSample(int n);

  /// No description provided for @calcMoisture.
  ///
  /// In en, this message translates to:
  /// **'Grain moisture (%)'**
  String get calcMoisture;

  /// No description provided for @calcYieldResult.
  ///
  /// In en, this message translates to:
  /// **'About {tonnes} tonnes per hectare at 12.5% moisture'**
  String calcYieldResult(String tonnes);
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
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
