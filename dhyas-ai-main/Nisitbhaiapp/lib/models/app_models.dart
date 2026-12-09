class AppSessionData {
  final String mobileNo;
  final String companyName;
  final String businessName;
  final String mcc;
  final String gstin;
  final String pan;
  final String email;
  final String contact;
  final String whatsappNumber;
  final String packageStatus;
  final String startDate;
  final String endDate;
  final String address;
  final String website;
  final bool isGuest;

  const AppSessionData({
    this.mobileNo = '',
    this.companyName = '',
    this.businessName = '',
    this.mcc = '',
    this.gstin = '',
    this.pan = '',
    this.email = '',
    this.contact = '',
    this.whatsappNumber = '',
    this.packageStatus = '',
    this.startDate = '',
    this.endDate = '',
    this.address = '',
    this.website = '',
    this.isGuest = false,
  });

  bool get hasAnyProfileData =>
      companyName.isNotEmpty ||
      businessName.isNotEmpty ||
      mcc.isNotEmpty ||
      gstin.isNotEmpty ||
      pan.isNotEmpty ||
      email.isNotEmpty ||
      contact.isNotEmpty ||
      whatsappNumber.isNotEmpty;

  AppSessionData copyWith({
    String? mobileNo,
    String? companyName,
    String? businessName,
    String? mcc,
    String? gstin,
    String? pan,
    String? email,
    String? contact,
    String? whatsappNumber,
    String? packageStatus,
    String? startDate,
    String? endDate,
    String? address,
    String? website,
    bool? isGuest,
  }) {
    return AppSessionData(
      mobileNo: mobileNo ?? this.mobileNo,
      companyName: companyName ?? this.companyName,
      businessName: businessName ?? this.businessName,
      mcc: mcc ?? this.mcc,
      gstin: gstin ?? this.gstin,
      pan: pan ?? this.pan,
      email: email ?? this.email,
      contact: contact ?? this.contact,
      whatsappNumber: whatsappNumber ?? this.whatsappNumber,
      packageStatus: packageStatus ?? this.packageStatus,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      address: address ?? this.address,
      website: website ?? this.website,
      isGuest: isGuest ?? this.isGuest,
    );
  }

  factory AppSessionData.fromJson(
    Map<String, dynamic> json, {
    AppSessionData fallback = const AppSessionData(),
  }) {
    final Map<String, dynamic> source =
        json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : (json['user'] is Map<String, dynamic>
                ? json['user'] as Map<String, dynamic>
                : json);

    String pick(List<String> keys, String defaultVal) {
      for (final key in keys) {
        final value = source[key];
        if (value != null && value.toString().trim().isNotEmpty) {
          return value.toString().trim();
        }
      }
      return defaultVal;
    }

    return AppSessionData(
      mobileNo: pick(
        ['mobileno', 'mobile_no', 'mobile', 'phone'],
        fallback.mobileNo,
      ),
      companyName: pick(
        ['cname', 'company_name', 'companyName'],
        fallback.companyName,
      ),
      businessName: pick(
        ['business_name', 'businessName', 'bname'],
        fallback.businessName,
      ),
      mcc: pick(['mcc', 'category', 'mcc_code'], fallback.mcc),
      gstin: pick(['gstin', 'gst', 'gst_no'], fallback.gstin),
      pan: pick(['pan', 'pan_no'], fallback.pan),
      email: pick(['email', 'e_mail'], fallback.email),
      contact: pick(['contact', 'phone_no', 'contact_no'], fallback.contact),
      whatsappNumber: pick(
        ['whatsapp', 'whatsapp_no', 'whatsappNumber', 'mobileno'],
        fallback.whatsappNumber,
      ),
      packageStatus: pick(
        ['package_status', 'status_text', 'package'],
        fallback.packageStatus,
      ),
      startDate: pick(['start_date', 'startDate'], fallback.startDate),
      endDate: pick(
        ['end_date', 'endDate', 'expiry_date'],
        fallback.endDate,
      ),
      address: pick(['address'], fallback.address),
      website: pick(['website'], fallback.website),
      isGuest: source['is_guest'] == true ? true : fallback.isGuest,
    );
  }

  Map<String, dynamic> toJson() => {
        'mobileno': mobileNo,
        'cname': companyName,
        'business_name': businessName,
        'mcc': mcc,
        'gstin': gstin,
        'pan': pan,
        'email': email,
        'contact': contact,
        'whatsapp': whatsappNumber,
        'package_status': packageStatus,
        'start_date': startDate,
        'end_date': endDate,
        'address': address,
        'website': website,
        'is_guest': isGuest,
      };
}

class PosterItem {
  final String dateLabel;
  final String line1Red;
  final String line2Dark;
  final String line3Dark;
  final String line4Red;
  final String postPath;
  final String filename;
  final String? imageUrl;

  const PosterItem({
    required this.dateLabel,
    required this.line1Red,
    required this.line2Dark,
    required this.line3Dark,
    required this.line4Red,
    required this.postPath,
    required this.filename,
    this.imageUrl,
  });

  factory PosterItem.fromJson(Map<String, dynamic> json) {
    String str(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v != null && v.toString().trim().isNotEmpty) {
          return v.toString().trim();
        }
      }
      return '';
    }

    final img = str(['image_url', 'imageUrl', 'url', 'poster_url', 'image']);
    return PosterItem(
      dateLabel: str(['date', 'post_date', 'dateLabel']),
      line1Red: str(['line1', 'title', 'quote', 'heading']),
      line2Dark: str(['line2', 'subtitle', 'description']),
      line3Dark: str(['line3']),
      line4Red: str(['line4']),
      postPath: str(['postpath', 'post_path', 'path']),
      filename: str(['filename', 'file_name', 'postname']),
      imageUrl: img.isEmpty ? null : img,
    );
  }
}

class ApiResult<T> {
  final bool success;
  final int? statusCode;
  final String message;
  final bool isEmptyBody;
  final T? data;

  const ApiResult({
    required this.success,
    this.statusCode,
    required this.message,
    this.isEmptyBody = false,
    this.data,
  });
}
