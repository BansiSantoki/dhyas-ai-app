import 'package:flutter/material.dart';

import '../config/app_colors.dart';
import '../models/app_models.dart';
import '../widgets/app_header.dart';
import '../widgets/business_profile_card.dart';

class ChatScreen extends StatelessWidget {
  final AppSessionData session;
  final AssetSummary? summary;
  final VoidCallback onLogout;
  final VoidCallback onOpenDetails;

  const ChatScreen({
    super.key,
    required this.session,
    required this.summary,
    required this.onLogout,
    required this.onOpenDetails,
  });

  String get _userName =>
      [
        session.personName,
        session.companyName,
        session.businessName,
        session.mobileNo,
      ].firstWhere(
        (value) => value.trim().isNotEmpty,
        orElse: () => session.isGuest ? 'Guest Mode' : 'Account',
      );

  void _showNotifications(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Notifications',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 12),
              if (summary == null || summary!.notificationText.trim().isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      'You’re all caught up.',
                      style: TextStyle(color: AppColors.textMedium),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: summary!.hasNewAssets
                        ? const Color(0xFFECFDF5)
                        : AppColors.scaffoldBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderSoft),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.notifications_active_outlined,
                        color: summary!.hasNewAssets
                            ? const Color(0xFF059669)
                            : AppColors.textMedium,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          summary!.notificationText,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppTopHeader(
          centeredLogo: true,
          trailing: _NotificationButton(
            hasNotification:
                summary?.hasNewAssets == true ||
                (summary?.notificationText.isNotEmpty ?? false),
            onPressed: () => _showNotifications(context),
          ),
        ),
        _WelcomeBar(
          name: _userName,
          onLogout: onLogout,
          onOpenDetails: onOpenDetails,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
            child: BusinessProfileCard(session: session),
          ),
        ),
      ],
    );
  }
}

class _NotificationButton extends StatelessWidget {
  final bool hasNotification;
  final VoidCallback onPressed;

  const _NotificationButton({
    required this.hasNotification,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Notifications',
      onPressed: onPressed,
      icon: SizedBox(
        width: 28,
        height: 28,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Align(
              alignment: Alignment.center,
              child: Icon(
                Icons.notifications_none_rounded,
                size: 25,
                color: AppColors.textDark,
              ),
            ),
            if (hasNotification)
              Positioned(
                top: 1,
                right: 1,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE44855),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WelcomeBar extends StatelessWidget {
  final String name;
  final VoidCallback onLogout;
  final VoidCallback onOpenDetails;

  const _WelcomeBar({
    required this.name,
    required this.onLogout,
    required this.onOpenDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(0, 4, 0, 12),
      padding: const EdgeInsets.fromLTRB(26, 10, 18, 10),
      decoration: BoxDecoration(
        color: AppColors.subHeaderBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: 'Open customer details for $name',
              child: InkWell(
                onTap: onOpenDetails,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Material(
            color: AppColors.white,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onLogout,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: Image.asset(
                    'assets/images/logout.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

