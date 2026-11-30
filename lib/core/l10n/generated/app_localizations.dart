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

  /// Text used when sharing the app. Reserved for a later share feature.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm: free crop guides for your farming region in Zimbabwe.'**
  String get shareText;

  /// Title of every notification. Reserved for later.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm'**
  String get notificationTitle;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabCrops.
  ///
  /// In en, this message translates to:
  /// **'Crops'**
  String get tabCrops;

  /// No description provided for @tabScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get tabScan;

  /// No description provided for @tabChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get tabChat;

  /// No description provided for @tabMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get tabMore;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @pressBackAgainToExit.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit Easy Farm'**
  String get pressBackAgainToExit;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard your answers?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'What you typed will be lost.'**
  String get discardBody;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get comingSoon;

  /// No description provided for @loadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load farm information.'**
  String get loadError;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingStart.
  ///
  /// In en, this message translates to:
  /// **'Choose my region'**
  String get onboardingStart;

  /// No description provided for @onboarding1Title.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Easy Farm'**
  String get onboarding1Title;

  /// No description provided for @onboarding1Body.
  ///
  /// In en, this message translates to:
  /// **'Simple crop guides for Zimbabwean farmers. They work without data once installed.'**
  String get onboarding1Body;

  /// No description provided for @onboarding2Title.
  ///
  /// In en, this message translates to:
  /// **'Advice for your region'**
  String get onboarding2Title;

  /// No description provided for @onboarding2Body.
  ///
  /// In en, this message translates to:
  /// **'Tell us your natural region (I to V). We show the crops that suit your rainfall and when to plant them.'**
  String get onboarding2Body;

  /// No description provided for @onboarding3Title.
  ///
  /// In en, this message translates to:
  /// **'Guidance, not a guarantee'**
  String get onboarding3Title;

  /// No description provided for @onboarding3Body.
  ///
  /// In en, this message translates to:
  /// **'Use Easy Farm alongside your AGRITEX extension officer or a seed company agronomist.'**
  String get onboarding3Body;

  /// No description provided for @regionPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your region'**
  String get regionPickerTitle;

  /// No description provided for @regionPickerIntro.
  ///
  /// In en, this message translates to:
  /// **'Natural regions are based on how much rain falls each year. Pick the one your farm is in.'**
  String get regionPickerIntro;

  /// No description provided for @regionPickerProvinceLabel.
  ///
  /// In en, this message translates to:
  /// **'Not sure? Choose your province'**
  String get regionPickerProvinceLabel;

  /// No description provided for @regionPickerProvinceNone.
  ///
  /// In en, this message translates to:
  /// **'Any province'**
  String get regionPickerProvinceNone;

  /// No description provided for @regionPickerProvinceHint.
  ///
  /// In en, this message translates to:
  /// **'{province} has areas in {count, plural, =1{1 region} other{{count} regions}}. Choose the one that matches the rain on your farm.'**
  String regionPickerProvinceHint(String province, int count);

  /// No description provided for @regionPickerAskExpert.
  ///
  /// In en, this message translates to:
  /// **'Still not sure? Ask your AGRITEX extension officer which natural region your farm is in.'**
  String get regionPickerAskExpert;

  /// No description provided for @regionPickerConfirm.
  ///
  /// In en, this message translates to:
  /// **'Use this region'**
  String get regionPickerConfirm;

  /// No description provided for @regionOption.
  ///
  /// In en, this message translates to:
  /// **'Region {code}'**
  String regionOption(String code);

  /// No description provided for @rainfallRange.
  ///
  /// In en, this message translates to:
  /// **'{min}–{max} mm of rain a year'**
  String rainfallRange(int min, int max);

  /// No description provided for @rainfallAbove.
  ///
  /// In en, this message translates to:
  /// **'More than {min} mm of rain a year'**
  String rainfallAbove(int min);

  /// No description provided for @rainfallBelow.
  ///
  /// In en, this message translates to:
  /// **'Less than {max} mm of rain a year'**
  String rainfallBelow(int max);

  /// No description provided for @greetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get greetingEvening;

  /// No description provided for @homeYourRegion.
  ///
  /// In en, this message translates to:
  /// **'Your region'**
  String get homeYourRegion;

  /// No description provided for @homeChangeRegion.
  ///
  /// In en, this message translates to:
  /// **'Change region'**
  String get homeChangeRegion;

  /// No description provided for @weatherTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get weatherTitle;

  /// No description provided for @weatherPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Rain and temperature for your area will appear here soon.'**
  String get weatherPlaceholder;

  /// No description provided for @plantNowTitle.
  ///
  /// In en, this message translates to:
  /// **'What to plant now'**
  String get plantNowTitle;

  /// No description provided for @plantNowEmpty.
  ///
  /// In en, this message translates to:
  /// **'None of your region\'s crops are usually planted this month.'**
  String get plantNowEmpty;

  /// No description provided for @plantNowNext.
  ///
  /// In en, this message translates to:
  /// **'Coming up next: {crops}'**
  String plantNowNext(String crops);

  /// No description provided for @checkMyCrop.
  ///
  /// In en, this message translates to:
  /// **'Check my crop'**
  String get checkMyCrop;

  /// No description provided for @checkMyCropBody.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of your crop to check its growth and health.'**
  String get checkMyCropBody;

  /// No description provided for @cropsTitle.
  ///
  /// In en, this message translates to:
  /// **'Crops'**
  String get cropsTitle;

  /// No description provided for @cropsRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended for {region}'**
  String cropsRecommended(String region);

  /// No description provided for @cropsOther.
  ///
  /// In en, this message translates to:
  /// **'Other crops'**
  String get cropsOther;

  /// No description provided for @statusPlantNow.
  ///
  /// In en, this message translates to:
  /// **'Plant now'**
  String get statusPlantNow;

  /// No description provided for @statusSoon.
  ///
  /// In en, this message translates to:
  /// **'Plant soon'**
  String get statusSoon;

  /// No description provided for @statusGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get statusGood;

  /// No description provided for @statusWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get statusWatch;

  /// No description provided for @statusActNow.
  ///
  /// In en, this message translates to:
  /// **'Act now'**
  String get statusActNow;

  /// No description provided for @cropGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'{crop} guide'**
  String cropGuideTitle(String crop);

  /// No description provided for @tabPlanting.
  ///
  /// In en, this message translates to:
  /// **'Planting'**
  String get tabPlanting;

  /// No description provided for @tabFertilizer.
  ///
  /// In en, this message translates to:
  /// **'Fertilizer'**
  String get tabFertilizer;

  /// No description provided for @tabWeeds.
  ///
  /// In en, this message translates to:
  /// **'Weeds'**
  String get tabWeeds;

  /// No description provided for @tabDiseases.
  ///
  /// In en, this message translates to:
  /// **'Diseases'**
  String get tabDiseases;

  /// No description provided for @tabVarieties.
  ///
  /// In en, this message translates to:
  /// **'Seed varieties'**
  String get tabVarieties;

  /// No description provided for @fromSeedCo.
  ///
  /// In en, this message translates to:
  /// **'From the Seed Co guides'**
  String get fromSeedCo;

  /// No description provided for @fromEasyFarm.
  ///
  /// In en, this message translates to:
  /// **'From the Easy Farm guide'**
  String get fromEasyFarm;

  /// No description provided for @needsReview.
  ///
  /// In en, this message translates to:
  /// **'Being checked by an agronomist'**
  String get needsReview;

  /// No description provided for @sourceRef.
  ///
  /// In en, this message translates to:
  /// **'Source: {file}, page {page}'**
  String sourceRef(String file, int page);

  /// No description provided for @diseaseCause.
  ///
  /// In en, this message translates to:
  /// **'Cause'**
  String get diseaseCause;

  /// No description provided for @diseaseSymptoms.
  ///
  /// In en, this message translates to:
  /// **'Signs'**
  String get diseaseSymptoms;

  /// No description provided for @diseaseTreatment.
  ///
  /// In en, this message translates to:
  /// **'Treatment'**
  String get diseaseTreatment;

  /// No description provided for @diseasePrevention.
  ///
  /// In en, this message translates to:
  /// **'Prevention'**
  String get diseasePrevention;

  /// No description provided for @noDiseaseInfo.
  ///
  /// In en, this message translates to:
  /// **'No disease information yet for this crop.'**
  String get noDiseaseInfo;

  /// No description provided for @seedCatalogueComingSoon.
  ///
  /// In en, this message translates to:
  /// **'A full seed catalogue with prices and suppliers is coming soon.'**
  String get seedCatalogueComingSoon;

  /// No description provided for @guidanceNote.
  ///
  /// In en, this message translates to:
  /// **'This is guidance, not a guarantee. For advice on your farm, talk to your AGRITEX extension officer or a seed company agronomist.'**
  String get guidanceNote;

  /// No description provided for @talkToExpert.
  ///
  /// In en, this message translates to:
  /// **'Talk to an expert'**
  String get talkToExpert;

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

  /// No description provided for @scanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get scanTitle;

  /// No description provided for @scanPlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop check is coming'**
  String get scanPlaceholderTitle;

  /// No description provided for @scanPlaceholderBody.
  ///
  /// In en, this message translates to:
  /// **'Soon you can photograph a plant to check its growth stage and look for pests, diseases or hunger signs.'**
  String get scanPlaceholderBody;

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chatTitle;

  /// No description provided for @chatPlaceholderTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask Easy Farm is coming'**
  String get chatPlaceholderTitle;

  /// No description provided for @chatPlaceholderBody.
  ///
  /// In en, this message translates to:
  /// **'Soon you can ask farming questions in plain English and get answers based on the Seed Co guides.'**
  String get chatPlaceholderBody;

  /// No description provided for @moreTitle.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get moreTitle;

  /// No description provided for @moreMyRegion.
  ///
  /// In en, this message translates to:
  /// **'My region'**
  String get moreMyRegion;

  /// No description provided for @moreNoRegion.
  ///
  /// In en, this message translates to:
  /// **'Not chosen yet'**
  String get moreNoRegion;

  /// No description provided for @contactUsTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get contactUsTitle;

  /// No description provided for @helpSupportTitle.
  ///
  /// In en, this message translates to:
  /// **'Help & Support'**
  String get helpSupportTitle;

  /// No description provided for @aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About Easy Farm'**
  String get aboutTitle;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @callUs.
  ///
  /// In en, this message translates to:
  /// **'Call us'**
  String get callUs;

  /// No description provided for @emailUs.
  ///
  /// In en, this message translates to:
  /// **'Email us'**
  String get emailUs;

  /// No description provided for @callSeedCo.
  ///
  /// In en, this message translates to:
  /// **'Call Seed Co'**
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

  /// No description provided for @faqTitle.
  ///
  /// In en, this message translates to:
  /// **'Frequently asked questions'**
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
  /// **'Couldn\'t find your answer?'**
  String get cantFindAnswer;

  /// No description provided for @submitQueryBelow.
  ///
  /// In en, this message translates to:
  /// **'Send us your question below.'**
  String get submitQueryBelow;

  /// No description provided for @enterYourName.
  ///
  /// In en, this message translates to:
  /// **'Your name'**
  String get enterYourName;

  /// No description provided for @enterYourContact.
  ///
  /// In en, this message translates to:
  /// **'Your phone or email'**
  String get enterYourContact;

  /// No description provided for @enterYourQuery.
  ///
  /// In en, this message translates to:
  /// **'Your question'**
  String get enterYourQuery;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get submit;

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

  /// No description provided for @aboutBody.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm gives Zimbabwean farmers simple crop guides for their natural region: when to plant, how to fertilise, and how to control weeds, pests and diseases.'**
  String get aboutBody;

  /// No description provided for @aboutSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get aboutSources;

  /// No description provided for @aboutSourcesBody.
  ///
  /// In en, this message translates to:
  /// **'Crop facts come from Seed Co guides. Each fact shows the document and page it came from.'**
  String get aboutSourcesBody;

  /// No description provided for @aboutLicences.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get aboutLicences;

  /// No description provided for @settingsAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as phone'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageValue.
  ///
  /// In en, this message translates to:
  /// **'English (Shona and Ndebele coming later)'**
  String get settingsLanguageValue;

  /// No description provided for @settingsReplayOnboarding.
  ///
  /// In en, this message translates to:
  /// **'Show the welcome screens again'**
  String get settingsReplayOnboarding;

  /// No description provided for @settingsReplayOnboardingDone.
  ///
  /// In en, this message translates to:
  /// **'The welcome screens will show next time you open Easy Farm.'**
  String get settingsReplayOnboardingDone;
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
    'that was used.',
  );
}
