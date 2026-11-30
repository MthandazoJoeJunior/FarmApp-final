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
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get submit => 'Submit';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get exitDialogTitle => 'Are you sure?';

  @override
  String get exitDialogBody => 'Do you want to exit Easy Farm';

  @override
  String get drawerHome => 'Home';

  @override
  String get drawerContactUs => 'Contact Us';

  @override
  String get drawerHelpSupport => 'Help & Support';

  @override
  String get myProvince => 'My Province';

  @override
  String get myRegion => 'My Region';

  @override
  String get selectYourProvince => 'Select Your Province';

  @override
  String get selectYourRegion => 'Select Your Region';

  @override
  String regionOption(String code) {
    return 'Region $code';
  }

  @override
  String estimateRegion(String code) {
    return 'Estimate Region $code';
  }

  @override
  String get recommended => 'Recommended';

  @override
  String get searchHint => 'Search';

  @override
  String get contactUsTitle => 'Contact Us';

  @override
  String get callUs => 'Call Us';

  @override
  String get emailUs => 'Email Us';

  @override
  String get callSeedCo => 'Call SeedCo';

  @override
  String get callFarmAndCity => 'Call Farm and City';

  @override
  String get callAma => 'Call AMA';

  @override
  String couldNotOpen(String target) {
    return 'Could not open $target';
  }

  @override
  String get helpSupportTitle => 'Help & Support';

  @override
  String get faqTitle => 'Frequently Asked Questions';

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
  String get cantFindAnswer => 'Couldn\'t get your answer?';

  @override
  String get submitQueryBelow => 'Submit your query below.';

  @override
  String get enterYourName => 'Enter Your Name';

  @override
  String get enterYourContact => 'Enter Your Contact';

  @override
  String get enterYourQuery => 'Enter Your Query';

  @override
  String get queryEmailSubject => 'Easy Farm query';

  @override
  String queryEmailBody(String name, String contact, String query) {
    return 'Name: $name\nContact: $contact\n\n$query';
  }

  @override
  String get loadError =>
      'Could not load farm information. Please restart Easy Farm.';

  @override
  String sourceRef(String file, int page) {
    return 'Source: $file, page $page';
  }

  @override
  String get guidanceNote =>
      'This is guidance, not a guarantee. For advice on your farm, talk to your AGRITEX extension officer or a seed company agronomist.';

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
}
