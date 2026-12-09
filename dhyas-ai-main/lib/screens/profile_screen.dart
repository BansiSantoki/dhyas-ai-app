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
    if (value.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$label copied: $value')));
  }

  String _firstValue(Iterable<String> values, {String fallback = '-'}) => values
      .firstWhere((value) => value.trim().isNotEmpty, orElse: () => fallback);

  String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value.isEmpty ? '-' : value;
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final welcomeName = _firstValue([
      session.personName,
      session.companyName,
      session.businessName,
      session.mobileNo,
    ], fallback: session.isGuest ? 'Guest Mode' : 'Account');
    final companyName = _firstValue([
      session.companyName,
      session.businessName,
    ]);
    final whatsappNumber = _firstValue([
      session.whatsappNumber,
      session.contact,
    ]);
    final category = _firstValue([session.category, session.mcc]);

    return Column(
      children: [
        AppTopHeader(
          centeredLogo: true,
          trailing: PopupMenuButton<String>(
            tooltip: 'More options',
            icon: const Icon(
              Icons.more_vert_rounded,
              color: AppColors.textDark,
            ),
            onSelected: (value) {
              if (value == 'logout') onLogout();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'logout', child: Text('Log out')),
            ],
          ),
        ),
        _ProfileWelcomeBar(name: welcomeName, onLogout: onLogout),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 22),
            child: Column(
              children: [
                const _SectionHeading(title: 'Details  👤'),
                _ProfileCard(
                  children: [
                    _ProfileDataRow(
                      icon: Icons.storefront_rounded,
                      iconColor: const Color(0xFF6956D8),
                      iconBackground: const Color(0xFFF0EDFF),
                      label: 'Company Name',
                      value: companyName,
                      secondaryValue: session.personName.isEmpty
                          ? null
                          : session.personName,
                    ),
                    const _ProfileDivider(),
                    _ProfileDataRow(
                      icon: Icons.phone_in_talk_rounded,
                      iconColor: const Color(0xFF20A45A),
                      iconBackground: const Color(0xFFE7F8EE),
                      label: 'Whatsapp no.:',
                      value: whatsappNumber,
                      trailing: _ContactButton(
                        enabled: whatsappNumber != '-',
                        onPressed: whatsappNumber == '-'
                            ? null
                            : () => _copyField(
                                context,
                                'WhatsApp no.',
                                whatsappNumber,
                              ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 17),
                const _SectionHeading(title: 'Package  📅'),
                _ProfileCard(
                  children: [
                    _ProfileDataRow(
                      icon: Icons.calendar_month_rounded,
                      iconColor: const Color(0xFF4F86D9),
                      iconBackground: const Color(0xFFEAF2FF),
                      label: 'Start Date:',
                      value: _formatDate(session.startDate),
                      trailing: _PackageStatusBadge(
                        status: session.packageStatus,
                      ),
                    ),
                    const _ProfileDivider(),
                    _ProfileDataRow(
                      icon: Icons.event_busy_rounded,
                      iconColor: const Color(0xFFE16D74),
                      iconBackground: const Color(0xFFFFEEEE),
                      label: 'End Date:',
                      value: _formatDate(session.endDate),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _AdditionalDetails(
                  category: category,
                  businessName: session.businessName,
                  gstin: session.gstin,
                  pan: session.pan,
                  email: session.email,
                  contact: session.contact,
                  onCopy: (label, value) => _copyField(context, label, value),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileWelcomeBar extends StatelessWidget {
  final String name;
  final VoidCallback onLogout;

  const _ProfileWelcomeBar({required this.name, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 4, 14, 12),
      padding: const EdgeInsets.fromLTRB(17, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.subHeaderBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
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
          Material(
            color: AppColors.white,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onLogout,
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  Icons.power_settings_new_rounded,
                  size: 22,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String title;

  const _SectionHeading({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.white,
          border: Border.all(color: AppColors.borderSoft),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  final List<Widget> children;

  const _ProfileCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSoft),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF32245F).withValues(alpha: 0.07),
            offset: const Offset(0, 4),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _ProfileDataRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String label;
  final String value;
  final String? secondaryValue;
  final Widget? trailing;

  const _ProfileDataRow({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.label,
    required this.value,
    this.secondaryValue,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 24, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMedium,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                if (secondaryValue != null &&
                    secondaryValue!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    secondaryValue!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textLight,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

class _ProfileDivider extends StatelessWidget {
  const _ProfileDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(
      height: 1,
      thickness: 1,
      color: AppColors.profileDivider,
    );
  }
}

class _ContactButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback? onPressed;

  const _ContactButton({required this.enabled, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: enabled ? AppColors.primary : AppColors.dotInactive,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
    );
  }
}

class _PackageStatusBadge extends StatelessWidget {
  final String status;

  const _PackageStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final isActive = status.toLowerCase().contains('active');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isActive ? AppColors.activeBadgeBg : AppColors.scaffoldBg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.isEmpty ? '-' : status,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: isActive ? AppColors.activeText : AppColors.textMedium,
        ),
      ),
    );
  }
}

class _AdditionalDetails extends StatelessWidget {
  final String category;
  final String businessName;
  final String gstin;
  final String pan;
  final String email;
  final String contact;
  final void Function(String label, String value) onCopy;

  const _AdditionalDetails({
    required this.category,
    required this.businessName,
    required this.gstin,
    required this.pan,
    required this.email,
    required this.contact,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSoft),
      ),
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 15),
            childrenPadding: const EdgeInsets.fromLTRB(15, 0, 15, 12),
            leading: const Icon(
              Icons.business_outlined,
              color: AppColors.primary,
            ),
            title: const Text(
              'Additional business details',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textDark,
              ),
            ),
            subtitle: category.isEmpty
                ? null
                : Text(
                    category,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textMedium,
                    ),
                  ),
            children: [
              if (businessName.isNotEmpty)
                _AdditionalInfoRow(label: 'Business Name', value: businessName),
              if (category.isNotEmpty)
                _AdditionalInfoRow(label: 'Customer Category', value: category),
              if (gstin.isNotEmpty)
                _AdditionalInfoRow(
                  label: 'GSTIN',
                  value: gstin,
                  onCopy: () => onCopy('GSTIN', gstin),
                ),
              if (pan.isNotEmpty)
                _AdditionalInfoRow(
                  label: 'PAN',
                  value: pan,
                  onCopy: () => onCopy('PAN', pan),
                ),
              if (email.isNotEmpty)
                _AdditionalInfoRow(
                  label: 'E-mail',
                  value: email,
                  onCopy: () => onCopy('E-mail', email),
                ),
              if (contact.isNotEmpty)
                _AdditionalInfoRow(
                  label: 'Contact',
                  value: contact,
                  onCopy: () => onCopy('Contact', contact),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdditionalInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onCopy;

  const _AdditionalInfoRow({
    required this.label,
    required this.value,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMedium,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
          if (onCopy != null)
            IconButton(
              tooltip: 'Copy $label',
              onPressed: onCopy,
              icon: const Icon(
                Icons.copy_rounded,
                size: 18,
                color: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }
}
