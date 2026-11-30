// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Easy Farm';

  @override
  String get shareText =>
      'Easy Farm: free crop guides for your farming region in Zimbabwe.';

  @override
  String get notificationTitle => 'Easy Farm';

  @override
  String get tabHome => 'Home';

  @override
  String get tabCrops => 'Crops';

  @override
  String get tabScan => 'Scan';

  @override
  String get tabChat => 'Chat';

  @override
  String get tabMore => 'More';

  @override
  String get back => 'Back';

  @override
  String get retry => 'Try again';

  @override
  String get pressBackAgainToExit => 'Press back again to exit Easy Farm';

  @override
  String get discardTitle => 'Discard your answers?';

  @override
  String get discardBody => 'What you typed will be lost.';

  @override
  String get discard => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get loadError => 'Could not load farm information.';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingStart => 'Choose my region';

  @override
  String get onboarding1Title => 'Welcome to Easy Farm';

  @override
  String get onboarding1Body =>
      'Simple crop guides for Zimbabwean farmers. They work without data once installed.';

  @override
  String get onboarding2Title => 'Advice for your region';

  @override
  String get onboarding2Body =>
      'Tell us your natural region (I to V). We show the crops that suit your rainfall and when to plant them.';

  @override
  String get onboarding3Title => 'Guidance, not a guarantee';

  @override
  String get onboarding3Body =>
      'Use Easy Farm alongside your AGRITEX extension officer or a seed company agronomist.';

  @override
  String get regionPickerTitle => 'Choose your region';

  @override
  String get regionPickerIntro =>
      'Natural regions are based on how much rain falls each year. Pick the one your farm is in.';

  @override
  String get regionPickerProvinceLabel => 'Not sure? Choose your province';

  @override
  String get regionPickerProvinceNone => 'Any province';

  @override
  String regionPickerProvinceHint(String province, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count regions',
      one: '1 region',
    );
    return '$province has areas in $_temp0. Choose the one that matches the rain on your farm.';
  }

  @override
  String get regionPickerAskExpert =>
      'Still not sure? Ask your AGRITEX extension officer which natural region your farm is in.';

  @override
  String get regionPickerConfirm => 'Use this region';

  @override
  String regionOption(String code) {
    return 'Region $code';
  }

  @override
  String rainfallRange(int min, int max) {
    return '$min–$max mm of rain a year';
  }

  @override
  String rainfallAbove(int min) {
    return 'More than $min mm of rain a year';
  }

  @override
  String rainfallBelow(int max) {
    return 'Less than $max mm of rain a year';
  }

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get homeYourRegion => 'Your region';

  @override
  String get homeChangeRegion => 'Change region';

  @override
  String get weatherTitle => 'Weather';

  @override
  String get weatherPlaceholder =>
      'Rain and temperature for your area will appear here soon.';

  @override
  String get plantNowTitle => 'What to plant now';

  @override
  String get plantNowEmpty =>
      'None of your region\'s crops are usually planted this month.';

  @override
  String plantNowNext(String crops) {
    return 'Coming up next: $crops';
  }

  @override
  String get checkMyCrop => 'Check my crop';

  @override
  String get checkMyCropBody =>
      'Take a photo of your crop to check its growth and health.';

  @override
  String get cropsTitle => 'Crops';

  @override
  String cropsRecommended(String region) {
    return 'Recommended for $region';
  }

  @override
  String get cropsOther => 'Other crops';

  @override
  String get statusPlantNow => 'Plant now';

  @override
  String get statusSoon => 'Plant soon';

  @override
  String get statusGood => 'Good';

  @override
  String get statusWatch => 'Watch';

  @override
  String get statusActNow => 'Act now';

  @override
  String cropGuideTitle(String crop) {
    return '$crop guide';
  }

  @override
  String get tabPlanting => 'Planting';

  @override
  String get tabFertilizer => 'Fertilizer';

  @override
  String get tabWeeds => 'Weeds';

  @override
  String get tabDiseases => 'Diseases';

  @override
  String get tabVarieties => 'Seed varieties';

  @override
  String get fromSeedCo => 'From the Seed Co guides';

  @override
  String get fromEasyFarm => 'From the Easy Farm guide';

  @override
  String get needsReview => 'Being checked by an agronomist';

  @override
  String sourceRef(String file, int page) {
    return 'Source: $file, page $page';
  }

  @override
  String get diseaseCause => 'Cause';

  @override
  String get diseaseSymptoms => 'Signs';

  @override
  String get diseaseTreatment => 'Treatment';

  @override
  String get diseasePrevention => 'Prevention';

  @override
  String get noDiseaseInfo => 'No disease information yet for this crop.';

  @override
  String get seedCatalogueComingSoon =>
      'A full seed catalogue with prices and suppliers is coming soon.';

  @override
  String get guidanceNote =>
      'This is guidance, not a guarantee. For advice on your farm, talk to your AGRITEX extension officer or a seed company agronomist.';

  @override
  String get talkToExpert => 'Talk to an expert';

  @override
  String get soilAndLimeTitle => 'Soil and lime';

  @override
  String get soilAndLimeOpen => 'Soil and lime: why pH matters';

  @override
  String get calculatorsTitle => 'Farm calculators';

  @override
  String get calcEnterNumbers => 'Enter numbers to see the answer.';

  @override
  String get calcPopulationTitle => 'Plant population';

  @override
  String get calcRowSpacingCm => 'Row spacing (cm)';

  @override
  String get calcStationSpacingCm => 'Spacing between plant stations (cm)';

  @override
  String get calcPlantsPerStation => 'Plants per station';

  @override
  String calcPopulationResult(String plants) {
    return '$plants plants per hectare';
  }

  @override
  String get calcFertilizerTitle => 'Fertiliser converter';

  @override
  String get calcKgPerHa => 'kg per hectare';

  @override
  String calcFertilizerResult(String bags, String kgAcre) {
    return '$bags bags (50 kg) per hectare\n$kgAcre kg per acre';
  }

  @override
  String get calcKnapsackTitle => 'Knapsack mix';

  @override
  String get calcSprayVolume => 'Spray volume (litres per hectare)';

  @override
  String get calcTankSize => 'Knapsack size (litres)';

  @override
  String get calcLabelRate => 'Label rate per hectare (mL or g)';

  @override
  String get calcLabelRateNote =>
      'Use the rate printed on the product label. Easy Farm never suggests a rate.';

  @override
  String calcKnapsackResult(String tanks, String product) {
    return '$tanks knapsacks per hectare\n$product mL or g of product per knapsack';
  }

  @override
  String get calcYieldTitle => 'Maize yield forecast';

  @override
  String get calcYieldHelp =>
      'Reap the cobs from 20 m² (22 m of row at 90 cm, or 26.6 m at 75 cm). Shell, weigh and measure moisture. Do 3–4 samples far apart.';

  @override
  String calcYieldSample(int n) {
    return 'Sample $n: grain from 20 m² (kg)';
  }

  @override
  String get calcMoisture => 'Grain moisture (%)';

  @override
  String calcYieldResult(String tonnes) {
    return 'About $tonnes tonnes per hectare at 12.5% moisture';
  }

  @override
  String get scanTitle => 'Scan';

  @override
  String get scanPlaceholderTitle => 'Crop check is coming';

  @override
  String get scanPlaceholderBody =>
      'Soon you can photograph a plant to check its growth stage and look for pests, diseases or hunger signs.';

  @override
  String get chatTitle => 'Chat';

  @override
  String get chatPlaceholderTitle => 'Ask Easy Farm is coming';

  @override
  String get chatPlaceholderBody =>
      'Soon you can ask farming questions in plain English and get answers based on the Seed Co guides.';

  @override
  String get moreTitle => 'More';

  @override
  String get moreMyRegion => 'My region';

  @override
  String get moreNoRegion => 'Not chosen yet';

  @override
  String get contactUsTitle => 'Contact us';

  @override
  String get helpSupportTitle => 'Help & Support';

  @override
  String get aboutTitle => 'About Easy Farm';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get callUs => 'Call us';

  @override
  String get emailUs => 'Email us';

  @override
  String get callSeedCo => 'Call Seed Co';

  @override
  String get callFarmAndCity => 'Call Farm and City';

  @override
  String get callAma => 'Call AMA';

  @override
  String couldNotOpen(String target) {
    return 'Could not open $target';
  }

  @override
  String get faqTitle => 'Frequently asked questions';

  @override
  String get faqSubtitle =>
      'Do you have any questions for Easy Farm? Use the answers below.';

  @override
  String get faq1Question =>
      'Where can I get the appropriate fertilizers, seeds and agrochemicals?';

  @override
  String get faq1Answer =>
      'There are a number of shops that sell fertilizers, seeds and agrochemicals in Zimbabwe. Amongst them are:\nSeedco\nFarm and City\nVeterinary\n\nYou can contact your regional farmer for more assistance.';

  @override
  String get faq2Question => 'Who do I contact when I want to sell my produce?';

  @override
  String get faq2Answer =>
      'After harvesting your crops, you can sell your produce to the Grain Marketing Board.\nYou can contact them on the following numbers:\n+263 24 2701870-95,\n+263 24 2701898\n\nAlternatively you can contact your regional farmer for assistance.';

  @override
  String get faq3Question => 'Is the Easy Farm app right for me?';

  @override
  String get faq3Answer =>
      'The Easy Farm app is a MUST for all the youth in farming and farmers wishing to improve the quality of their produce and increase productivity.\n\nTalk of FARMING MADE EASY!';

  @override
  String get cantFindAnswer => 'Couldn\'t find your answer?';

  @override
  String get submitQueryBelow => 'Send us your question below.';

  @override
  String get enterYourName => 'Your name';

  @override
  String get enterYourContact => 'Your phone or email';

  @override
  String get enterYourQuery => 'Your question';

  @override
  String get submit => 'Send';

  @override
  String get queryEmailSubject => 'Easy Farm query';

  @override
  String queryEmailBody(String name, String contact, String query) {
    return 'Name: $name\nContact: $contact\n\n$query';
  }

  @override
  String get aboutBody =>
      'Easy Farm gives Zimbabwean farmers simple crop guides for their natural region: when to plant, how to fertilise, and how to control weeds, pests and diseases.';

  @override
  String get aboutSources => 'Sources';

  @override
  String get aboutSourcesBody =>
      'Crop facts come from Seed Co guides. Each fact shows the document and page it came from.';

  @override
  String get aboutLicences => 'Open-source licences';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get themeSystem => 'Same as phone';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageValue =>
      'English (Shona and Ndebele coming later)';

  @override
  String get settingsReplayOnboarding => 'Show the welcome screens again';

  @override
  String get settingsReplayOnboardingDone =>
      'The welcome screens will show next time you open Easy Farm.';
}
