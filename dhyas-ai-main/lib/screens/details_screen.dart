import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_colors.dart';
import '../models/app_models.dart';
import '../widgets/app_header.dart';

class DetailsScreen extends StatelessWidget {
  final AppSessionData session;
  final VoidCallback onLogout;
  final Future<void> Function() onVerifyNumber;

  const DetailsScreen({
    super.key,
    required this.session,
    required this.onLogout,
    required this.onVerifyNumber,
  });

  Future<void> _copyWhatsApp(BuildContext context) async {
    if (session.whatsappNumber.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: session.whatsappNumber));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('WhatsApp number copied: ${session.whatsappNumber}'),
        ),
      );
  }

  String _val(String value) => value.isNotEmpty ? value : '-';

  @override
  Widget build(BuildContext context) {
    final headerTitle = session.companyName.isNotEmpty
        ? session.companyName
        : (session.mobileNo.isNotEmpty ? session.mobileNo : '-');

    return Column(
      children: [
        AppTopHeader(
          trailing: PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'verify') {
                onVerifyNumber();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'verify',
                child: Text('Refresh Customer Data'),
              ),
            ],
            child: const Padding(
              padding: EdgeInsets.only(right: 5),
              child: Text(
                '⋮',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMedium,
                ),
              ),
            ),
          ),
        ),
        AppSubHeader(
          subtitle: 'Welcome to',
          title: headerTitle,
          onLogout: onLogout,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 25),
            child: Column(
              children: [
                const SizedBox(height: 25),

                // ================= DETAILS SECTION =================
                _FloatingSectionCard(
                  badgeText: 'Details',
                  badgeEmoji: '👤',
                  child: Column(
                    children: [
                      // Company Name
                      Row(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5EAFE),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              '🏪',
                              style: TextStyle(fontSize: 27),
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'COMPANY NAME',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.8,
                                    color: AppColors.textLight,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _val(session.companyName),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                if (session.personName.isNotEmpty)
                                  Text(
                                    session.personName,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMedium,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.divider,
                        ),
                      ),

                      // WhatsApp Number
                      Row(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE5F9ED),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              '📞',
                              style: TextStyle(
                                fontSize: 25,
                                color: Color(0xFF20B866),
                              ),
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'WHATSAPP NUMBER',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.5,
                                    color: AppColors.textLight,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _val(session.whatsappNumber),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (session.whatsappNumber.isNotEmpty)
                            Material(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => _copyWhatsApp(context),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 11,
                                  ),
                                  child: Text(
                                    'Contact',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                // ================= PACKAGE SECTION =================
                _FloatingSectionCard(
                  badgeText: 'Package',
                  badgeEmoji: '🗓',
                  child: Stack(
                    children: [
                      if (session.packageStatus.isNotEmpty)
                        Positioned(
                          top: 0,
                          right: 5,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.activeBadgeBg,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '●',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: AppColors.activeDot,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  session.packageStatus,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.activeText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Column(
                        children: [
                          // Start Date
                          Row(
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEAF1FF),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text('🗓', style: TextStyle(fontSize: 19)),
                                    Text(
                                      'START',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF5277D9),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Start Date',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textLight,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _val(session.startDate),
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Divider(
                              height: 1,
                              thickness: 1,
                              color: AppColors.divider,
                            ),
                          ),

                          // End Date
                          Row(
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF0E9),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text('🗓', style: TextStyle(fontSize: 19)),
                                    Text(
                                      'EXPIRY',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFEB7557),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'End Date',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textLight,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      _val(session.endDate),
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FloatingSectionCard extends StatelessWidget {
  final String badgeText;
  final String badgeEmoji;
  final Widget child;

  const _FloatingSectionCard({
    required this.badgeText,
    required this.badgeEmoji,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 30),
          padding: const EdgeInsets.fromLTRB(20, 42, 20, 22),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.08),
                offset: const Offset(0, 3),
                blurRadius: 12,
              ),
            ],
          ),
          child: child,
        ),
        Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: AppColors.borderSoft, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                badgeText,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(width: 10),
              Text(badgeEmoji, style: const TextStyle(fontSize: 18)),
            ],
          ),
        ),
      ],
    );
  }
}
