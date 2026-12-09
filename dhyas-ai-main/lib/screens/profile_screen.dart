import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_colors.dart';
import '../models/app_models.dart';
import '../widgets/app_header.dart';

class ProfileScreen extends StatelessWidget {
  final AppSessionData session;
  final VoidCallback onLogout;

  const ProfileScreen({
    super.key,
    required this.session,
    required this.onLogout,
  });

  Future<void> _copyField(
    BuildContext context,
    String label,
    String value,
  ) async {
    if (value.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$label copied: $value')));
  }

  String _val(String value) => value.isNotEmpty ? value : '-';

  @override
  Widget build(BuildContext context) {
    final accountTitle = session.companyName.isNotEmpty
        ? session.companyName
        : (session.mobileNo.isNotEmpty ? session.mobileNo : '-');

    return Column(
      children: [
        const AppTopHeader(),
        AppSubHeader(
          subtitle: 'BUSINESS ACCOUNT',
          title: accountTitle,
          onLogout: onLogout,
          roundedCard: true,
          uppercaseSubtitle: true,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(15, 0, 15, 12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.07),
                    offset: const Offset(0, 4),
                    blurRadius: 14,
                  ),
                ],
              ),
              child: Column(
                children: [
                  // CARD HEADER
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primary,
                          AppColors.profileGradientEnd,
                        ],
                      ),
                    ),
                    child: const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Business Profile',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: AppColors.white,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Your registered business details',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFFEEEAFE),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 15),

                  _ProfileRow(
                    iconBg: const Color(0xFFEFEDFA),
                    emoji: '🏪',
                    label: 'Business Name',
                    value: _val(session.businessName),
                    valueFontSize: 16,
                  ),
                  _divider(),
                  _ProfileRow(
                    iconBg: const Color(0xFFFFF1E8),
                    emoji: '🏷️',
                    label: 'Customer Category',
                    value: _val(
                      session.category.isNotEmpty
                          ? session.category
                          : session.mcc,
                    ),
                    valueFontSize: 14,
                  ),
                  _divider(),
                  _ProfileRow(
                    iconBg: const Color(0xFFF1EAFF),
                    emoji: '🆔',
                    label: 'GSTIN',
                    value: _val(session.gstin),
                    valueFontSize: 15,
                    onCopy: session.gstin.isNotEmpty
                        ? () => _copyField(context, 'GSTIN', session.gstin)
                        : null,
                  ),
                  _divider(),
                  _ProfileRow(
                    iconBg: const Color(0xFFE9EDFF),
                    emoji: '💳',
                    label: 'PAN',
                    value: _val(session.pan),
                    valueFontSize: 15,
                    onCopy: session.pan.isNotEmpty
                        ? () => _copyField(context, 'PAN', session.pan)
                        : null,
                  ),
                  _divider(),
                  _ProfileRow(
                    iconBg: const Color(0xFFFFF0F1),
                    emoji: '✉️',
                    label: 'E-mail',
                    value: _val(session.email),
                    valueFontSize: 13,
                    onCopy: session.email.isNotEmpty
                        ? () => _copyField(context, 'E-mail', session.email)
                        : null,
                  ),
                  _divider(),
                  _ProfileRow(
                    iconBg: const Color(0xFFE9F7F0),
                    emoji: '📞',
                    label: 'Contact',
                    value: _val(session.contact),
                    valueFontSize: 15,
                    onCopy: session.contact.isNotEmpty
                        ? () => _copyField(context, 'Contact', session.contact)
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _divider() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Divider(height: 1, thickness: 1, color: AppColors.profileDivider),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final Color iconBg;
  final String emoji;
  final String label;
  final String value;
  final double valueFontSize;
  final VoidCallback? onCopy;

  const _ProfileRow({
    required this.iconBg,
    required this.emoji,
    required this.label,
    required this.value,
    required this.valueFontSize,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(13),
            ),
            alignment: Alignment.center,
            child: Text(emoji, style: const TextStyle(fontSize: 21)),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textLight,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: valueFontSize,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          if (onCopy != null)
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onCopy,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/copy.png',
                      height: 26,
                      width: 24,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 1),
                    const Text(
                      'Copy',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
