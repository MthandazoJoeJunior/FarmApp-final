import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../app/theme/colors.dart';
import '../../../app/theme/spacing.dart';
import '../../../app/theme/text_styles.dart';
import '../../../core/l10n/generated/app_localizations.dart';

/// Green curved header with the region name and a search box.
/// (Was `HeaderWithSearchBox`, copied five times.)
class HeaderWithSearchBox extends StatelessWidget {
  const HeaderWithSearchBox({super.key, required this.size, required this.title});

  final Size size;
  final String title;

  @override
  Widget build(BuildContext context) {
    final shadow = AppColors.primary.withValues(alpha: 0.23);
    return Container(
      margin: const EdgeInsets.only(bottom: Spacing.md * 2.5),
      height: size.height * 0.2,
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.only(left: Spacing.md, right: Spacing.md, bottom: 36 + Spacing.md),
            height: size.height * 0.2 - 27,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(36),
                bottomRight: Radius.circular(36),
              ),
            ),
            child: Row(
              children: [
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall!
                      .copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              alignment: Alignment.center,
              margin: const EdgeInsets.symmetric(horizontal: Spacing.md),
              padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
              height: 54,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(offset: const Offset(0, 10), blurRadius: 50, color: shadow)],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      // Search is not wired up yet (it did nothing in the original app either).
                      decoration: InputDecoration(
                        hintText: AppLocalizations.of(context).searchHint,
                        hintStyle: TextStyle(color: AppColors.primary.withValues(alpha: 0.5)),
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                  SvgPicture.asset('assets/icons/search.svg'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bold heading with a soft green underline ("Recommended").
class TitleWithUnderline extends StatelessWidget {
  const TitleWithUnderline({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
      child: Row(
        children: [
          SizedBox(
            height: 24,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: Spacing.md / 4),
                  child: Text(text, style: AppTextStyles.sectionHeading),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    margin: const EdgeInsets.only(right: Spacing.md / 4),
                    height: 7,
                    color: AppColors.primary.withValues(alpha: 0.2),
                  ),
                ),
              ],
            ),
          ),
          // The original had an empty "more" button here; kept as a spacer of the same size.
          const Spacer(),
          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

/// Crop picture with a tappable caption underneath. (Was `RecomendPlantCard`.)
class RecommendedCropCard extends StatelessWidget {
  const RecommendedCropCard({super.key, required this.image, required this.title, this.onTap});

  final String image;
  final String title;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Container(
      margin: const EdgeInsets.only(left: Spacing.md, top: Spacing.md / 2, bottom: Spacing.md * 2.5),
      width: size.width * 0.4,
      child: Column(
        children: [
          Image.asset(image),
          GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(Spacing.md / 2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                ),
                boxShadow: [
                  BoxShadow(
                    offset: const Offset(0, 10),
                    blurRadius: 50,
                    color: AppColors.primary.withValues(alpha: 0.23),
                  ),
                ],
              ),
              child: Row(
                children: [
                  RichText(
                    text: TextSpan(
                      text: '$title\n'.toUpperCase(),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
