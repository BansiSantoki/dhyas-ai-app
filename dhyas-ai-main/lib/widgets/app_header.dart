import 'package:flutter/material.dart';

import '../config/app_colors.dart';

class AppTopHeader extends StatelessWidget {
  final Widget? trailing;
  final bool centeredLogo;

  const AppTopHeader({super.key, this.trailing, this.centeredLogo = false});

  @override
  Widget build(BuildContext context) {
    if (centeredLogo) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: SizedBox(
          height: 58,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Image.asset(
                'assets/images/mainlogo.png',
                width: 150,
                height: 54,
                fit: BoxFit.contain,
              ),
              if (trailing != null)
                Align(alignment: Alignment.centerRight, child: trailing),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Image.asset(
              'assets/images/mainlogo.png',
              width: 150,
              height: 60,
              fit: BoxFit.contain,
            ),
          ),
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}

class AppSubHeader extends StatelessWidget {
  final String subtitle;
  final String title;
  final VoidCallback onLogout;
  final bool roundedCard;
  final bool uppercaseSubtitle;

  const AppSubHeader({
    super.key,
    required this.subtitle,
    required this.title,
    required this.onLogout,
    this.roundedCard = false,
    this.uppercaseSubtitle = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: roundedCard
          ? const EdgeInsets.fromLTRB(15, 5, 15, 15)
          : const EdgeInsets.fromLTRB(0, 5, 0, 15),
      padding: roundedCard
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 13)
          : const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.subHeaderBg,
        borderRadius: roundedCard
            ? BorderRadius.circular(15)
            : BorderRadius.zero,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: uppercaseSubtitle ? 10 : 11,
                    fontWeight: uppercaseSubtitle
                        ? FontWeight.w500
                        : FontWeight.w400,
                    color: AppColors.textLight,
                    letterSpacing: uppercaseSubtitle ? 1.2 : 0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: roundedCard ? 16 : 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onLogout,
              child: Container(
                width: 38,
                height: 38,
                padding: const EdgeInsets.all(7),
                child: Image.asset(
                  'assets/images/logout.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
