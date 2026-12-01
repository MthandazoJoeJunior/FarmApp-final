import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import 'faq.dart';

final faqProvider = FutureProvider<FaqCatalog>((ref) async => FaqCatalog.fromJson(
    jsonDecode(await ref.watch(assetBundleProvider).loadString('assets/data/faq.json')) as Map<String, dynamic>));

final usefulLinksProvider = FutureProvider<UsefulLinks>((ref) async => UsefulLinks.fromJson(
    jsonDecode(await ref.watch(assetBundleProvider).loadString('assets/data/links.json')) as Map<String, dynamic>));
