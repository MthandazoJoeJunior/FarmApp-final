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
  /// **'Easy Farm Assistant'**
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

  /// No description provided for @setFarmLocation.
  ///
  /// In en, this message translates to:
  /// **'Set farm location'**
  String get setFarmLocation;

  /// No description provided for @setFarmLocationBody.
  ///
  /// In en, this message translates to:
  /// **'Tell Easy Farm where your farm is to see local rain, temperatures and advice.'**
  String get setFarmLocationBody;

  /// No description provided for @todayWeather.
  ///
  /// In en, this message translates to:
  /// **'Today: {max}° / {min}°, {rain} mm of rain'**
  String todayWeather(String max, String min, String rain);

  /// No description provided for @next3DaysRain.
  ///
  /// In en, this message translates to:
  /// **'Next 3 days: {rain} mm of rain'**
  String next3DaysRain(String rain);

  /// No description provided for @updatedAgo.
  ///
  /// In en, this message translates to:
  /// **'Updated {when}'**
  String updatedAgo(String when);

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'just now'**
  String get justNow;

  /// No description provided for @minutesAgo.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 minute ago} other{{n} minutes ago}}'**
  String minutesAgo(int n);

  /// No description provided for @hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 hour ago} other{{n} hours ago}}'**
  String hoursAgo(int n);

  /// No description provided for @daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =1{1 day ago} other{{n} days ago}}'**
  String daysAgo(int n);

  /// No description provided for @weatherOfflineNote.
  ///
  /// In en, this message translates to:
  /// **'Could not update. Showing weather from {when}.'**
  String weatherOfflineNote(String when);

  /// No description provided for @weatherUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Weather is not available. Check your internet connection and try again.'**
  String get weatherUnavailable;

  /// No description provided for @rainChartTitle.
  ///
  /// In en, this message translates to:
  /// **'Rain forecast, next 16 days'**
  String get rainChartTitle;

  /// No description provided for @rainChartAxis.
  ///
  /// In en, this message translates to:
  /// **'mm per day'**
  String get rainChartAxis;

  /// No description provided for @temperaturesTitle.
  ///
  /// In en, this message translates to:
  /// **'Temperatures, next 7 days'**
  String get temperaturesTitle;

  /// No description provided for @tempRange.
  ///
  /// In en, this message translates to:
  /// **'{max}° / {min}°'**
  String tempRange(String max, String min);

  /// No description provided for @seasonalTitle.
  ///
  /// In en, this message translates to:
  /// **'Next 3 months'**
  String get seasonalTitle;

  /// No description provided for @seasonalBelow.
  ///
  /// In en, this message translates to:
  /// **'Rain over the next 3 months looks below normal for your area.'**
  String get seasonalBelow;

  /// No description provided for @seasonalNear.
  ///
  /// In en, this message translates to:
  /// **'Rain over the next 3 months looks close to normal for your area.'**
  String get seasonalNear;

  /// No description provided for @seasonalAbove.
  ///
  /// In en, this message translates to:
  /// **'Rain over the next 3 months looks above normal for your area.'**
  String get seasonalAbove;

  /// No description provided for @seasonalUnknown.
  ///
  /// In en, this message translates to:
  /// **'The 3-month outlook is not available right now.'**
  String get seasonalUnknown;

  /// No description provided for @seasonalNote.
  ///
  /// In en, this message translates to:
  /// **'Seasonal outlooks are rough guides, not promises.'**
  String get seasonalNote;

  /// No description provided for @adviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Advice for your farm'**
  String get adviceTitle;

  /// No description provided for @noAdvice.
  ///
  /// In en, this message translates to:
  /// **'No weather advice right now.'**
  String get noAdvice;

  /// No description provided for @adviceWhy.
  ///
  /// In en, this message translates to:
  /// **'Why?'**
  String get adviceWhy;

  /// No description provided for @rainGaugeTitle.
  ///
  /// In en, this message translates to:
  /// **'My rain gauge'**
  String get rainGaugeTitle;

  /// No description provided for @rainGaugeBody.
  ///
  /// In en, this message translates to:
  /// **'Your own readings replace the forecast model\'s rain for those days.'**
  String get rainGaugeBody;

  /// No description provided for @rainGaugeAdd.
  ///
  /// In en, this message translates to:
  /// **'Add reading'**
  String get rainGaugeAdd;

  /// No description provided for @rainGaugeEmpty.
  ///
  /// In en, this message translates to:
  /// **'No readings yet.'**
  String get rainGaugeEmpty;

  /// No description provided for @rainGaugeDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get rainGaugeDate;

  /// No description provided for @rainGaugeMm.
  ///
  /// In en, this message translates to:
  /// **'Rain (mm)'**
  String get rainGaugeMm;

  /// No description provided for @rainGaugeSave.
  ///
  /// In en, this message translates to:
  /// **'Save reading'**
  String get rainGaugeSave;

  /// No description provided for @rainGaugeDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete reading'**
  String get rainGaugeDelete;

  /// No description provided for @rainGaugeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the rain in mm, for example 12.5'**
  String get rainGaugeInvalid;

  /// No description provided for @mmValue.
  ///
  /// In en, this message translates to:
  /// **'{mm} mm'**
  String mmValue(String mm);

  /// No description provided for @openMeteoAttribution.
  ///
  /// In en, this message translates to:
  /// **'Weather data by Open-Meteo.com (CC BY 4.0)'**
  String get openMeteoAttribution;

  /// No description provided for @farmTitle.
  ///
  /// In en, this message translates to:
  /// **'My farm'**
  String get farmTitle;

  /// No description provided for @farmName.
  ///
  /// In en, this message translates to:
  /// **'Farm name'**
  String get farmName;

  /// No description provided for @farmDefaultName.
  ///
  /// In en, this message translates to:
  /// **'My farm'**
  String get farmDefaultName;

  /// No description provided for @farmLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get farmLocation;

  /// No description provided for @useMyLocation.
  ///
  /// In en, this message translates to:
  /// **'Use my location'**
  String get useMyLocation;

  /// No description provided for @locationRationaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Use your location?'**
  String get locationRationaleTitle;

  /// No description provided for @locationRationaleBody.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm uses your phone\'s location only to find your farm\'s weather and natural region. A rounded position (about 1 km) is sent to the weather service, Open-Meteo. Nothing else is shared.'**
  String get locationRationaleBody;

  /// No description provided for @allow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get allow;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @locationDenied.
  ///
  /// In en, this message translates to:
  /// **'Location is off or not allowed. Choose your district instead.'**
  String get locationDenied;

  /// No description provided for @locationFinding.
  ///
  /// In en, this message translates to:
  /// **'Finding your location…'**
  String get locationFinding;

  /// No description provided for @orChooseDistrict.
  ///
  /// In en, this message translates to:
  /// **'Or choose your district'**
  String get orChooseDistrict;

  /// No description provided for @districtLabel.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get districtLabel;

  /// No description provided for @locationNear.
  ///
  /// In en, this message translates to:
  /// **'Near {district}, {province}'**
  String locationNear(String district, String province);

  /// No description provided for @regionHint.
  ///
  /// In en, this message translates to:
  /// **'Farms near {district} are usually in {region}. Your chosen region is {current}.'**
  String regionHint(String district, String region, String current);

  /// No description provided for @regionFromLocation.
  ///
  /// In en, this message translates to:
  /// **'Near {district}: usually {region}. Check this matches the rain on your farm.'**
  String regionFromLocation(String district, String region);

  /// No description provided for @changeRegion.
  ///
  /// In en, this message translates to:
  /// **'Change region'**
  String get changeRegion;

  /// No description provided for @farmIrrigated.
  ///
  /// In en, this message translates to:
  /// **'I can irrigate'**
  String get farmIrrigated;

  /// No description provided for @farmSoil.
  ///
  /// In en, this message translates to:
  /// **'Soil'**
  String get farmSoil;

  /// No description provided for @soilSand.
  ///
  /// In en, this message translates to:
  /// **'Sandy'**
  String get soilSand;

  /// No description provided for @soilClay.
  ///
  /// In en, this message translates to:
  /// **'Clay'**
  String get soilClay;

  /// No description provided for @farmCrops.
  ///
  /// In en, this message translates to:
  /// **'Crops I grow'**
  String get farmCrops;

  /// No description provided for @farmCropsBody.
  ///
  /// In en, this message translates to:
  /// **'Add a planting date to get advice for each stage, such as frost at flowering.'**
  String get farmCropsBody;

  /// No description provided for @plantedOn.
  ///
  /// In en, this message translates to:
  /// **'Planted {date}'**
  String plantedOn(String date);

  /// No description provided for @setPlantingDate.
  ///
  /// In en, this message translates to:
  /// **'Add planting date'**
  String get setPlantingDate;

  /// No description provided for @saveFarm.
  ///
  /// In en, this message translates to:
  /// **'Save farm'**
  String get saveFarm;

  /// No description provided for @farmNeedsLocation.
  ///
  /// In en, this message translates to:
  /// **'Choose a location first.'**
  String get farmNeedsLocation;

  /// No description provided for @moreMyFarm.
  ///
  /// In en, this message translates to:
  /// **'My farm'**
  String get moreMyFarm;

  /// No description provided for @plantingStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Plant now?'**
  String get plantingStatusTitle;

  /// No description provided for @signalPlantNow.
  ///
  /// In en, this message translates to:
  /// **'Plant now'**
  String get signalPlantNow;

  /// No description provided for @signalWait.
  ///
  /// In en, this message translates to:
  /// **'Wait'**
  String get signalWait;

  /// No description provided for @signalLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get signalLate;

  /// No description provided for @signalOutOfWindow.
  ///
  /// In en, this message translates to:
  /// **'Not planting time'**
  String get signalOutOfWindow;

  /// No description provided for @outOfWindowBody.
  ///
  /// In en, this message translates to:
  /// **'It is not planting time for this crop in your area.'**
  String get outOfWindowBody;

  /// No description provided for @plantingNeedsFarm.
  ///
  /// In en, this message translates to:
  /// **'Set your farm location to see a live Plant now / Wait signal.'**
  String get plantingNeedsFarm;

  /// No description provided for @hoeTest.
  ///
  /// In en, this message translates to:
  /// **'The app cannot measure soil moisture: dig with a hoe to check the soil is wet deep enough before planting.'**
  String get hoeTest;

  /// No description provided for @weatherAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Weather alerts'**
  String get weatherAlertsTitle;

  /// No description provided for @weatherAlertsBody.
  ///
  /// In en, this message translates to:
  /// **'At most one alert a day: when it is time to plant a crop you grow, or when a dry spell or heavy rain is coming. Checked when Easy Farm is opened.'**
  String get weatherAlertsBody;

  /// No description provided for @weatherAlertsDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are not allowed on this phone.'**
  String get weatherAlertsDenied;

  /// No description provided for @seedTopPicks.
  ///
  /// In en, this message translates to:
  /// **'Top picks for your farm'**
  String get seedTopPicks;

  /// No description provided for @seedTopPicksNeedRegion.
  ///
  /// In en, this message translates to:
  /// **'Choose your region to see the best varieties for your farm.'**
  String get seedTopPicksNeedRegion;

  /// No description provided for @seedReasonLateStart.
  ///
  /// In en, this message translates to:
  /// **'Matures in about {days} days, which suits your late start'**
  String seedReasonLateStart(int days);

  /// No description provided for @seedReasonDrought.
  ///
  /// In en, this message translates to:
  /// **'Drought tolerant, which helps if the season is drier than normal'**
  String get seedReasonDrought;

  /// No description provided for @seedReasonHighYield.
  ///
  /// In en, this message translates to:
  /// **'High yield potential (up to {yield} t/ha) for a wetter season'**
  String seedReasonHighYield(String yield);

  /// No description provided for @seedReasonDisease.
  ///
  /// In en, this message translates to:
  /// **'Tolerates {disease}, a concern on your farm'**
  String seedReasonDisease(String disease);

  /// No description provided for @seedReasonFits.
  ///
  /// In en, this message translates to:
  /// **'Matures in about {days} days, which fits the {left} days left in your season'**
  String seedReasonFits(int days, int left);

  /// No description provided for @seedReasonListed.
  ///
  /// In en, this message translates to:
  /// **'Listed by the seed company for {region} ({water})'**
  String seedReasonListed(String region, String water);

  /// No description provided for @seedReasonRegionUnknown.
  ///
  /// In en, this message translates to:
  /// **'The seed company does not say which regions it suits — check before buying'**
  String get seedReasonRegionUnknown;

  /// No description provided for @seedReasonDaysUnknown.
  ///
  /// In en, this message translates to:
  /// **'Days to maturity are not published'**
  String get seedReasonDaysUnknown;

  /// No description provided for @seedReasonNoneFit.
  ///
  /// In en, this message translates to:
  /// **'Even this needs about {days} days and only {left} are left — think about irrigation or another crop'**
  String seedReasonNoneFit(int days, int left);

  /// No description provided for @seedSpreadTitle.
  ///
  /// In en, this message translates to:
  /// **'Spread the risk'**
  String get seedSpreadTitle;

  /// No description provided for @seedSpreadFull.
  ///
  /// In en, this message translates to:
  /// **'Plant about half your maize with {main}, a quarter with the earlier {earlier} and a quarter with the later {later}. Plant {later} first and {earlier} last.'**
  String seedSpreadFull(String main, String earlier, String later);

  /// No description provided for @seedSpreadEarlier.
  ///
  /// In en, this message translates to:
  /// **'Plant about three quarters of your maize with {main} and a quarter with the earlier {earlier}. Plant {earlier} last.'**
  String seedSpreadEarlier(String main, String earlier);

  /// No description provided for @seedSpreadLater.
  ///
  /// In en, this message translates to:
  /// **'Plant about three quarters of your maize with {main} and a quarter with the later {later}. Plant {later} first.'**
  String seedSpreadLater(String main, String later);

  /// No description provided for @seedTryNew.
  ///
  /// In en, this message translates to:
  /// **'Try a new hybrid on a small area to compare it with the ones you know.'**
  String get seedTryNew;

  /// No description provided for @seedCertifiedTip.
  ///
  /// In en, this message translates to:
  /// **'Buy certified seed in sealed, labelled bags from registered agro-dealers.'**
  String get seedCertifiedTip;

  /// No description provided for @seedNotSponsored.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm is not sponsored by any seed company. Varieties are ranked on how well they fit your farm only.'**
  String get seedNotSponsored;

  /// No description provided for @seedSponsored.
  ///
  /// In en, this message translates to:
  /// **'Sponsored'**
  String get seedSponsored;

  /// No description provided for @seedNoVarieties.
  ///
  /// In en, this message translates to:
  /// **'No checked varieties yet for this crop. Ask your agro-dealer or AGRITEX officer.'**
  String get seedNoVarieties;

  /// No description provided for @seedAllVarieties.
  ///
  /// In en, this message translates to:
  /// **'All varieties'**
  String get seedAllVarieties;

  /// No description provided for @seedFilterCompany.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get seedFilterCompany;

  /// No description provided for @seedFilterMaturity.
  ///
  /// In en, this message translates to:
  /// **'Maturity'**
  String get seedFilterMaturity;

  /// No description provided for @seedFilterWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get seedFilterWater;

  /// No description provided for @seedAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get seedAny;

  /// No description provided for @seedDryland.
  ///
  /// In en, this message translates to:
  /// **'dryland'**
  String get seedDryland;

  /// No description provided for @seedIrrigated.
  ///
  /// In en, this message translates to:
  /// **'irrigated'**
  String get seedIrrigated;

  /// No description provided for @seedDrylandLabel.
  ///
  /// In en, this message translates to:
  /// **'Dryland'**
  String get seedDrylandLabel;

  /// No description provided for @seedIrrigatedLabel.
  ///
  /// In en, this message translates to:
  /// **'Irrigated'**
  String get seedIrrigatedLabel;

  /// No description provided for @maturityUltraEarly.
  ///
  /// In en, this message translates to:
  /// **'Ultra-early'**
  String get maturityUltraEarly;

  /// No description provided for @maturityVeryEarly.
  ///
  /// In en, this message translates to:
  /// **'Very early'**
  String get maturityVeryEarly;

  /// No description provided for @maturityEarly.
  ///
  /// In en, this message translates to:
  /// **'Early'**
  String get maturityEarly;

  /// No description provided for @maturityMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get maturityMedium;

  /// No description provided for @maturityLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get maturityLate;

  /// No description provided for @bandLowveld.
  ///
  /// In en, this message translates to:
  /// **'lowveld'**
  String get bandLowveld;

  /// No description provided for @bandMiddleveld.
  ///
  /// In en, this message translates to:
  /// **'middleveld'**
  String get bandMiddleveld;

  /// No description provided for @bandHighveld.
  ///
  /// In en, this message translates to:
  /// **'highveld'**
  String get bandHighveld;

  /// No description provided for @seedDays.
  ///
  /// In en, this message translates to:
  /// **'{days} days'**
  String seedDays(String days);

  /// No description provided for @seedDaysBand.
  ///
  /// In en, this message translates to:
  /// **'{days} days in the {band}'**
  String seedDaysBand(String days, String band);

  /// No description provided for @seedYield.
  ///
  /// In en, this message translates to:
  /// **'Up to {t} t/ha'**
  String seedYield(String t);

  /// No description provided for @seedDroughtHigh.
  ///
  /// In en, this message translates to:
  /// **'Drought tolerant'**
  String get seedDroughtHigh;

  /// No description provided for @seedDroughtMedium.
  ///
  /// In en, this message translates to:
  /// **'Some drought tolerance'**
  String get seedDroughtMedium;

  /// No description provided for @seedClimateSmart.
  ///
  /// In en, this message translates to:
  /// **'Climate-smart'**
  String get seedClimateSmart;

  /// No description provided for @seedDiseaseT.
  ///
  /// In en, this message translates to:
  /// **'{disease}: tolerant'**
  String seedDiseaseT(String disease);

  /// No description provided for @seedDiseaseMT.
  ///
  /// In en, this message translates to:
  /// **'{disease}: moderately tolerant'**
  String seedDiseaseMT(String disease);

  /// No description provided for @seedInactive.
  ///
  /// In en, this message translates to:
  /// **'Not on the company\'s current list — it may no longer be sold.'**
  String get seedInactive;

  /// No description provided for @seedNeedsReview.
  ///
  /// In en, this message translates to:
  /// **'Some details are still being checked.'**
  String get seedNeedsReview;

  /// No description provided for @seedCompanyUnknown.
  ///
  /// In en, this message translates to:
  /// **'Seed company not named'**
  String get seedCompanyUnknown;

  /// No description provided for @seedDetailCompany.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get seedDetailCompany;

  /// No description provided for @seedDetailMaturity.
  ///
  /// In en, this message translates to:
  /// **'Maturity'**
  String get seedDetailMaturity;

  /// No description provided for @seedDetailDays.
  ///
  /// In en, this message translates to:
  /// **'Days to maturity'**
  String get seedDetailDays;

  /// No description provided for @seedDetailRegionsDryland.
  ///
  /// In en, this message translates to:
  /// **'Regions (dryland)'**
  String get seedDetailRegionsDryland;

  /// No description provided for @seedDetailRegionsIrrigated.
  ///
  /// In en, this message translates to:
  /// **'Regions (irrigated)'**
  String get seedDetailRegionsIrrigated;

  /// No description provided for @seedNotPublished.
  ///
  /// In en, this message translates to:
  /// **'Not published'**
  String get seedNotPublished;

  /// No description provided for @seedDetailYield.
  ///
  /// In en, this message translates to:
  /// **'Yield potential'**
  String get seedDetailYield;

  /// No description provided for @seedDetailSeedRate.
  ///
  /// In en, this message translates to:
  /// **'Seed rate'**
  String get seedDetailSeedRate;

  /// No description provided for @seedKgHa.
  ///
  /// In en, this message translates to:
  /// **'{range} kg/ha'**
  String seedKgHa(String range);

  /// No description provided for @seedDetailPopulation.
  ///
  /// In en, this message translates to:
  /// **'Plant population'**
  String get seedDetailPopulation;

  /// No description provided for @seedPlantsHa.
  ///
  /// In en, this message translates to:
  /// **'{plants} plants/ha'**
  String seedPlantsHa(String plants);

  /// No description provided for @seedPopulationForYield.
  ///
  /// In en, this message translates to:
  /// **'For {t} t/ha: about {plants} plants per hectare'**
  String seedPopulationForYield(int t, String plants);

  /// No description provided for @seedPopulationNoValue.
  ///
  /// In en, this message translates to:
  /// **'The Seed Co table has no figure for this hybrid at {t} t/ha.'**
  String seedPopulationNoValue(int t);

  /// No description provided for @seedExpectedYield.
  ///
  /// In en, this message translates to:
  /// **'Your expected yield'**
  String get seedExpectedYield;

  /// No description provided for @seedDetailGrowth.
  ///
  /// In en, this message translates to:
  /// **'Growth habit'**
  String get seedDetailGrowth;

  /// No description provided for @seedDetailDiseases.
  ///
  /// In en, this message translates to:
  /// **'Disease tolerance'**
  String get seedDetailDiseases;

  /// No description provided for @seedNoTolerantFor.
  ///
  /// In en, this message translates to:
  /// **'No variety is tolerant to {disease}.'**
  String seedNoTolerantFor(String disease);

  /// No description provided for @seedDetailNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get seedDetailNotes;

  /// No description provided for @seedDetailSources.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get seedDetailSources;

  /// No description provided for @seedLastChecked.
  ///
  /// In en, this message translates to:
  /// **'Last checked {date}'**
  String seedLastChecked(String date);

  /// No description provided for @seedCallAgronomist.
  ///
  /// In en, this message translates to:
  /// **'Call agronomist'**
  String get seedCallAgronomist;

  /// No description provided for @seedContactAgronomist.
  ///
  /// In en, this message translates to:
  /// **'Contact an agronomist'**
  String get seedContactAgronomist;

  /// No description provided for @seedWhereToBuy.
  ///
  /// In en, this message translates to:
  /// **'Where to buy'**
  String get seedWhereToBuy;

  /// No description provided for @seedAskAgroDealer.
  ///
  /// In en, this message translates to:
  /// **'Ask your agro-dealer or AGRITEX officer where to buy this seed.'**
  String get seedAskAgroDealer;

  /// No description provided for @seedDocPage.
  ///
  /// In en, this message translates to:
  /// **'{file}, page {page}'**
  String seedDocPage(String file, int page);

  /// No description provided for @finderTitle.
  ///
  /// In en, this message translates to:
  /// **'Variety finder'**
  String get finderTitle;

  /// No description provided for @finderIntro.
  ///
  /// In en, this message translates to:
  /// **'Find seed varieties that suit your area, season and water.'**
  String get finderIntro;

  /// No description provided for @finderProvince.
  ///
  /// In en, this message translates to:
  /// **'Province'**
  String get finderProvince;

  /// No description provided for @finderDistrict.
  ///
  /// In en, this message translates to:
  /// **'District'**
  String get finderDistrict;

  /// No description provided for @finderRegion.
  ///
  /// In en, this message translates to:
  /// **'Natural region'**
  String get finderRegion;

  /// No description provided for @finderCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get finderCrop;

  /// No description provided for @finderSeason.
  ///
  /// In en, this message translates to:
  /// **'Season'**
  String get finderSeason;

  /// No description provided for @seasonSummer.
  ///
  /// In en, this message translates to:
  /// **'Summer'**
  String get seasonSummer;

  /// No description provided for @seasonWinter.
  ///
  /// In en, this message translates to:
  /// **'Winter'**
  String get seasonWinter;

  /// No description provided for @finderWater.
  ///
  /// In en, this message translates to:
  /// **'Water source'**
  String get finderWater;

  /// No description provided for @finderDroughtOnly.
  ///
  /// In en, this message translates to:
  /// **'Drought-resilient only'**
  String get finderDroughtOnly;

  /// No description provided for @finderPlantingDate.
  ///
  /// In en, this message translates to:
  /// **'Planting date'**
  String get finderPlantingDate;

  /// No description provided for @finderResults.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{No varieties match} =1{1 variety} other{{n} varieties}}'**
  String finderResults(int n);

  /// No description provided for @plantNowVariety.
  ///
  /// In en, this message translates to:
  /// **'Try {variety}'**
  String plantNowVariety(String variety);

  /// No description provided for @tabGrow.
  ///
  /// In en, this message translates to:
  /// **'How to grow'**
  String get tabGrow;

  /// No description provided for @cardWhenToPlant.
  ///
  /// In en, this message translates to:
  /// **'When and how to plant'**
  String get cardWhenToPlant;

  /// No description provided for @cardSoilFertiliser.
  ///
  /// In en, this message translates to:
  /// **'Soil and fertiliser'**
  String get cardSoilFertiliser;

  /// No description provided for @cardWeedsCare.
  ///
  /// In en, this message translates to:
  /// **'Weeds, pests and care'**
  String get cardWeedsCare;

  /// No description provided for @cardHarvest.
  ///
  /// In en, this message translates to:
  /// **'Harvest and storage'**
  String get cardHarvest;

  /// No description provided for @cardGoodToKnow.
  ///
  /// In en, this message translates to:
  /// **'Good to know'**
  String get cardGoodToKnow;

  /// No description provided for @growNoInfo.
  ///
  /// In en, this message translates to:
  /// **'Detailed growing advice for this crop is not available yet. Ask your AGRITEX extension officer.'**
  String get growNoInfo;

  /// No description provided for @sourcesTitle.
  ///
  /// In en, this message translates to:
  /// **'Sources'**
  String get sourcesTitle;

  /// No description provided for @moreFromGuide.
  ///
  /// In en, this message translates to:
  /// **'More from the Easy Farm guide'**
  String get moreFromGuide;

  /// No description provided for @sourcePages.
  ///
  /// In en, this message translates to:
  /// **'{document}, page {pages}'**
  String sourcePages(String document, String pages);

  /// No description provided for @sourceEasyFarmGuide.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm crop guide (original app content)'**
  String get sourceEasyFarmGuide;

  /// No description provided for @sourceReviewNote.
  ///
  /// In en, this message translates to:
  /// **'* Being checked by an agronomist'**
  String get sourceReviewNote;

  /// No description provided for @diseasePhotoCredit.
  ///
  /// In en, this message translates to:
  /// **'Photo: {author} · {license}'**
  String diseasePhotoCredit(String author, String license);

  /// No description provided for @diseasePhotosSource.
  ///
  /// In en, this message translates to:
  /// **'Photos: Wikimedia Commons. The author and licence are shown under each photo.'**
  String get diseasePhotosSource;

  /// No description provided for @seedSourcesNote.
  ///
  /// In en, this message translates to:
  /// **'Each variety page shows where its details come from and when they were last checked.'**
  String get seedSourcesNote;

  /// No description provided for @signalPlantingTime.
  ///
  /// In en, this message translates to:
  /// **'Planting time'**
  String get signalPlantingTime;

  /// No description provided for @signalSoon.
  ///
  /// In en, this message translates to:
  /// **'Plant soon'**
  String get signalSoon;

  /// No description provided for @plantingTimeBody.
  ///
  /// In en, this message translates to:
  /// **'This is the usual planting time for this crop. Set your farm location to check whether the rain is right now.'**
  String get plantingTimeBody;

  /// No description provided for @plantSoonBody.
  ///
  /// In en, this message translates to:
  /// **'Planting usually starts next month. Get your land, seed and fertiliser ready.'**
  String get plantSoonBody;

  /// No description provided for @growthCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Growth check'**
  String get growthCheckTitle;

  /// No description provided for @growthCheckIntro.
  ///
  /// In en, this message translates to:
  /// **'Measure your crop from a photo and see if it is growing as it should.'**
  String get growthCheckIntro;

  /// No description provided for @noPlantingsTitle.
  ///
  /// In en, this message translates to:
  /// **'No plantings yet'**
  String get noPlantingsTitle;

  /// No description provided for @noPlantingsBody.
  ///
  /// In en, this message translates to:
  /// **'Add a planting for each field you want to follow.'**
  String get noPlantingsBody;

  /// No description provided for @addPlanting.
  ///
  /// In en, this message translates to:
  /// **'Add a planting'**
  String get addPlanting;

  /// No description provided for @healthCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Health check'**
  String get healthCheckTitle;

  /// No description provided for @healthCheckSoonBody.
  ///
  /// In en, this message translates to:
  /// **'Coming soon: check leaves for pests, diseases and nutrient shortages from a photo.'**
  String get healthCheckSoonBody;

  /// No description provided for @plantingFormNew.
  ///
  /// In en, this message translates to:
  /// **'New planting'**
  String get plantingFormNew;

  /// No description provided for @plantingFormEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit planting'**
  String get plantingFormEdit;

  /// No description provided for @fieldCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop'**
  String get fieldCrop;

  /// No description provided for @fieldVariety.
  ///
  /// In en, this message translates to:
  /// **'Variety'**
  String get fieldVariety;

  /// No description provided for @varietyOther.
  ///
  /// In en, this message translates to:
  /// **'Other / not in the list'**
  String get varietyOther;

  /// No description provided for @fieldVarietyOther.
  ///
  /// In en, this message translates to:
  /// **'Variety name'**
  String get fieldVarietyOther;

  /// No description provided for @fieldFieldName.
  ///
  /// In en, this message translates to:
  /// **'Field name'**
  String get fieldFieldName;

  /// No description provided for @fieldFieldNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Top field'**
  String get fieldFieldNameHint;

  /// No description provided for @fieldPlantingDate.
  ///
  /// In en, this message translates to:
  /// **'Planting date'**
  String get fieldPlantingDate;

  /// No description provided for @fieldEmergenceDate.
  ///
  /// In en, this message translates to:
  /// **'Date the crop came up'**
  String get fieldEmergenceDate;

  /// No description provided for @emergenceHint.
  ///
  /// In en, this message translates to:
  /// **'Optional, but it makes the check more accurate.'**
  String get emergenceHint;

  /// No description provided for @pickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick a date'**
  String get pickDate;

  /// No description provided for @fieldAreaHa.
  ///
  /// In en, this message translates to:
  /// **'Area (hectares)'**
  String get fieldAreaHa;

  /// No description provided for @fieldIrrigated.
  ///
  /// In en, this message translates to:
  /// **'Irrigated'**
  String get fieldIrrigated;

  /// No description provided for @fieldIrrigatedSub.
  ///
  /// In en, this message translates to:
  /// **'Off means dryland (rain-fed)'**
  String get fieldIrrigatedSub;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'Please fill this in'**
  String get requiredField;

  /// No description provided for @emergenceBeforePlanting.
  ///
  /// In en, this message translates to:
  /// **'The crop can\'t come up before it was planted.'**
  String get emergenceBeforePlanting;

  /// No description provided for @dateInFuture.
  ///
  /// In en, this message translates to:
  /// **'This date is in the future.'**
  String get dateInFuture;

  /// No description provided for @plantingTitle.
  ///
  /// In en, this message translates to:
  /// **'{crop} – {field}'**
  String plantingTitle(String crop, String field);

  /// No description provided for @deletePlanting.
  ///
  /// In en, this message translates to:
  /// **'Delete planting'**
  String get deletePlanting;

  /// No description provided for @deletePlantingBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes the planting and all its growth checks and photos.'**
  String get deletePlantingBody;

  /// No description provided for @editPlanting.
  ///
  /// In en, this message translates to:
  /// **'Edit planting'**
  String get editPlanting;

  /// No description provided for @emergedOn.
  ///
  /// In en, this message translates to:
  /// **'Came up {date}'**
  String emergedOn(String date);

  /// No description provided for @emergenceNotRecorded.
  ///
  /// In en, this message translates to:
  /// **'Date the crop came up: not recorded'**
  String get emergenceNotRecorded;

  /// No description provided for @addEmergenceTip.
  ///
  /// In en, this message translates to:
  /// **'Add the date the crop came up for a more accurate check.'**
  String get addEmergenceTip;

  /// No description provided for @areaHa.
  ///
  /// In en, this message translates to:
  /// **'{area} ha'**
  String areaHa(String area);

  /// No description provided for @dayAfterEmergence.
  ///
  /// In en, this message translates to:
  /// **'Day {day} after the crop came up'**
  String dayAfterEmergence(int day);

  /// No description provided for @dayFromPlanting.
  ///
  /// In en, this message translates to:
  /// **'About day {day} after the crop came up (estimated from the planting date)'**
  String dayFromPlanting(int day);

  /// No description provided for @expectedNow.
  ///
  /// In en, this message translates to:
  /// **'Expected now: {min}–{max} cm'**
  String expectedNow(String min, String max);

  /// No description provided for @noBenchmarkCrop.
  ///
  /// In en, this message translates to:
  /// **'No benchmark yet for this crop'**
  String get noBenchmarkCrop;

  /// No description provided for @noBenchmarkCropBody.
  ///
  /// In en, this message translates to:
  /// **'An agronomist has not set expected heights for this crop yet. Your measurements are still saved so you can follow progress.'**
  String get noBenchmarkCropBody;

  /// No description provided for @noBenchmarkDay.
  ///
  /// In en, this message translates to:
  /// **'No benchmark for this day yet'**
  String get noBenchmarkDay;

  /// No description provided for @noBenchmarkDayBody.
  ///
  /// In en, this message translates to:
  /// **'Expected heights are only set for some days so far. Your measurement is still saved.'**
  String get noBenchmarkDayBody;

  /// No description provided for @beforeEmergence.
  ///
  /// In en, this message translates to:
  /// **'The crop has not come up yet.'**
  String get beforeEmergence;

  /// No description provided for @stagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Stages and tasks'**
  String get stagesTitle;

  /// No description provided for @stageNow.
  ///
  /// In en, this message translates to:
  /// **'Now'**
  String get stageNow;

  /// No description provided for @stageNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get stageNext;

  /// No description provided for @stageDates.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String stageDates(String from, String to);

  /// No description provided for @stageFrom.
  ///
  /// In en, this message translates to:
  /// **'From {from}'**
  String stageFrom(String from);

  /// No description provided for @matureHeight.
  ///
  /// In en, this message translates to:
  /// **'{variety} grows to about {cm} cm.'**
  String matureHeight(String variety, String cm);

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTitle;

  /// No description provided for @chartDays.
  ///
  /// In en, this message translates to:
  /// **'Days after the crop came up'**
  String get chartDays;

  /// No description provided for @chartExpected.
  ///
  /// In en, this message translates to:
  /// **'Expected range'**
  String get chartExpected;

  /// No description provided for @chartYours.
  ///
  /// In en, this message translates to:
  /// **'Your crop'**
  String get chartYours;

  /// No description provided for @scansTitle.
  ///
  /// In en, this message translates to:
  /// **'Growth checks'**
  String get scansTitle;

  /// No description provided for @noScansYet.
  ///
  /// In en, this message translates to:
  /// **'No growth checks yet.'**
  String get noScansYet;

  /// No description provided for @newGrowthCheck.
  ///
  /// In en, this message translates to:
  /// **'New growth check'**
  String get newGrowthCheck;

  /// No description provided for @measureGuideTitle.
  ///
  /// In en, this message translates to:
  /// **'How to take the photo'**
  String get measureGuideTitle;

  /// No description provided for @measureStep1.
  ///
  /// In en, this message translates to:
  /// **'Hold a reference upright right next to the plant.'**
  String get measureStep1;

  /// No description provided for @measureStep2.
  ///
  /// In en, this message translates to:
  /// **'Stand about 1 m away.'**
  String get measureStep2;

  /// No description provided for @measureStep3.
  ///
  /// In en, this message translates to:
  /// **'Hold the phone at the middle height of the plant.'**
  String get measureStep3;

  /// No description provided for @measureStep4.
  ///
  /// In en, this message translates to:
  /// **'Keep the whole plant and the whole reference in the photo.'**
  String get measureStep4;

  /// No description provided for @measureSpreadTip.
  ///
  /// In en, this message translates to:
  /// **'Measure 3–5 plants picked across the field, not just the best one.'**
  String get measureSpreadTip;

  /// No description provided for @referenceTitle.
  ///
  /// In en, this message translates to:
  /// **'What will you hold next to the plant?'**
  String get referenceTitle;

  /// No description provided for @refRuler.
  ///
  /// In en, this message translates to:
  /// **'30 cm ruler'**
  String get refRuler;

  /// No description provided for @refA4.
  ///
  /// In en, this message translates to:
  /// **'A4 sheet held upright (29.7 cm)'**
  String get refA4;

  /// No description provided for @refStick.
  ///
  /// In en, this message translates to:
  /// **'Stick marked every 5 cm'**
  String get refStick;

  /// No description provided for @refCustom.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get refCustom;

  /// No description provided for @refStickHow.
  ///
  /// In en, this message translates to:
  /// **'How to make one: take a straight stick and mark it every 5 cm with a ruler or tape measure, using paint or a knife. Put the dots on the lowest and highest marks you can see.'**
  String get refStickHow;

  /// No description provided for @refLengthLabel.
  ///
  /// In en, this message translates to:
  /// **'Length between the two ends you will mark (cm)'**
  String get refLengthLabel;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// No description provided for @photoFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t read that photo. Please try again.'**
  String get photoFailed;

  /// No description provided for @measureTitle.
  ///
  /// In en, this message translates to:
  /// **'Measure plant {n}'**
  String measureTitle(int n);

  /// No description provided for @dragHandlesHelp.
  ///
  /// In en, this message translates to:
  /// **'Drag the four dots: bottom and top of the reference, the plant base at the soil, and the highest natural leaf point (don\'t stretch the leaf).'**
  String get dragHandlesHelp;

  /// No description provided for @handleRefBottom.
  ///
  /// In en, this message translates to:
  /// **'Reference bottom'**
  String get handleRefBottom;

  /// No description provided for @handleRefTop.
  ///
  /// In en, this message translates to:
  /// **'Reference top'**
  String get handleRefTop;

  /// No description provided for @handlePlantBase.
  ///
  /// In en, this message translates to:
  /// **'Plant base'**
  String get handlePlantBase;

  /// No description provided for @handlePlantTop.
  ///
  /// In en, this message translates to:
  /// **'Plant top'**
  String get handlePlantTop;

  /// No description provided for @heightResult.
  ///
  /// In en, this message translates to:
  /// **'Height: {cm} cm ({low}–{high} cm)'**
  String heightResult(String cm, String low, String high);

  /// No description provided for @heightNeedsReference.
  ///
  /// In en, this message translates to:
  /// **'Place both reference dots to get a height.'**
  String get heightNeedsReference;

  /// No description provided for @leafCountQuestion.
  ///
  /// In en, this message translates to:
  /// **'How many leaves can you count?'**
  String get leafCountQuestion;

  /// No description provided for @leafCountNone.
  ///
  /// In en, this message translates to:
  /// **'Not counted'**
  String get leafCountNone;

  /// No description provided for @autoPlace.
  ///
  /// In en, this message translates to:
  /// **'Place the dots for me (uses data)'**
  String get autoPlace;

  /// No description provided for @autoPlacing.
  ///
  /// In en, this message translates to:
  /// **'Asking Easy Farm…'**
  String get autoPlacing;

  /// No description provided for @autoPlaced.
  ///
  /// In en, this message translates to:
  /// **'Dots placed. Check them and move any that are wrong.'**
  String get autoPlaced;

  /// No description provided for @autoNoReference.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find the reference in the photo. Please retake it with the whole reference in view.'**
  String get autoNoReference;

  /// No description provided for @autoOffline.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach Easy Farm. Place the dots by hand.'**
  String get autoOffline;

  /// No description provided for @retake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get retake;

  /// No description provided for @savePlant.
  ///
  /// In en, this message translates to:
  /// **'Save this plant'**
  String get savePlant;

  /// No description provided for @plantsMeasuredTitle.
  ///
  /// In en, this message translates to:
  /// **'Plants measured'**
  String get plantsMeasuredTitle;

  /// No description provided for @plantHeightLine.
  ///
  /// In en, this message translates to:
  /// **'Plant {n}: {cm} cm'**
  String plantHeightLine(int n, String cm);

  /// No description provided for @plantLeaves.
  ///
  /// In en, this message translates to:
  /// **'{count} leaves'**
  String plantLeaves(int count);

  /// No description provided for @measureAnother.
  ///
  /// In en, this message translates to:
  /// **'Measure another plant'**
  String get measureAnother;

  /// No description provided for @measureMoreTip.
  ///
  /// In en, this message translates to:
  /// **'Try to measure 3–5 plants across the field.'**
  String get measureMoreTip;

  /// No description provided for @finishCheck.
  ///
  /// In en, this message translates to:
  /// **'See the result'**
  String get finishCheck;

  /// No description provided for @statusOnTrack.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get statusOnTrack;

  /// No description provided for @statusSlightlyBehind.
  ///
  /// In en, this message translates to:
  /// **'Slightly behind'**
  String get statusSlightlyBehind;

  /// No description provided for @statusBehind.
  ///
  /// In en, this message translates to:
  /// **'Behind'**
  String get statusBehind;

  /// No description provided for @statusAhead.
  ///
  /// In en, this message translates to:
  /// **'Ahead'**
  String get statusAhead;

  /// No description provided for @statusNoBenchmark.
  ///
  /// In en, this message translates to:
  /// **'No benchmark'**
  String get statusNoBenchmark;

  /// No description provided for @resultTitle.
  ///
  /// In en, this message translates to:
  /// **'Growth check result'**
  String get resultTitle;

  /// No description provided for @resultAverage.
  ///
  /// In en, this message translates to:
  /// **'Average {cm} cm from {count, plural, =1{1 plant} other{{count} plants}} (±10%)'**
  String resultAverage(String cm, int count);

  /// No description provided for @resultExpected.
  ///
  /// In en, this message translates to:
  /// **'Expected on day {day}: {min}–{max} cm'**
  String resultExpected(int day, String min, String max);

  /// No description provided for @resultFromPlanting.
  ///
  /// In en, this message translates to:
  /// **'Counted from the planting date because no emergence date was recorded, so the expected range is wider.'**
  String get resultFromPlanting;

  /// No description provided for @resultAheadNote.
  ///
  /// In en, this message translates to:
  /// **'Taller than expected. This is usually fine.'**
  String get resultAheadNote;

  /// No description provided for @resultOnTrackNote.
  ///
  /// In en, this message translates to:
  /// **'Your crop is growing as expected.'**
  String get resultOnTrackNote;

  /// No description provided for @resultBehindNote.
  ///
  /// In en, this message translates to:
  /// **'Your crop is smaller than expected. Answer a few questions to find likely causes.'**
  String get resultBehindNote;

  /// No description provided for @resultFewPlants.
  ///
  /// In en, this message translates to:
  /// **'Only {count, plural, =1{1 plant was} other{{count} plants were}} measured. Measure 3–5 plants across the field for a fairer picture.'**
  String resultFewPlants(int count);

  /// No description provided for @startSurvey.
  ///
  /// In en, this message translates to:
  /// **'Find out why (about 10 questions)'**
  String get startSurvey;

  /// No description provided for @continueSurvey.
  ///
  /// In en, this message translates to:
  /// **'Continue the questions'**
  String get continueSurvey;

  /// No description provided for @seeCauses.
  ///
  /// In en, this message translates to:
  /// **'See likely causes'**
  String get seeCauses;

  /// No description provided for @surveyTitle.
  ///
  /// In en, this message translates to:
  /// **'Why is it behind?'**
  String get surveyTitle;

  /// No description provided for @surveyProgress.
  ///
  /// In en, this message translates to:
  /// **'Question {n} of {total}'**
  String surveyProgress(int n, int total);

  /// No description provided for @knownTitle.
  ///
  /// In en, this message translates to:
  /// **'What Easy Farm already knows'**
  String get knownTitle;

  /// No description provided for @knownVariety.
  ///
  /// In en, this message translates to:
  /// **'Variety: {name}'**
  String knownVariety(String name);

  /// No description provided for @knownPlanted.
  ///
  /// In en, this message translates to:
  /// **'Planted {date} ({days} days ago)'**
  String knownPlanted(String date, int days);

  /// No description provided for @knownRainGauge.
  ///
  /// In en, this message translates to:
  /// **'Your rain gauge since planting: {mm} mm ({days} readings)'**
  String knownRainGauge(String mm, int days);

  /// No description provided for @knownRainModel.
  ///
  /// In en, this message translates to:
  /// **'Rain in the last {days} days (weather data): {mm} mm'**
  String knownRainModel(String mm, int days);

  /// No description provided for @knownDrySpell.
  ///
  /// In en, this message translates to:
  /// **'Dry spell: {days} dry days in a row'**
  String knownDrySpell(int days);

  /// No description provided for @knownDrySpellAhead.
  ///
  /// In en, this message translates to:
  /// **'A dry spell is forecast'**
  String get knownDrySpellAhead;

  /// No description provided for @knownNoDrySpell.
  ///
  /// In en, this message translates to:
  /// **'No dry spell recorded'**
  String get knownNoDrySpell;

  /// No description provided for @knownNoWeather.
  ///
  /// In en, this message translates to:
  /// **'No weather yet. Set your farm location to add rain and dry spells.'**
  String get knownNoWeather;

  /// No description provided for @numberHint.
  ///
  /// In en, this message translates to:
  /// **'Type a number'**
  String get numberHint;

  /// No description provided for @nextQuestion.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextQuestion;

  /// No description provided for @skipQuestion.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skipQuestion;

  /// No description provided for @leaveSurveyTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the questions?'**
  String get leaveSurveyTitle;

  /// No description provided for @leaveSurveyBody.
  ///
  /// In en, this message translates to:
  /// **'Save your answers to finish later, or discard them.'**
  String get leaveSurveyBody;

  /// No description provided for @saveAndLeave.
  ///
  /// In en, this message translates to:
  /// **'Save and leave'**
  String get saveAndLeave;

  /// No description provided for @keepGoing.
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get keepGoing;

  /// No description provided for @causesTitle.
  ///
  /// In en, this message translates to:
  /// **'Likely causes'**
  String get causesTitle;

  /// No description provided for @causesIntro.
  ///
  /// In en, this message translates to:
  /// **'Based on your answers and the weather. These are likely causes, not a certain diagnosis.'**
  String get causesIntro;

  /// No description provided for @urgencyNow.
  ///
  /// In en, this message translates to:
  /// **'Act now'**
  String get urgencyNow;

  /// No description provided for @urgencySoon.
  ///
  /// In en, this message translates to:
  /// **'Soon'**
  String get urgencySoon;

  /// No description provided for @urgencyNextSeason.
  ///
  /// In en, this message translates to:
  /// **'Next season'**
  String get urgencyNextSeason;

  /// No description provided for @whyWeThink.
  ///
  /// In en, this message translates to:
  /// **'Why we think so'**
  String get whyWeThink;

  /// No description provided for @whatToDoNow.
  ///
  /// In en, this message translates to:
  /// **'What to do now'**
  String get whatToDoNow;

  /// No description provided for @nextSeasonTitle.
  ///
  /// In en, this message translates to:
  /// **'Next season'**
  String get nextSeasonTitle;

  /// No description provided for @linkGuide.
  ///
  /// In en, this message translates to:
  /// **'{crop} guide'**
  String linkGuide(String crop);

  /// No description provided for @linkHealthCheck.
  ///
  /// In en, this message translates to:
  /// **'Health check'**
  String get linkHealthCheck;

  /// No description provided for @linkSoilLime.
  ///
  /// In en, this message translates to:
  /// **'Soil and lime'**
  String get linkSoilLime;

  /// No description provided for @linkWeather.
  ///
  /// In en, this message translates to:
  /// **'Weather'**
  String get linkWeather;

  /// No description provided for @noCauseTitle.
  ///
  /// In en, this message translates to:
  /// **'No clear cause from your answers'**
  String get noCauseTitle;

  /// No description provided for @noCauseBody.
  ///
  /// In en, this message translates to:
  /// **'Check again in a week, or ask an expert to look at the field.'**
  String get noCauseBody;

  /// No description provided for @stillUnsure.
  ///
  /// In en, this message translates to:
  /// **'Still unsure? Contact your AGRITEX officer'**
  String get stillUnsure;

  /// No description provided for @askChat.
  ///
  /// In en, this message translates to:
  /// **'Ask Easy Farm chat'**
  String get askChat;

  /// No description provided for @causeSources.
  ///
  /// In en, this message translates to:
  /// **'Sources: {list}'**
  String causeSources(String list);

  /// No description provided for @agritexTitle.
  ///
  /// In en, this message translates to:
  /// **'AGRITEX officer for {district}'**
  String agritexTitle(String district);

  /// No description provided for @agritexNoNumbers.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm does not have AGRITEX office numbers yet. Visit or call the AGRITEX office in {district}, or use a number below.'**
  String agritexNoNumbers(String district);

  /// No description provided for @agritexNoDistrict.
  ///
  /// In en, this message translates to:
  /// **'Set your farm location so we can show your district\'s AGRITEX office.'**
  String get agritexNoDistrict;

  /// No description provided for @chatContextTitle.
  ///
  /// In en, this message translates to:
  /// **'About your growth check'**
  String get chatContextTitle;

  /// No description provided for @chatContextScan.
  ///
  /// In en, this message translates to:
  /// **'{crop}, {field}, {date}: {status}'**
  String chatContextScan(String crop, String field, String date, String status);

  /// No description provided for @ruleReviewNote.
  ///
  /// In en, this message translates to:
  /// **'An agronomist has not yet checked this advice.'**
  String get ruleReviewNote;

  /// No description provided for @kindDiseases.
  ///
  /// In en, this message translates to:
  /// **'Diseases'**
  String get kindDiseases;

  /// No description provided for @kindPests.
  ///
  /// In en, this message translates to:
  /// **'Pests'**
  String get kindPests;

  /// No description provided for @kindDeficiencies.
  ///
  /// In en, this message translates to:
  /// **'Nutrient shortages'**
  String get kindDeficiencies;

  /// No description provided for @kindDisorders.
  ///
  /// In en, this message translates to:
  /// **'Other problems'**
  String get kindDisorders;

  /// No description provided for @diseaseThreshold.
  ///
  /// In en, this message translates to:
  /// **'When to spray'**
  String get diseaseThreshold;

  /// No description provided for @diseaseNoCureLabel.
  ///
  /// In en, this message translates to:
  /// **'No cure'**
  String get diseaseNoCureLabel;

  /// No description provided for @diseaseNoCure.
  ///
  /// In en, this message translates to:
  /// **'There is no cure. Control the insects that spread it, plant certified seed and choose tolerant varieties.'**
  String get diseaseNoCure;

  /// No description provided for @healthReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your crop check is ready'**
  String get healthReadyTitle;

  /// No description provided for @healthReadyBody.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm checked {count, plural, =1{your {crop} photos} other{{count} crop checks}}.'**
  String healthReadyBody(int count, String crop);

  /// No description provided for @checkMyCropButton.
  ///
  /// In en, this message translates to:
  /// **'Check my crop'**
  String get checkMyCropButton;

  /// No description provided for @symptomCheckerButton.
  ///
  /// In en, this message translates to:
  /// **'Symptom checker (works offline)'**
  String get symptomCheckerButton;

  /// No description provided for @healthIntro.
  ///
  /// In en, this message translates to:
  /// **'Photograph a sick plant. Easy Farm looks for diseases, pests and nutrient shortages and tells you what to do.'**
  String get healthIntro;

  /// No description provided for @healthRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent crop checks'**
  String get healthRecent;

  /// No description provided for @healthQueuedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 check is waiting for internet} other{{count} checks are waiting for internet}}'**
  String healthQueuedCount(int count);

  /// No description provided for @healthCaptureTitle.
  ///
  /// In en, this message translates to:
  /// **'Check my crop'**
  String get healthCaptureTitle;

  /// No description provided for @healthCaptureIntro.
  ///
  /// In en, this message translates to:
  /// **'Take 1–3 photos in daylight: the worst-affected leaf close up (both sides if you can), and the whole plant.'**
  String get healthCaptureIntro;

  /// No description provided for @healthSlotLeaf.
  ///
  /// In en, this message translates to:
  /// **'Worst leaf, close up'**
  String get healthSlotLeaf;

  /// No description provided for @healthSlotLeafBack.
  ///
  /// In en, this message translates to:
  /// **'Back of the same leaf (optional)'**
  String get healthSlotLeafBack;

  /// No description provided for @healthSlotPlant.
  ///
  /// In en, this message translates to:
  /// **'The whole plant (optional)'**
  String get healthSlotPlant;

  /// No description provided for @healthPhotoOk.
  ///
  /// In en, this message translates to:
  /// **'Good photo'**
  String get healthPhotoOk;

  /// No description provided for @healthTipBlurry.
  ///
  /// In en, this message translates to:
  /// **'The photo is blurry. Hold the phone still, tap the screen on the leaf to focus, and try again.'**
  String get healthTipBlurry;

  /// No description provided for @healthTipDark.
  ///
  /// In en, this message translates to:
  /// **'The photo is too dark. Stand with the sun behind you or move into daylight.'**
  String get healthTipDark;

  /// No description provided for @healthTipSmall.
  ///
  /// In en, this message translates to:
  /// **'The plant is too small in the photo. Move closer so the leaf fills most of the picture.'**
  String get healthTipSmall;

  /// No description provided for @useAnyway.
  ///
  /// In en, this message translates to:
  /// **'Use it anyway'**
  String get useAnyway;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @healthPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Photos are sent to Easy Farm to check them. Location data is removed first, and photos are not kept unless you agree.'**
  String get healthPrivacy;

  /// No description provided for @healthSending.
  ///
  /// In en, this message translates to:
  /// **'Checking your photos…'**
  String get healthSending;

  /// No description provided for @healthQueuedTitle.
  ///
  /// In en, this message translates to:
  /// **'We will check this when you are back online'**
  String get healthQueuedTitle;

  /// No description provided for @healthQueuedBody.
  ///
  /// In en, this message translates to:
  /// **'Your photos are saved on the phone. Easy Farm sends them as soon as you have internet and tells you when the result is ready.'**
  String get healthQueuedBody;

  /// No description provided for @healthTryNow.
  ///
  /// In en, this message translates to:
  /// **'Try again now'**
  String get healthTryNow;

  /// No description provided for @healthFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'We could not check these photos'**
  String get healthFailedTitle;

  /// No description provided for @healthFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong at Easy Farm. Try again later, or use the symptom checker.'**
  String get healthFailedBody;

  /// No description provided for @healthNotPlantTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t see a crop in this photo'**
  String get healthNotPlantTitle;

  /// No description provided for @healthNotPlantBody.
  ///
  /// In en, this message translates to:
  /// **'Take a close photo of one leaf in daylight, so the leaf fills most of the picture.'**
  String get healthNotPlantBody;

  /// No description provided for @healthRetake.
  ///
  /// In en, this message translates to:
  /// **'Take new photos'**
  String get healthRetake;

  /// No description provided for @healthDemo.
  ///
  /// In en, this message translates to:
  /// **'Demo result: the Easy Farm checking service is not connected yet. Do not act on this result.'**
  String get healthDemo;

  /// No description provided for @healthResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop check result'**
  String get healthResultTitle;

  /// No description provided for @healthStatusHealthy.
  ///
  /// In en, this message translates to:
  /// **'Healthy'**
  String get healthStatusHealthy;

  /// No description provided for @healthHeadlineHealthy.
  ///
  /// In en, this message translates to:
  /// **'Your {crop} looks healthy.'**
  String healthHeadlineHealthy(String crop);

  /// No description provided for @healthHeadlineLikely.
  ///
  /// In en, this message translates to:
  /// **'Your {crop} shows signs that look like {problem}.'**
  String healthHeadlineLikely(String crop, String problem);

  /// No description provided for @healthHeadlinePossible.
  ///
  /// In en, this message translates to:
  /// **'Your {crop} may have {problem}.'**
  String healthHeadlinePossible(String crop, String problem);

  /// No description provided for @healthHeadlineUnsure.
  ///
  /// In en, this message translates to:
  /// **'We are not sure what is wrong with your {crop}.'**
  String healthHeadlineUnsure(String crop);

  /// No description provided for @healthPossibleLabel.
  ///
  /// In en, this message translates to:
  /// **'Possible {label}'**
  String healthPossibleLabel(String label);

  /// No description provided for @healthUnmappedBody.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm does not have checked advice for this problem yet. Please show the plant to an expert.'**
  String get healthUnmappedBody;

  /// No description provided for @healthCropMismatch.
  ///
  /// In en, this message translates to:
  /// **'This may not be {crop}. Check that you picked the right crop.'**
  String healthCropMismatch(String crop);

  /// No description provided for @confidenceLikely.
  ///
  /// In en, this message translates to:
  /// **'Likely'**
  String get confidenceLikely;

  /// No description provided for @confidencePossible.
  ///
  /// In en, this message translates to:
  /// **'Possible'**
  String get confidencePossible;

  /// No description provided for @confidenceUnsure.
  ///
  /// In en, this message translates to:
  /// **'Unsure'**
  String get confidenceUnsure;

  /// No description provided for @healthConfidence.
  ///
  /// In en, this message translates to:
  /// **'How sure: {word}'**
  String healthConfidence(String word);

  /// No description provided for @healthQuestionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Help us be more sure'**
  String get healthQuestionsTitle;

  /// No description provided for @healthQuestionsBody.
  ///
  /// In en, this message translates to:
  /// **'Look at the plant and answer these questions.'**
  String get healthQuestionsBody;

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

  /// No description provided for @healthExample.
  ///
  /// In en, this message translates to:
  /// **'Example: {name}'**
  String healthExample(String name);

  /// No description provided for @healthWhatWeSee.
  ///
  /// In en, this message translates to:
  /// **'What we see'**
  String get healthWhatWeSee;

  /// No description provided for @healthWhy.
  ///
  /// In en, this message translates to:
  /// **'Why it happens'**
  String get healthWhy;

  /// No description provided for @healthDoNow.
  ///
  /// In en, this message translates to:
  /// **'What to do now'**
  String get healthDoNow;

  /// No description provided for @healthPrevent.
  ///
  /// In en, this message translates to:
  /// **'How to prevent it next season'**
  String get healthPrevent;

  /// No description provided for @healthOthers.
  ///
  /// In en, this message translates to:
  /// **'Other possibilities'**
  String get healthOthers;

  /// No description provided for @healthOtherLine.
  ///
  /// In en, this message translates to:
  /// **'{name} ({word})'**
  String healthOtherLine(String name, String word);

  /// No description provided for @healthSprayTitle.
  ///
  /// In en, this message translates to:
  /// **'If you need to spray'**
  String get healthSprayTitle;

  /// No description provided for @healthSprayIntro.
  ///
  /// In en, this message translates to:
  /// **'Products with one of these active ingredients are listed for this problem in the Seed Co Farmers Guide:'**
  String get healthSprayIntro;

  /// No description provided for @healthHarvestInterval.
  ///
  /// In en, this message translates to:
  /// **'Guide value: wait {days} days between the last spray and harvest. Check the label.'**
  String healthHarvestInterval(int days);

  /// No description provided for @healthTradeNames.
  ///
  /// In en, this message translates to:
  /// **'Example products: {names}'**
  String healthTradeNames(String names);

  /// No description provided for @healthTolerant.
  ///
  /// In en, this message translates to:
  /// **'Varieties rated tolerant: {names}'**
  String healthTolerant(String names);

  /// No description provided for @healthDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'This is a guide, not a final diagnosis. An expert who sees the field can tell you for sure.'**
  String get healthDisclaimer;

  /// No description provided for @expertCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Talk to an expert'**
  String get expertCardTitle;

  /// No description provided for @expertCardBody.
  ///
  /// In en, this message translates to:
  /// **'An AGRITEX extension officer or a seed company agronomist can look at the plant and confirm what it is.'**
  String get expertCardBody;

  /// No description provided for @findExpert.
  ///
  /// In en, this message translates to:
  /// **'Find an expert'**
  String get findExpert;

  /// No description provided for @shareScan.
  ///
  /// In en, this message translates to:
  /// **'Share scan'**
  String get shareScan;

  /// No description provided for @measureWithPlantPhoto.
  ///
  /// In en, this message translates to:
  /// **'Measure growth with the whole-plant photo'**
  String get measureWithPlantPhoto;

  /// No description provided for @feedbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Was this right?'**
  String get feedbackTitle;

  /// No description provided for @feedbackRight.
  ///
  /// In en, this message translates to:
  /// **'Yes, it was right'**
  String get feedbackRight;

  /// No description provided for @feedbackWrong.
  ///
  /// In en, this message translates to:
  /// **'No, it was wrong'**
  String get feedbackWrong;

  /// No description provided for @feedbackExpert.
  ///
  /// In en, this message translates to:
  /// **'An expert said it was…'**
  String get feedbackExpert;

  /// No description provided for @feedbackExpertHint.
  ///
  /// In en, this message translates to:
  /// **'What did the expert say?'**
  String get feedbackExpertHint;

  /// No description provided for @feedbackConsent.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm may keep these photos to improve crop checks'**
  String get feedbackConsent;

  /// No description provided for @feedbackSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get feedbackSend;

  /// No description provided for @feedbackThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you. This helps Easy Farm get better.'**
  String get feedbackThanks;

  /// No description provided for @symptomTitle.
  ///
  /// In en, this message translates to:
  /// **'Symptom checker'**
  String get symptomTitle;

  /// No description provided for @symptomIntro.
  ///
  /// In en, this message translates to:
  /// **'Pick what you see on the plant. This works without internet.'**
  String get symptomIntro;

  /// No description provided for @symptomPicked.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing picked} =1{1 picked} other{{count} picked}}'**
  String symptomPicked(int count);

  /// No description provided for @symptomResults.
  ///
  /// In en, this message translates to:
  /// **'Problems that match'**
  String get symptomResults;

  /// No description provided for @symptomNone.
  ///
  /// In en, this message translates to:
  /// **'Pick one or more signs to see matching problems.'**
  String get symptomNone;

  /// No description provided for @symptomMatches.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Matches 1 of your signs} other{Matches {count} of your signs}}'**
  String symptomMatches(int count);

  /// No description provided for @healthHistory.
  ///
  /// In en, this message translates to:
  /// **'Crop checks'**
  String get healthHistory;

  /// No description provided for @healthStateQueued.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get healthStateQueued;

  /// No description provided for @healthStateFailed.
  ///
  /// In en, this message translates to:
  /// **'Not checked'**
  String get healthStateFailed;

  /// No description provided for @expertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Experts and contacts'**
  String get expertsTitle;

  /// No description provided for @expertsAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get expertsAll;

  /// No description provided for @expertCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get expertCall;

  /// No description provided for @expertWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get expertWhatsApp;

  /// No description provided for @expertEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get expertEmail;

  /// No description provided for @expertHours.
  ///
  /// In en, this message translates to:
  /// **'Open: {hours}'**
  String expertHours(String hours);

  /// No description provided for @expertNational.
  ///
  /// In en, this message translates to:
  /// **'Whole country'**
  String get expertNational;

  /// No description provided for @shareReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm crop check'**
  String get shareReportTitle;

  /// No description provided for @healthGrowthStageDay.
  ///
  /// In en, this message translates to:
  /// **'Day {day} after the crop came up'**
  String healthGrowthStageDay(int day);

  /// No description provided for @usefulLinksTitle.
  ///
  /// In en, this message translates to:
  /// **'Useful links'**
  String get usefulLinksTitle;

  /// No description provided for @linksNeutralNote.
  ///
  /// In en, this message translates to:
  /// **'Seed companies in alphabetical order. Easy Farm is not paid by any of them.'**
  String get linksNeutralNote;

  /// No description provided for @linkBuyOnline.
  ///
  /// In en, this message translates to:
  /// **'Buy seed online'**
  String get linkBuyOnline;

  /// No description provided for @linkVideos.
  ///
  /// In en, this message translates to:
  /// **'Farming videos'**
  String get linkVideos;

  /// No description provided for @linkContactAgronomist.
  ///
  /// In en, this message translates to:
  /// **'Contact and sales agronomists'**
  String get linkContactAgronomist;

  /// No description provided for @chatEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask a farming question'**
  String get chatEmptyTitle;

  /// No description provided for @chatEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Answers use Easy Farm\'s crop guides, seed list and your farm\'s weather.'**
  String get chatEmptyBody;

  /// No description provided for @chatSuggestPlant.
  ///
  /// In en, this message translates to:
  /// **'Is it time to plant {crop} in my area?'**
  String chatSuggestPlant(String crop);

  /// No description provided for @chatSuggestSeed.
  ///
  /// In en, this message translates to:
  /// **'Which {crop} seed suits a late start?'**
  String chatSuggestSeed(String crop);

  /// No description provided for @chatSuggestFaw.
  ///
  /// In en, this message translates to:
  /// **'How do I control fall armyworm?'**
  String get chatSuggestFaw;

  /// No description provided for @chatSuggestTopdress.
  ///
  /// In en, this message translates to:
  /// **'When should I top-dress {crop}?'**
  String chatSuggestTopdress(String crop);

  /// No description provided for @chatInputHint.
  ///
  /// In en, this message translates to:
  /// **'Ask about your crops, weather or farm'**
  String get chatInputHint;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @chatCamera.
  ///
  /// In en, this message translates to:
  /// **'Check a crop with a photo'**
  String get chatCamera;

  /// No description provided for @chatMic.
  ///
  /// In en, this message translates to:
  /// **'Speak your question'**
  String get chatMic;

  /// No description provided for @chatListening.
  ///
  /// In en, this message translates to:
  /// **'Listening…'**
  String get chatListening;

  /// No description provided for @chatMicUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice typing is not available on this phone.'**
  String get chatMicUnavailable;

  /// No description provided for @chatMenu.
  ///
  /// In en, this message translates to:
  /// **'Chat options'**
  String get chatMenu;

  /// No description provided for @chatClear.
  ///
  /// In en, this message translates to:
  /// **'Clear chat'**
  String get chatClear;

  /// No description provided for @chatClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear the chat?'**
  String get chatClearTitle;

  /// No description provided for @chatClearBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes the conversation on this phone.'**
  String get chatClearBody;

  /// No description provided for @chatCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get chatCopied;

  /// No description provided for @chatHelpful.
  ///
  /// In en, this message translates to:
  /// **'Helpful'**
  String get chatHelpful;

  /// No description provided for @chatNotHelpful.
  ///
  /// In en, this message translates to:
  /// **'Not helpful'**
  String get chatNotHelpful;

  /// No description provided for @chatOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get chatOfflineTitle;

  /// No description provided for @chatOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'Here is what Easy Farm has on the phone about this:'**
  String get chatOfflineBody;

  /// No description provided for @chatOfflineNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing found on the phone. Try other words, or ask again when you are online.'**
  String get chatOfflineNone;

  /// No description provided for @chatError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get chatError;

  /// No description provided for @chatDemo.
  ///
  /// In en, this message translates to:
  /// **'Demo answer: the Easy Farm Assistant is not connected yet.'**
  String get chatDemo;

  /// No description provided for @chatGuidance.
  ///
  /// In en, this message translates to:
  /// **'Guidance, not a guarantee.'**
  String get chatGuidance;

  /// No description provided for @chatTyping.
  ///
  /// In en, this message translates to:
  /// **'Easy Farm Assistant is typing'**
  String get chatTyping;

  /// No description provided for @chatHealthUser.
  ///
  /// In en, this message translates to:
  /// **'I sent crop check photos.'**
  String get chatHealthUser;

  /// No description provided for @chatHealthReply.
  ///
  /// In en, this message translates to:
  /// **'{headline} Tap below to see the full result.'**
  String chatHealthReply(String headline);

  /// No description provided for @chatHealthQueued.
  ///
  /// In en, this message translates to:
  /// **'Your crop check is saved. Easy Farm will check it when you are back online.'**
  String get chatHealthQueued;

  /// No description provided for @chatOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get chatOpen;

  /// No description provided for @chatSeeResult.
  ///
  /// In en, this message translates to:
  /// **'See the full result'**
  String get chatSeeResult;

  /// No description provided for @voiceInputTitle.
  ///
  /// In en, this message translates to:
  /// **'Voice typing in the chat'**
  String get voiceInputTitle;

  /// No description provided for @voiceInputBody.
  ///
  /// In en, this message translates to:
  /// **'Shows a microphone button. Your phone\'s speech service turns what you say into text.'**
  String get voiceInputBody;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'Your data and Easy Farm'**
  String get consentTitle;

  /// No description provided for @consentIntro.
  ///
  /// In en, this message translates to:
  /// **'Before you start, here is what Easy Farm uses and why. You can delete it at any time.'**
  String get consentIntro;

  /// No description provided for @consentLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get consentLocationTitle;

  /// No description provided for @consentLocationBody.
  ///
  /// In en, this message translates to:
  /// **'Only if you allow it. Rounded to about 1 km and used for your weather and natural region.'**
  String get consentLocationBody;

  /// No description provided for @consentPhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get consentPhotosTitle;

  /// No description provided for @consentPhotosBody.
  ///
  /// In en, this message translates to:
  /// **'Only when you check a crop. Location data is removed first. The checking service deletes them after the check, unless you agree to share them.'**
  String get consentPhotosBody;

  /// No description provided for @consentChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Chat questions'**
  String get consentChatTitle;

  /// No description provided for @consentChatBody.
  ///
  /// In en, this message translates to:
  /// **'Sent to Easy Farm\'s assistant with your region, district and crops so it can answer. Never your name or phone number.'**
  String get consentChatBody;

  /// No description provided for @consentPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'On your phone'**
  String get consentPhoneTitle;

  /// No description provided for @consentPhoneBody.
  ///
  /// In en, this message translates to:
  /// **'Your farm, plantings, rain readings and chat history stay on this phone.'**
  String get consentPhoneBody;

  /// No description provided for @consentDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete it'**
  String get consentDeleteTitle;

  /// No description provided for @consentDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Settings, then \"Delete my data\" removes everything on the phone and on Easy Farm\'s server.'**
  String get consentDeleteBody;

  /// No description provided for @readPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Read the full privacy policy'**
  String get readPrivacyPolicy;

  /// No description provided for @consentAgree.
  ///
  /// In en, this message translates to:
  /// **'I agree'**
  String get consentAgree;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyTitle;

  /// No description provided for @privacySettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get privacySettingsTitle;

  /// No description provided for @deleteDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete my data'**
  String get deleteDataTitle;

  /// No description provided for @deleteDataSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Removes your farm, checks, photos and chat from this phone and from Easy Farm\'s server'**
  String get deleteDataSubtitle;

  /// No description provided for @deleteDataBody.
  ///
  /// In en, this message translates to:
  /// **'This deletes your farm, plantings, rain readings, crop checks, photos and chat history from this phone, and asks Easy Farm\'s server to delete what it holds for this phone. It cannot be undone.'**
  String get deleteDataBody;

  /// No description provided for @deleteDataConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get deleteDataConfirm;

  /// No description provided for @deleteDataDone.
  ///
  /// In en, this message translates to:
  /// **'Your data was deleted.'**
  String get deleteDataDone;

  /// No description provided for @deleteDataQueued.
  ///
  /// In en, this message translates to:
  /// **'Deleted on this phone. Easy Farm\'s server will delete its copy when you are back online.'**
  String get deleteDataQueued;

  /// No description provided for @healthCheckSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'Health check is coming'**
  String get healthCheckSoonTitle;

  /// No description provided for @healthCheckSoonPage.
  ///
  /// In en, this message translates to:
  /// **'Soon you will be able to photograph a leaf and check it for pests, diseases and nutrient shortages. Until then, compare with the pictures in the crop guide\'s Diseases tab or ask your AGRITEX officer.'**
  String get healthCheckSoonPage;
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
