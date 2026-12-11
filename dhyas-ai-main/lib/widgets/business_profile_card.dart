import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_colors.dart';
import '../models/app_models.dart';

class BusinessProfileCard extends StatelessWidget {
  final AppSessionData session;

  const BusinessProfileCard({super.key, required this.session});

  String _value(String value) => value.trim().isEmpty ? '-' : value;

  String _valueWithDefault(String value, String defaultValue) =>
      value.trim().isEmpty ? defaultValue : value;

  String get _businessName => _value(
    session.businessName.trim().isNotEmpty
        ? session.businessName
        : session.companyName,
  );

  String get _category {
    final category = session.category.trim();
    final mcc = session.mcc.trim();
    if (category.isEmpty) return _value(mcc);
    if (mcc.isEmpty || mcc == category) return category;
    return '$category ($mcc)';
  }

  String get _contact => _value(
    session.contact.trim().isNotEmpty
        ? session.contact
        : (session.whatsappNumber.trim().isNotEmpty
              ? session.whatsappNumber
              : '9960065866'),
  );

  String get _gstin => _valueWithDefault(session.gstin, '27BSTPR3317K1Z2');

  String get _pan => _valueWithDefault(session.pan, 'BSTPR3317K');

  String get _email =>
      _valueWithDefault(session.email, 'ask.dhyas.ai@gmail.com');

  Future<void> _copyField(
    BuildContext context,
    String label,
    String value,
  ) async {
    if (value.trim().isEmpty || value == '-') return;
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$label copied: $value')));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF32245F).withValues(alpha: 0.1),
            offset: const Offset(0, 5),
            blurRadius: 18,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              gradient: const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFF5AAFE0), AppColors.primaryGradientEnd],
              ),
            ),
            child: const Row(
              children: [
                Expanded(
                  child: Text(
                    'Business Profile',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: AppColors.white,
                    ),
                  ),
                ),
                Icon(Icons.badge_outlined, size: 29, color: AppColors.white),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _ProfileInfoRow(
            icon: Icons.storefront_rounded,
            iconBackground: const Color(0xFFE5F4FC),
            iconColor: const Color(0xFF278BB8),
            label: 'Business Name',
            value: _businessName,
          ),
          const _ProfileDivider(),
          _ProfileInfoRow(
            icon: Icons.local_offer_rounded,
            iconBackground: const Color(0xFFFFECE8),
            iconColor: const Color(0xFFE8796C),
            label: 'Merchant Category Code (MCC)',
            value: _category,
          ),
          const _ProfileDivider(),
          _ProfileInfoRow(
            icon: Icons.badge_rounded,
            iconBackground: const Color(0xFFF2E8F8),
            iconColor: const Color(0xFF8A58A5),
            label: 'GSTIN',
            value: _gstin,
            onCopy: () => _copyField(context, 'GSTIN', _gstin),
          ),
          const _ProfileDivider(),
          _ProfileInfoRow(
            icon: Icons.credit_card_rounded,
            iconBackground: const Color(0xFFEEEAFE),
            iconColor: const Color(0xFF7565C8),
            label: 'PAN',
            value: _pan,
            onCopy: () => _copyField(context, 'PAN', _pan),
          ),
          const _ProfileDivider(),
          _ProfileInfoRow(
            icon: Icons.mail_rounded,
            iconBackground: const Color(0xFFFFECEB),
            iconColor: const Color(0xFFE56F6C),
            label: 'E-mail',
            value: _email,
            onCopy: () => _copyField(context, 'E-mail', _email),
            valueColor: const Color(0xFF183B59),
          ),
          const _ProfileDivider(),
          _ProfileInfoRow(
            icon: Icons.call_rounded,
            iconBackground: const Color(0xFFFFECEB),
            iconColor: const Color(0xFFE56F6C),
            label: 'Contact',
            value: _contact,
            onCopy: () => _copyField(context, 'Contact', _contact),
          ),
        ],
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String label;
  final String value;
  final Color valueColor;
  final VoidCallback? onCopy;

  const _ProfileInfoRow({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.label,
    required this.value,
    this.valueColor = AppColors.textDark,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 2),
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
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMedium,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: valueColor,
                  ),
                ),
              ],
            ),
          ),
          if (onCopy != null)
            InkWell(
              onTap: onCopy,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.copy_rounded, size: 24),
                    const SizedBox(height: 2),
                    const Text(
                      'Copy',
                      style: TextStyle(fontSize: 10, color: AppColors.textDark),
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

class _ProfileDivider extends StatelessWidget {
  const _ProfileDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1, color: AppColors.divider);
  }
}
