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
  String get chatTitle => 'Easy Farm Assistant';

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

  @override
  String get setFarmLocation => 'Set farm location';

  @override
  String get setFarmLocationBody =>
      'Tell Easy Farm where your farm is to see local rain, temperatures and advice.';

  @override
  String todayWeather(String max, String min, String rain) {
    return 'Today: $max° / $min°, $rain mm of rain';
  }

  @override
  String next3DaysRain(String rain) {
    return 'Next 3 days: $rain mm of rain';
  }

  @override
  String updatedAgo(String when) {
    return 'Updated $when';
  }

  @override
  String get justNow => 'just now';

  @override
  String minutesAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String hoursAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String daysAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days ago',
      one: '1 day ago',
    );
    return '$_temp0';
  }

  @override
  String weatherOfflineNote(String when) {
    return 'Could not update. Showing weather from $when.';
  }

  @override
  String get weatherUnavailable =>
      'Weather is not available. Check your internet connection and try again.';

  @override
  String get rainChartTitle => 'Rain forecast, next 16 days';

  @override
  String get rainChartAxis => 'mm per day';

  @override
  String get temperaturesTitle => 'Temperatures, next 7 days';

  @override
  String tempRange(String max, String min) {
    return '$max° / $min°';
  }

  @override
  String get seasonalTitle => 'Next 3 months';

  @override
  String get seasonalBelow =>
      'Rain over the next 3 months looks below normal for your area.';

  @override
  String get seasonalNear =>
      'Rain over the next 3 months looks close to normal for your area.';

  @override
  String get seasonalAbove =>
      'Rain over the next 3 months looks above normal for your area.';

  @override
  String get seasonalUnknown =>
      'The 3-month outlook is not available right now.';

  @override
  String get seasonalNote =>
      'Seasonal outlooks are rough guides, not promises.';

  @override
  String get adviceTitle => 'Advice for your farm';

  @override
  String get noAdvice => 'No weather advice right now.';

  @override
  String get adviceWhy => 'Why?';

  @override
  String get rainGaugeTitle => 'My rain gauge';

  @override
  String get rainGaugeBody =>
      'Your own readings replace the forecast model\'s rain for those days.';

  @override
  String get rainGaugeAdd => 'Add reading';

  @override
  String get rainGaugeEmpty => 'No readings yet.';

  @override
  String get rainGaugeDate => 'Date';

  @override
  String get rainGaugeMm => 'Rain (mm)';

  @override
  String get rainGaugeSave => 'Save reading';

  @override
  String get rainGaugeDelete => 'Delete reading';

  @override
  String get rainGaugeInvalid => 'Enter the rain in mm, for example 12.5';

  @override
  String mmValue(String mm) {
    return '$mm mm';
  }

  @override
  String get openMeteoAttribution =>
      'Weather data by Open-Meteo.com (CC BY 4.0)';

  @override
  String get farmTitle => 'My farm';

  @override
  String get farmName => 'Farm name';

  @override
  String get farmDefaultName => 'My farm';

  @override
  String get farmLocation => 'Location';

  @override
  String get useMyLocation => 'Use my location';

  @override
  String get locationRationaleTitle => 'Use your location?';

  @override
  String get locationRationaleBody =>
      'Easy Farm uses your phone\'s location only to find your farm\'s weather and natural region. A rounded position (about 1 km) is sent to the weather service, Open-Meteo. Nothing else is shared.';

  @override
  String get allow => 'Allow';

  @override
  String get notNow => 'Not now';

  @override
  String get locationDenied =>
      'Location is off or not allowed. Choose your district instead.';

  @override
  String get locationFinding => 'Finding your location…';

  @override
  String get orChooseDistrict => 'Or choose your district';

  @override
  String get districtLabel => 'District';

  @override
  String locationNear(String district, String province) {
    return 'Near $district, $province';
  }

  @override
  String regionHint(String district, String region, String current) {
    return 'Farms near $district are usually in $region. Your chosen region is $current.';
  }

  @override
  String regionFromLocation(String district, String region) {
    return 'Near $district: usually $region. Check this matches the rain on your farm.';
  }

  @override
  String get changeRegion => 'Change region';

  @override
  String get farmIrrigated => 'I can irrigate';

  @override
  String get farmSoil => 'Soil';

  @override
  String get soilSand => 'Sandy';

  @override
  String get soilClay => 'Clay';

  @override
  String get farmCrops => 'Crops I grow';

  @override
  String get farmCropsBody =>
      'Add a planting date to get advice for each stage, such as frost at flowering.';

  @override
  String plantedOn(String date) {
    return 'Planted $date';
  }

  @override
  String get setPlantingDate => 'Add planting date';

  @override
  String get saveFarm => 'Save farm';

  @override
  String get farmNeedsLocation => 'Choose a location first.';

  @override
  String get moreMyFarm => 'My farm';

  @override
  String get plantingStatusTitle => 'Plant now?';

  @override
  String get signalPlantNow => 'Plant now';

  @override
  String get signalWait => 'Wait';

  @override
  String get signalLate => 'Late';

  @override
  String get signalOutOfWindow => 'Not planting time';

  @override
  String get outOfWindowBody =>
      'It is not planting time for this crop in your area.';

  @override
  String get plantingNeedsFarm =>
      'Set your farm location to see a live Plant now / Wait signal.';

  @override
  String get hoeTest =>
      'The app cannot measure soil moisture: dig with a hoe to check the soil is wet deep enough before planting.';

  @override
  String get weatherAlertsTitle => 'Weather alerts';

  @override
  String get weatherAlertsBody =>
      'At most one alert a day: when it is time to plant a crop you grow, or when a dry spell or heavy rain is coming. Checked when Easy Farm is opened.';

  @override
  String get weatherAlertsDenied =>
      'Notifications are not allowed on this phone.';

  @override
  String get seedTopPicks => 'Top picks for your farm';

  @override
  String get seedTopPicksNeedRegion =>
      'Choose your region to see the best varieties for your farm.';

  @override
  String seedReasonLateStart(int days) {
    return 'Matures in about $days days, which suits your late start';
  }

  @override
  String get seedReasonDrought =>
      'Drought tolerant, which helps if the season is drier than normal';

  @override
  String seedReasonHighYield(String yield) {
    return 'High yield potential (up to $yield t/ha) for a wetter season';
  }

  @override
  String seedReasonDisease(String disease) {
    return 'Tolerates $disease, a concern on your farm';
  }

  @override
  String seedReasonFits(int days, int left) {
    return 'Matures in about $days days, which fits the $left days left in your season';
  }

  @override
  String seedReasonListed(String region, String water) {
    return 'Listed by the seed company for $region ($water)';
  }

  @override
  String get seedReasonRegionUnknown =>
      'The seed company does not say which regions it suits — check before buying';

  @override
  String get seedReasonDaysUnknown => 'Days to maturity are not published';

  @override
  String seedReasonNoneFit(int days, int left) {
    return 'Even this needs about $days days and only $left are left — think about irrigation or another crop';
  }

  @override
  String get seedSpreadTitle => 'Spread the risk';

  @override
  String seedSpreadFull(String main, String earlier, String later) {
    return 'Plant about half your maize with $main, a quarter with the earlier $earlier and a quarter with the later $later. Plant $later first and $earlier last.';
  }

  @override
  String seedSpreadEarlier(String main, String earlier) {
    return 'Plant about three quarters of your maize with $main and a quarter with the earlier $earlier. Plant $earlier last.';
  }

  @override
  String seedSpreadLater(String main, String later) {
    return 'Plant about three quarters of your maize with $main and a quarter with the later $later. Plant $later first.';
  }

  @override
  String get seedTryNew =>
      'Try a new hybrid on a small area to compare it with the ones you know.';

  @override
  String get seedCertifiedTip =>
      'Buy certified seed in sealed, labelled bags from registered agro-dealers.';

  @override
  String get seedNotSponsored =>
      'Easy Farm is not sponsored by any seed company. Varieties are ranked on how well they fit your farm only.';

  @override
  String get seedSponsored => 'Sponsored';

  @override
  String get seedNoVarieties =>
      'No checked varieties yet for this crop. Ask your agro-dealer or AGRITEX officer.';

  @override
  String get seedAllVarieties => 'All varieties';

  @override
  String get seedFilterCompany => 'Company';

  @override
  String get seedFilterMaturity => 'Maturity';

  @override
  String get seedFilterWater => 'Water';

  @override
  String get seedAny => 'Any';

  @override
  String get seedDryland => 'dryland';

  @override
  String get seedIrrigated => 'irrigated';

  @override
  String get seedDrylandLabel => 'Dryland';

  @override
  String get seedIrrigatedLabel => 'Irrigated';

  @override
  String get maturityUltraEarly => 'Ultra-early';

  @override
  String get maturityVeryEarly => 'Very early';

  @override
  String get maturityEarly => 'Early';

  @override
  String get maturityMedium => 'Medium';

  @override
  String get maturityLate => 'Late';

  @override
  String get bandLowveld => 'lowveld';

  @override
  String get bandMiddleveld => 'middleveld';

  @override
  String get bandHighveld => 'highveld';

  @override
  String seedDays(String days) {
    return '$days days';
  }

  @override
  String seedDaysBand(String days, String band) {
    return '$days days in the $band';
  }

  @override
  String seedYield(String t) {
    return 'Up to $t t/ha';
  }

  @override
  String get seedDroughtHigh => 'Drought tolerant';

  @override
  String get seedDroughtMedium => 'Some drought tolerance';

  @override
  String get seedClimateSmart => 'Climate-smart';

  @override
  String seedDiseaseT(String disease) {
    return '$disease: tolerant';
  }

  @override
  String seedDiseaseMT(String disease) {
    return '$disease: moderately tolerant';
  }

  @override
  String get seedInactive =>
      'Not on the company\'s current list — it may no longer be sold.';

  @override
  String get seedNeedsReview => 'Some details are still being checked.';

  @override
  String get seedCompanyUnknown => 'Seed company not named';

  @override
  String get seedDetailCompany => 'Company';

  @override
  String get seedDetailMaturity => 'Maturity';

  @override
  String get seedDetailDays => 'Days to maturity';

  @override
  String get seedDetailRegionsDryland => 'Regions (dryland)';

  @override
  String get seedDetailRegionsIrrigated => 'Regions (irrigated)';

  @override
  String get seedNotPublished => 'Not published';

  @override
  String get seedDetailYield => 'Yield potential';

  @override
  String get seedDetailSeedRate => 'Seed rate';

  @override
  String seedKgHa(String range) {
    return '$range kg/ha';
  }

  @override
  String get seedDetailPopulation => 'Plant population';

  @override
  String seedPlantsHa(String plants) {
    return '$plants plants/ha';
  }

  @override
  String seedPopulationForYield(int t, String plants) {
    return 'For $t t/ha: about $plants plants per hectare';
  }

  @override
  String seedPopulationNoValue(int t) {
    return 'The Seed Co table has no figure for this hybrid at $t t/ha.';
  }

  @override
  String get seedExpectedYield => 'Your expected yield';

  @override
  String get seedDetailGrowth => 'Growth habit';

  @override
  String get seedDetailDiseases => 'Disease tolerance';

  @override
  String seedNoTolerantFor(String disease) {
    return 'No variety is tolerant to $disease.';
  }

  @override
  String get seedDetailNotes => 'Notes';

  @override
  String get seedDetailSources => 'Sources';

  @override
  String seedLastChecked(String date) {
    return 'Last checked $date';
  }

  @override
  String get seedCallAgronomist => 'Call agronomist';

  @override
  String get seedContactAgronomist => 'Contact an agronomist';

  @override
  String get seedWhereToBuy => 'Where to buy';

  @override
  String get seedAskAgroDealer =>
      'Ask your agro-dealer or AGRITEX officer where to buy this seed.';

  @override
  String seedDocPage(String file, int page) {
    return '$file, page $page';
  }

  @override
  String get finderTitle => 'Variety finder';

  @override
  String get finderIntro =>
      'Find seed varieties that suit your area, season and water.';

  @override
  String get finderProvince => 'Province';

  @override
  String get finderDistrict => 'District';

  @override
  String get finderRegion => 'Natural region';

  @override
  String get finderCrop => 'Crop';

  @override
  String get finderSeason => 'Season';

  @override
  String get seasonSummer => 'Summer';

  @override
  String get seasonWinter => 'Winter';

  @override
  String get finderWater => 'Water source';

  @override
  String get finderDroughtOnly => 'Drought-resilient only';

  @override
  String get finderPlantingDate => 'Planting date';

  @override
  String finderResults(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n varieties',
      one: '1 variety',
      zero: 'No varieties match',
    );
    return '$_temp0';
  }

  @override
  String plantNowVariety(String variety) {
    return 'Try $variety';
  }

  @override
  String get tabGrow => 'How to grow';

  @override
  String get cardWhenToPlant => 'When and how to plant';

  @override
  String get cardSoilFertiliser => 'Soil and fertiliser';

  @override
  String get cardWeedsCare => 'Weeds, pests and care';

  @override
  String get cardHarvest => 'Harvest and storage';

  @override
  String get cardGoodToKnow => 'Good to know';

  @override
  String get growNoInfo =>
      'Detailed growing advice for this crop is not available yet. Ask your AGRITEX extension officer.';

  @override
  String get sourcesTitle => 'Sources';

  @override
  String get moreFromGuide => 'More from the Easy Farm guide';

  @override
  String sourcePages(String document, String pages) {
    return '$document, page $pages';
  }

  @override
  String get sourceEasyFarmGuide =>
      'Easy Farm crop guide (original app content)';

  @override
  String get sourceReviewNote => '* Being checked by an agronomist';

  @override
  String diseasePhotoCredit(String author, String license) {
    return 'Photo: $author · $license';
  }

  @override
  String get diseasePhotosSource =>
      'Photos: Wikimedia Commons. The author and licence are shown under each photo.';

  @override
  String get seedSourcesNote =>
      'Each variety page shows where its details come from and when they were last checked.';

  @override
  String get signalPlantingTime => 'Planting time';

  @override
  String get signalSoon => 'Plant soon';

  @override
  String get plantingTimeBody =>
      'This is the usual planting time for this crop. Set your farm location to check whether the rain is right now.';

  @override
  String get plantSoonBody =>
      'Planting usually starts next month. Get your land, seed and fertiliser ready.';

  @override
  String get growthCheckTitle => 'Growth check';

  @override
  String get growthCheckIntro =>
      'Measure your crop from a photo and see if it is growing as it should.';

  @override
  String get noPlantingsTitle => 'No plantings yet';

  @override
  String get noPlantingsBody =>
      'Add a planting for each field you want to follow.';

  @override
  String get addPlanting => 'Add a planting';

  @override
  String get healthCheckTitle => 'Health check';

  @override
  String get healthCheckSoonBody =>
      'Coming soon: check leaves for pests, diseases and nutrient shortages from a photo.';

  @override
  String get plantingFormNew => 'New planting';

  @override
  String get plantingFormEdit => 'Edit planting';

  @override
  String get fieldCrop => 'Crop';

  @override
  String get fieldVariety => 'Variety';

  @override
  String get varietyOther => 'Other / not in the list';

  @override
  String get fieldVarietyOther => 'Variety name';

  @override
  String get fieldFieldName => 'Field name';

  @override
  String get fieldFieldNameHint => 'e.g. Top field';

  @override
  String get fieldPlantingDate => 'Planting date';

  @override
  String get fieldEmergenceDate => 'Date the crop came up';

  @override
  String get emergenceHint => 'Optional, but it makes the check more accurate.';

  @override
  String get pickDate => 'Pick a date';

  @override
  String get fieldAreaHa => 'Area (hectares)';

  @override
  String get fieldIrrigated => 'Irrigated';

  @override
  String get fieldIrrigatedSub => 'Off means dryland (rain-fed)';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get requiredField => 'Please fill this in';

  @override
  String get emergenceBeforePlanting =>
      'The crop can\'t come up before it was planted.';

  @override
  String get dateInFuture => 'This date is in the future.';

  @override
  String plantingTitle(String crop, String field) {
    return '$crop – $field';
  }

  @override
  String get deletePlanting => 'Delete planting';

  @override
  String get deletePlantingBody =>
      'This deletes the planting and all its growth checks and photos.';

  @override
  String get editPlanting => 'Edit planting';

  @override
  String emergedOn(String date) {
    return 'Came up $date';
  }

  @override
  String get emergenceNotRecorded => 'Date the crop came up: not recorded';

  @override
  String get addEmergenceTip =>
      'Add the date the crop came up for a more accurate check.';

  @override
  String areaHa(String area) {
    return '$area ha';
  }

  @override
  String dayAfterEmergence(int day) {
    return 'Day $day after the crop came up';
  }

  @override
  String dayFromPlanting(int day) {
    return 'About day $day after the crop came up (estimated from the planting date)';
  }

  @override
  String expectedNow(String min, String max) {
    return 'Expected now: $min–$max cm';
  }

  @override
  String get noBenchmarkCrop => 'No benchmark yet for this crop';

  @override
  String get noBenchmarkCropBody =>
      'An agronomist has not set expected heights for this crop yet. Your measurements are still saved so you can follow progress.';

  @override
  String get noBenchmarkDay => 'No benchmark for this day yet';

  @override
  String get noBenchmarkDayBody =>
      'Expected heights are only set for some days so far. Your measurement is still saved.';

  @override
  String get beforeEmergence => 'The crop has not come up yet.';

  @override
  String get stagesTitle => 'Stages and tasks';

  @override
  String get stageNow => 'Now';

  @override
  String get stageNext => 'Next';

  @override
  String stageDates(String from, String to) {
    return '$from – $to';
  }

  @override
  String stageFrom(String from) {
    return 'From $from';
  }

  @override
  String matureHeight(String variety, String cm) {
    return '$variety grows to about $cm cm.';
  }

  @override
  String get progressTitle => 'Progress';

  @override
  String get chartDays => 'Days after the crop came up';

  @override
  String get chartExpected => 'Expected range';

  @override
  String get chartYours => 'Your crop';

  @override
  String get scansTitle => 'Growth checks';

  @override
  String get noScansYet => 'No growth checks yet.';

  @override
  String get newGrowthCheck => 'New growth check';

  @override
  String get measureGuideTitle => 'How to take the photo';

  @override
  String get measureStep1 =>
      'Hold a reference upright right next to the plant.';

  @override
  String get measureStep2 => 'Stand about 1 m away.';

  @override
  String get measureStep3 =>
      'Hold the phone at the middle height of the plant.';

  @override
  String get measureStep4 =>
      'Keep the whole plant and the whole reference in the photo.';

  @override
  String get measureSpreadTip =>
      'Measure 3–5 plants picked across the field, not just the best one.';

  @override
  String get referenceTitle => 'What will you hold next to the plant?';

  @override
  String get refRuler => '30 cm ruler';

  @override
  String get refA4 => 'A4 sheet held upright (29.7 cm)';

  @override
  String get refStick => 'Stick marked every 5 cm';

  @override
  String get refCustom => 'Something else';

  @override
  String get refStickHow =>
      'How to make one: take a straight stick and mark it every 5 cm with a ruler or tape measure, using paint or a knife. Put the dots on the lowest and highest marks you can see.';

  @override
  String get refLengthLabel => 'Length between the two ends you will mark (cm)';

  @override
  String get takePhoto => 'Take photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get photoFailed => 'We couldn\'t read that photo. Please try again.';

  @override
  String measureTitle(int n) {
    return 'Measure plant $n';
  }

  @override
  String get dragHandlesHelp =>
      'Drag the four dots: bottom and top of the reference, the plant base at the soil, and the highest natural leaf point (don\'t stretch the leaf).';

  @override
  String get handleRefBottom => 'Reference bottom';

  @override
  String get handleRefTop => 'Reference top';

  @override
  String get handlePlantBase => 'Plant base';

  @override
  String get handlePlantTop => 'Plant top';

  @override
  String heightResult(String cm, String low, String high) {
    return 'Height: $cm cm ($low–$high cm)';
  }

  @override
  String get heightNeedsReference =>
      'Place both reference dots to get a height.';

  @override
  String get leafCountQuestion => 'How many leaves can you count?';

  @override
  String get leafCountNone => 'Not counted';

  @override
  String get autoPlace => 'Place the dots for me (uses data)';

  @override
  String get autoPlacing => 'Asking Easy Farm…';

  @override
  String get autoPlaced =>
      'Dots placed. Check them and move any that are wrong.';

  @override
  String get autoNoReference =>
      'We couldn\'t find the reference in the photo. Please retake it with the whole reference in view.';

  @override
  String get autoOffline =>
      'Couldn\'t reach Easy Farm. Place the dots by hand.';

  @override
  String get retake => 'Retake';

  @override
  String get savePlant => 'Save this plant';

  @override
  String get plantsMeasuredTitle => 'Plants measured';

  @override
  String plantHeightLine(int n, String cm) {
    return 'Plant $n: $cm cm';
  }

  @override
  String plantLeaves(int count) {
    return '$count leaves';
  }

  @override
  String get measureAnother => 'Measure another plant';

  @override
  String get measureMoreTip => 'Try to measure 3–5 plants across the field.';

  @override
  String get finishCheck => 'See the result';

  @override
  String get statusOnTrack => 'On track';

  @override
  String get statusSlightlyBehind => 'Slightly behind';

  @override
  String get statusBehind => 'Behind';

  @override
  String get statusAhead => 'Ahead';

  @override
  String get statusNoBenchmark => 'No benchmark';

  @override
  String get resultTitle => 'Growth check result';

  @override
  String resultAverage(String cm, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plants',
      one: '1 plant',
    );
    return 'Average $cm cm from $_temp0 (±10%)';
  }

  @override
  String resultExpected(int day, String min, String max) {
    return 'Expected on day $day: $min–$max cm';
  }

  @override
  String get resultFromPlanting =>
      'Counted from the planting date because no emergence date was recorded, so the expected range is wider.';

  @override
  String get resultAheadNote => 'Taller than expected. This is usually fine.';

  @override
  String get resultOnTrackNote => 'Your crop is growing as expected.';

  @override
  String get resultBehindNote =>
      'Your crop is smaller than expected. Answer a few questions to find likely causes.';

  @override
  String resultFewPlants(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plants were',
      one: '1 plant was',
    );
    return 'Only $_temp0 measured. Measure 3–5 plants across the field for a fairer picture.';
  }

  @override
  String get startSurvey => 'Find out why (about 10 questions)';

  @override
  String get continueSurvey => 'Continue the questions';

  @override
  String get seeCauses => 'See likely causes';

  @override
  String get surveyTitle => 'Why is it behind?';

  @override
  String surveyProgress(int n, int total) {
    return 'Question $n of $total';
  }

  @override
  String get knownTitle => 'What Easy Farm already knows';

  @override
  String knownVariety(String name) {
    return 'Variety: $name';
  }

  @override
  String knownPlanted(String date, int days) {
    return 'Planted $date ($days days ago)';
  }

  @override
  String knownRainGauge(String mm, int days) {
    return 'Your rain gauge since planting: $mm mm ($days readings)';
  }

  @override
  String knownRainModel(String mm, int days) {
    return 'Rain in the last $days days (weather data): $mm mm';
  }

  @override
  String knownDrySpell(int days) {
    return 'Dry spell: $days dry days in a row';
  }

  @override
  String get knownDrySpellAhead => 'A dry spell is forecast';

  @override
  String get knownNoDrySpell => 'No dry spell recorded';

  @override
  String get knownNoWeather =>
      'No weather yet. Set your farm location to add rain and dry spells.';

  @override
  String get numberHint => 'Type a number';

  @override
  String get nextQuestion => 'Next';

  @override
  String get skipQuestion => 'Skip';

  @override
  String get leaveSurveyTitle => 'Leave the questions?';

  @override
  String get leaveSurveyBody =>
      'Save your answers to finish later, or discard them.';

  @override
  String get saveAndLeave => 'Save and leave';

  @override
  String get keepGoing => 'Keep going';

  @override
  String get causesTitle => 'Likely causes';

  @override
  String get causesIntro =>
      'Based on your answers and the weather. These are likely causes, not a certain diagnosis.';

  @override
  String get urgencyNow => 'Act now';

  @override
  String get urgencySoon => 'Soon';

  @override
  String get urgencyNextSeason => 'Next season';

  @override
  String get whyWeThink => 'Why we think so';

  @override
  String get whatToDoNow => 'What to do now';

  @override
  String get nextSeasonTitle => 'Next season';

  @override
  String linkGuide(String crop) {
    return '$crop guide';
  }

  @override
  String get linkHealthCheck => 'Health check';

  @override
  String get linkSoilLime => 'Soil and lime';

  @override
  String get linkWeather => 'Weather';

  @override
  String get noCauseTitle => 'No clear cause from your answers';

  @override
  String get noCauseBody =>
      'Check again in a week, or ask an expert to look at the field.';

  @override
  String get stillUnsure => 'Still unsure? Contact your AGRITEX officer';

  @override
  String get askChat => 'Ask Easy Farm chat';

  @override
  String causeSources(String list) {
    return 'Sources: $list';
  }

  @override
  String agritexTitle(String district) {
    return 'AGRITEX officer for $district';
  }

  @override
  String agritexNoNumbers(String district) {
    return 'Easy Farm does not have AGRITEX office numbers yet. Visit or call the AGRITEX office in $district, or use a number below.';
  }

  @override
  String get agritexNoDistrict =>
      'Set your farm location so we can show your district\'s AGRITEX office.';

  @override
  String get chatContextTitle => 'About your growth check';

  @override
  String chatContextScan(
    String crop,
    String field,
    String date,
    String status,
  ) {
    return '$crop, $field, $date: $status';
  }

  @override
  String get ruleReviewNote => 'An agronomist has not yet checked this advice.';

  @override
  String get kindDiseases => 'Diseases';

  @override
  String get kindPests => 'Pests';

  @override
  String get kindDeficiencies => 'Nutrient shortages';

  @override
  String get kindDisorders => 'Other problems';

  @override
  String get diseaseThreshold => 'When to spray';

  @override
  String get diseaseNoCureLabel => 'No cure';

  @override
  String get diseaseNoCure =>
      'There is no cure. Control the insects that spread it, plant certified seed and choose tolerant varieties.';

  @override
  String get healthReadyTitle => 'Your crop check is ready';

  @override
  String healthReadyBody(int count, String crop) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count crop checks',
      one: 'your $crop photos',
    );
    return 'Easy Farm checked $_temp0.';
  }

  @override
  String get checkMyCropButton => 'Check my crop';

  @override
  String get symptomCheckerButton => 'Symptom checker (works offline)';

  @override
  String get healthIntro =>
      'Photograph a sick plant. Easy Farm looks for diseases, pests and nutrient shortages and tells you what to do.';

  @override
  String get healthRecent => 'Recent crop checks';

  @override
  String healthQueuedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count checks are waiting for internet',
      one: '1 check is waiting for internet',
    );
    return '$_temp0';
  }

  @override
  String get healthCaptureTitle => 'Check my crop';

  @override
  String get healthCaptureIntro =>
      'Take 1–3 photos in daylight: the worst-affected leaf close up (both sides if you can), and the whole plant.';

  @override
  String get healthSlotLeaf => 'Worst leaf, close up';

  @override
  String get healthSlotLeafBack => 'Back of the same leaf (optional)';

  @override
  String get healthSlotPlant => 'The whole plant (optional)';

  @override
  String get healthPhotoOk => 'Good photo';

  @override
  String get healthTipBlurry =>
      'The photo is blurry. Hold the phone still, tap the screen on the leaf to focus, and try again.';

  @override
  String get healthTipDark =>
      'The photo is too dark. Stand with the sun behind you or move into daylight.';

  @override
  String get healthTipSmall =>
      'The plant is too small in the photo. Move closer so the leaf fills most of the picture.';

  @override
  String get useAnyway => 'Use it anyway';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get healthPrivacy =>
      'Photos are sent to Easy Farm to check them. Location data is removed first, and photos are not kept unless you agree.';

  @override
  String get healthSending => 'Checking your photos…';

  @override
  String get healthQueuedTitle => 'We will check this when you are back online';

  @override
  String get healthQueuedBody =>
      'Your photos are saved on the phone. Easy Farm sends them as soon as you have internet and tells you when the result is ready.';

  @override
  String get healthTryNow => 'Try again now';

  @override
  String get healthFailedTitle => 'We could not check these photos';

  @override
  String get healthFailedBody =>
      'Something went wrong at Easy Farm. Try again later, or use the symptom checker.';

  @override
  String get healthNotPlantTitle => 'We couldn\'t see a crop in this photo';

  @override
  String get healthNotPlantBody =>
      'Take a close photo of one leaf in daylight, so the leaf fills most of the picture.';

  @override
  String get healthRetake => 'Take new photos';

  @override
  String get healthDemo =>
      'Demo result: the Easy Farm checking service is not connected yet. Do not act on this result.';

  @override
  String get healthResultTitle => 'Crop check result';

  @override
  String get healthStatusHealthy => 'Healthy';

  @override
  String healthHeadlineHealthy(String crop) {
    return 'Your $crop looks healthy.';
  }

  @override
  String healthHeadlineLikely(String crop, String problem) {
    return 'Your $crop shows signs that look like $problem.';
  }

  @override
  String healthHeadlinePossible(String crop, String problem) {
    return 'Your $crop may have $problem.';
  }

  @override
  String healthHeadlineUnsure(String crop) {
    return 'We are not sure what is wrong with your $crop.';
  }

  @override
  String healthPossibleLabel(String label) {
    return 'Possible $label';
  }

  @override
  String get healthUnmappedBody =>
      'Easy Farm does not have checked advice for this problem yet. Please show the plant to an expert.';

  @override
  String healthCropMismatch(String crop) {
    return 'This may not be $crop. Check that you picked the right crop.';
  }

  @override
  String get confidenceLikely => 'Likely';

  @override
  String get confidencePossible => 'Possible';

  @override
  String get confidenceUnsure => 'Unsure';

  @override
  String healthConfidence(String word) {
    return 'How sure: $word';
  }

  @override
  String get healthQuestionsTitle => 'Help us be more sure';

  @override
  String get healthQuestionsBody =>
      'Look at the plant and answer these questions.';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String healthExample(String name) {
    return 'Example: $name';
  }

  @override
  String get healthWhatWeSee => 'What we see';

  @override
  String get healthWhy => 'Why it happens';

  @override
  String get healthDoNow => 'What to do now';

  @override
  String get healthPrevent => 'How to prevent it next season';

  @override
  String get healthOthers => 'Other possibilities';

  @override
  String healthOtherLine(String name, String word) {
    return '$name ($word)';
  }

  @override
  String get healthSprayTitle => 'If you need to spray';

  @override
  String get healthSprayIntro =>
      'Products with one of these active ingredients are listed for this problem in the Seed Co Farmers Guide:';

  @override
  String healthHarvestInterval(int days) {
    return 'Guide value: wait $days days between the last spray and harvest. Check the label.';
  }

  @override
  String healthTradeNames(String names) {
    return 'Example products: $names';
  }

  @override
  String healthTolerant(String names) {
    return 'Varieties rated tolerant: $names';
  }

  @override
  String get healthDisclaimer =>
      'This is a guide, not a final diagnosis. An expert who sees the field can tell you for sure.';

  @override
  String get expertCardTitle => 'Talk to an expert';

  @override
  String get expertCardBody =>
      'An AGRITEX extension officer or a seed company agronomist can look at the plant and confirm what it is.';

  @override
  String get findExpert => 'Find an expert';

  @override
  String get shareScan => 'Share scan';

  @override
  String get measureWithPlantPhoto =>
      'Measure growth with the whole-plant photo';

  @override
  String get feedbackTitle => 'Was this right?';

  @override
  String get feedbackRight => 'Yes, it was right';

  @override
  String get feedbackWrong => 'No, it was wrong';

  @override
  String get feedbackExpert => 'An expert said it was…';

  @override
  String get feedbackExpertHint => 'What did the expert say?';

  @override
  String get feedbackConsent =>
      'Easy Farm may keep these photos to improve crop checks';

  @override
  String get feedbackSend => 'Send';

  @override
  String get feedbackThanks => 'Thank you. This helps Easy Farm get better.';

  @override
  String get symptomTitle => 'Symptom checker';

  @override
  String get symptomIntro =>
      'Pick what you see on the plant. This works without internet.';

  @override
  String symptomPicked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count picked',
      one: '1 picked',
      zero: 'Nothing picked',
    );
    return '$_temp0';
  }

  @override
  String get symptomResults => 'Problems that match';

  @override
  String get symptomNone => 'Pick one or more signs to see matching problems.';

  @override
  String symptomMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Matches $count of your signs',
      one: 'Matches 1 of your signs',
    );
    return '$_temp0';
  }

  @override
  String get healthHistory => 'Crop checks';

  @override
  String get healthStateQueued => 'Waiting';

  @override
  String get healthStateFailed => 'Not checked';

  @override
  String get expertsTitle => 'Experts and contacts';

  @override
  String get expertsAll => 'All';

  @override
  String get expertCall => 'Call';

  @override
  String get expertWhatsApp => 'WhatsApp';

  @override
  String get expertEmail => 'Email';

  @override
  String expertHours(String hours) {
    return 'Open: $hours';
  }

  @override
  String get expertNational => 'Whole country';

  @override
  String get shareReportTitle => 'Easy Farm crop check';

  @override
  String healthGrowthStageDay(int day) {
    return 'Day $day after the crop came up';
  }

  @override
  String get usefulLinksTitle => 'Useful links';

  @override
  String get linksNeutralNote =>
      'Seed companies in alphabetical order. Easy Farm is not paid by any of them.';

  @override
  String get linkBuyOnline => 'Buy seed online';

  @override
  String get linkVideos => 'Farming videos';

  @override
  String get linkContactAgronomist => 'Contact and sales agronomists';

  @override
  String get chatEmptyTitle => 'Ask a farming question';

  @override
  String get chatEmptyBody =>
      'Answers use Easy Farm\'s crop guides, seed list and your farm\'s weather.';

  @override
  String chatSuggestPlant(String crop) {
    return 'Is it time to plant $crop in my area?';
  }

  @override
  String chatSuggestSeed(String crop) {
    return 'Which $crop seed suits a late start?';
  }

  @override
  String get chatSuggestFaw => 'How do I control fall armyworm?';

  @override
  String chatSuggestTopdress(String crop) {
    return 'When should I top-dress $crop?';
  }

  @override
  String get chatInputHint => 'Ask about your crops, weather or farm';

  @override
  String get chatSend => 'Send';

  @override
  String get chatCamera => 'Check a crop with a photo';

  @override
  String get chatMic => 'Speak your question';

  @override
  String get chatListening => 'Listening…';

  @override
  String get chatMicUnavailable =>
      'Voice typing is not available on this phone.';

  @override
  String get chatMenu => 'Chat options';

  @override
  String get chatClear => 'Clear chat';

  @override
  String get chatClearTitle => 'Clear the chat?';

  @override
  String get chatClearBody => 'This deletes the conversation on this phone.';

  @override
  String get chatCopied => 'Copied';

  @override
  String get chatHelpful => 'Helpful';

  @override
  String get chatNotHelpful => 'Not helpful';

  @override
  String get chatOfflineTitle => 'You\'re offline';

  @override
  String get chatOfflineBody =>
      'Here is what Easy Farm has on the phone about this:';

  @override
  String get chatOfflineNone =>
      'Nothing found on the phone. Try other words, or ask again when you are online.';

  @override
  String get chatError => 'Something went wrong. Please try again.';

  @override
  String get chatDemo =>
      'Demo answer: the Easy Farm Assistant is not connected yet.';

  @override
  String get chatGuidance => 'Guidance, not a guarantee.';

  @override
  String get chatTyping => 'Easy Farm Assistant is typing';

  @override
  String get chatHealthUser => 'I sent crop check photos.';

  @override
  String chatHealthReply(String headline) {
    return '$headline Tap below to see the full result.';
  }

  @override
  String get chatHealthQueued =>
      'Your crop check is saved. Easy Farm will check it when you are back online.';

  @override
  String get chatOpen => 'Open';

  @override
  String get chatSeeResult => 'See the full result';

  @override
  String get voiceInputTitle => 'Voice typing in the chat';

  @override
  String get voiceInputBody =>
      'Shows a microphone button. Your phone\'s speech service turns what you say into text.';

  @override
  String get consentTitle => 'Your data and Easy Farm';

  @override
  String get consentIntro =>
      'Before you start, here is what Easy Farm uses and why. You can delete it at any time.';

  @override
  String get consentLocationTitle => 'Location';

  @override
  String get consentLocationBody =>
      'Only if you allow it. Rounded to about 1 km and used for your weather and natural region.';

  @override
  String get consentPhotosTitle => 'Photos';

  @override
  String get consentPhotosBody =>
      'Only when you check a crop. Location data is removed first. The checking service deletes them after the check, unless you agree to share them.';

  @override
  String get consentChatTitle => 'Chat questions';

  @override
  String get consentChatBody =>
      'Sent to Easy Farm\'s assistant with your region, district and crops so it can answer. Never your name or phone number.';

  @override
  String get consentPhoneTitle => 'On your phone';

  @override
  String get consentPhoneBody =>
      'Your farm, plantings, rain readings and chat history stay on this phone.';

  @override
  String get consentDeleteTitle => 'Delete it';

  @override
  String get consentDeleteBody =>
      'Settings, then \"Delete my data\" removes everything on the phone and on Easy Farm\'s server.';

  @override
  String get readPrivacyPolicy => 'Read the full privacy policy';

  @override
  String get consentAgree => 'I agree';

  @override
  String get privacyTitle => 'Privacy policy';

  @override
  String get privacySettingsTitle => 'Your data';

  @override
  String get deleteDataTitle => 'Delete my data';

  @override
  String get deleteDataSubtitle =>
      'Removes your farm, checks, photos and chat from this phone and from Easy Farm\'s server';

  @override
  String get deleteDataBody =>
      'This deletes your farm, plantings, rain readings, crop checks, photos and chat history from this phone, and asks Easy Farm\'s server to delete what it holds for this phone. It cannot be undone.';

  @override
  String get deleteDataConfirm => 'Delete everything';

  @override
  String get deleteDataDone => 'Your data was deleted.';

  @override
  String get deleteDataQueued =>
      'Deleted on this phone. Easy Farm\'s server will delete its copy when you are back online.';

  @override
  String get healthCheckSoonTitle => 'Health check is coming';

  @override
  String get healthCheckSoonPage =>
      'Soon you will be able to photograph a leaf and check it for pests, diseases and nutrient shortages. Until then, compare with the pictures in the crop guide\'s Diseases tab or ask your AGRITEX officer.';
}
