class AppSessionData {
  final String mobileNo;
  final String customerId;
  final String globalId;
  final String separateId;
  final String personName;
  final String companyName;
  final String businessName;
  final String category;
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
    this.customerId = '',
    this.globalId = '',
    this.separateId = '',
    this.personName = '',
    this.companyName = '',
    this.businessName = '',
    this.category = '',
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
      customerId.isNotEmpty ||
      globalId.isNotEmpty ||
      separateId.isNotEmpty ||
      personName.isNotEmpty ||
      companyName.isNotEmpty ||
      businessName.isNotEmpty ||
      category.isNotEmpty ||
      mcc.isNotEmpty ||
      gstin.isNotEmpty ||
      pan.isNotEmpty ||
      email.isNotEmpty ||
      contact.isNotEmpty ||
      whatsappNumber.isNotEmpty;

  AppSessionData copyWith({
    String? mobileNo,
    String? customerId,
    String? globalId,
    String? separateId,
    String? personName,
    String? companyName,
    String? businessName,
    String? category,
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
      customerId: customerId ?? this.customerId,
      globalId: globalId ?? this.globalId,
      separateId: separateId ?? this.separateId,
      personName: personName ?? this.personName,
      companyName: companyName ?? this.companyName,
      businessName: businessName ?? this.businessName,
      category: category ?? this.category,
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
    final Map<String, dynamic> source = json['data'] is Map<String, dynamic>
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
      mobileNo: pick([
        'mobileno',
        'mobile_no',
        'mobile',
        'phone',
        'whatsappNo',
      ], fallback.mobileNo),
      customerId: pick([
        'id',
        'customerId',
        'customer_id',
      ], fallback.customerId),
      globalId: pick(['globalId', 'global_id'], fallback.globalId),
      separateId: pick(['separateId', 'separate_id'], fallback.separateId),
      personName: pick(['personName', 'person_name'], fallback.personName),
      companyName: pick([
        'cname',
        'company_name',
        'companyName',
      ], fallback.companyName),
      businessName: pick([
        'business_name',
        'businessName',
        'bname',
      ], fallback.businessName),
      category: pick(['category'], fallback.category),
      mcc: pick(['mcc', 'category', 'mcc_code'], fallback.mcc),
      gstin: pick(['gstin', 'gst', 'gst_no'], fallback.gstin),
      pan: pick(['pan', 'pan_no'], fallback.pan),
      email: pick(['email', 'e_mail'], fallback.email),
      contact: pick(['contact', 'phone_no', 'contact_no'], fallback.contact),
      whatsappNumber: pick([
        'whatsapp',
        'whatsapp_no',
        'whatsappNumber',
        'mobileno',
      ], fallback.whatsappNumber),
      packageStatus: pick([
        'package_status',
        'status_text',
        'package',
      ], fallback.packageStatus),
      startDate: pick(['start_date', 'startDate'], fallback.startDate),
      endDate: pick(['end_date', 'endDate', 'expiry_date'], fallback.endDate),
      address: pick(['address'], fallback.address),
      website: pick(['website'], fallback.website),
      isGuest: source['is_guest'] == true ? true : fallback.isGuest,
    );
  }

  Map<String, dynamic> toJson() => {
    'mobileno': mobileNo,
    'customerId': customerId,
    'globalId': globalId,
    'separateId': separateId,
    'personName': personName,
    'cname': companyName,
    'business_name': businessName,
    'category': category,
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

class AssetSummary {
  final String batchDate;
  final int todayCount;
  final int totalAssets;
  final bool hasNewAssets;
  final String notificationText;
  final String? lastUpdatedAt;

  const AssetSummary({
    this.batchDate = '',
    this.todayCount = 0,
    this.totalAssets = 0,
    this.hasNewAssets = false,
    this.notificationText = '',
    this.lastUpdatedAt,
  });

  factory AssetSummary.fromJson(Map<String, dynamic> json) {
    return AssetSummary(
      batchDate: _stringValue(json['batchDate']),
      todayCount: _intValue(json['todayCount']),
      totalAssets: _intValue(json['totalAssets']),
      hasNewAssets: json['hasNewAssets'] == true,
      notificationText: _stringValue(json['notificationText']),
      lastUpdatedAt: _nullableString(json['lastUpdatedAt']),
    );
  }
}

class CustomerAsset {
  final String id;
  final String clientId;
  final String jobId;
  final String mediaType;
  final String category;
  final String batchDate;
  final String sourceFilename;
  final String outputFilename;
  final String assetUrl;
  final String previewUrl;
  final String downloadUrl;
  final int width;
  final int height;
  final int fileSize;
  final String createdAt;

  const CustomerAsset({
    required this.id,
    required this.clientId,
    required this.jobId,
    required this.mediaType,
    required this.category,
    required this.batchDate,
    required this.sourceFilename,
    required this.outputFilename,
    required this.assetUrl,
    required this.previewUrl,
    required this.downloadUrl,
    required this.width,
    required this.height,
    required this.fileSize,
    required this.createdAt,
  });

  factory CustomerAsset.fromJson(Map<String, dynamic> json) {
    return CustomerAsset(
      id: _stringValue(json['id']),
      clientId: _stringValue(json['clientId']),
      jobId: _stringValue(json['jobId']),
      mediaType: _stringValue(json['mediaType'], fallback: 'post'),
      category: _stringValue(json['category']),
      batchDate: _stringValue(json['batchDate']),
      sourceFilename: _stringValue(json['sourceFilename']),
      outputFilename: _stringValue(json['outputFilename']),
      assetUrl: _stringValue(json['assetUrl']),
      previewUrl: _stringValue(
        json['previewUrl'],
        fallback: _stringValue(json['assetUrl']),
      ),
      downloadUrl: _stringValue(json['downloadUrl']),
      width: _intValue(json['width']),
      height: _intValue(json['height']),
      fileSize: _intValue(json['fileSize']),
      createdAt: _stringValue(json['createdAt']),
    );
  }
}

class StoryItem {
  final String id;
  final String option;
  final String mediaUrl;
  final String storyText;
  final String createdAt;

  const StoryItem({
    required this.id,
    required this.option,
    required this.mediaUrl,
    required this.storyText,
    required this.createdAt,
  });

  factory StoryItem.fromJson(Map<String, dynamic> json) {
    return StoryItem(
      id: _stringValue(json['id'] ?? json['_id']),
      option: _stringValue(json['option'], fallback: 'All'),
      mediaUrl: _stringValue(json['mediaUrl']),
      storyText: _stringValue(json['storyText']),
      createdAt: _stringValue(json['createdAt']),
    );
  }
}

class CustomerProfile {
  final String id;
  final String globalId;
  final String separateId;
  final String category;
  final String companyName;
  final String businessName;
  final String personName;
  final String gstin;
  final String pan;
  final String whatsappNo;
  final String contact;
  final String email;
  final String address;
  final String website;
  final String packageStatus;
  final String startDate;
  final String endDate;
  final String postFrameUrl;
  final String? reelFrameUrl;
  final int assetCount;

  const CustomerProfile({
    required this.id,
    required this.globalId,
    required this.separateId,
    required this.category,
    required this.companyName,
    required this.businessName,
    required this.personName,
    required this.gstin,
    required this.pan,
    required this.whatsappNo,
    required this.contact,
    required this.email,
    required this.address,
    required this.website,
    required this.packageStatus,
    required this.startDate,
    required this.endDate,
    required this.postFrameUrl,
    required this.reelFrameUrl,
    required this.assetCount,
  });

  factory CustomerProfile.fromJson(Map<String, dynamic> json) {
    return CustomerProfile(
      id: _stringValue(json['id']),
      globalId: _stringValue(json['globalId']),
      separateId: _stringValue(json['separateId']),
      category: _stringValue(json['category']),
      companyName: _stringValue(json['companyName']),
      businessName: _stringValue(json['businessName']),
      personName: _stringValue(json['personName']),
      gstin: _stringValue(json['gstin'] ?? json['gst']),
      pan: _stringValue(json['pan']),
      whatsappNo: _stringValue(json['whatsappNo']),
      contact: _stringValue(json['contact'] ?? json['contactNo']),
      email: _stringValue(json['email']),
      address: _stringValue(json['address']),
      website: _stringValue(json['website']),
      packageStatus: _stringValue(json['packageStatus']),
      startDate: _stringValue(json['startDate']),
      endDate: _stringValue(json['endDate']),
      postFrameUrl: _stringValue(json['postFrameUrl']),
      reelFrameUrl: _nullableString(json['reelFrameUrl']),
      assetCount: _intValue(json['assetCount']),
    );
  }

  AppSessionData toSessionData({
    required String identifier,
    AppSessionData fallback = const AppSessionData(),
  }) {
    return fallback.copyWith(
      mobileNo: identifier,
      customerId: id,
      globalId: globalId,
      separateId: separateId,
      personName: personName,
      companyName: companyName,
      businessName: businessName,
      category: category,
      gstin: gstin,
      pan: pan,
      whatsappNumber: whatsappNo,
      contact: contact.isNotEmpty ? contact : whatsappNo,
      email: email,
      address: address,
      website: website,
      packageStatus: packageStatus,
      startDate: startDate,
      endDate: endDate,
      isGuest: false,
    );
  }
}

class CustomerDashboardResponse {
  final CustomerProfile customer;
  final AssetSummary summary;
  final String downloadAllZipUrl;
  final List<CustomerAsset> assets;
  final List<StoryItem> stories;

  const CustomerDashboardResponse({
    required this.customer,
    required this.summary,
    required this.downloadAllZipUrl,
    required this.assets,
    required this.stories,
  });

  factory CustomerDashboardResponse.fromJson(Map<String, dynamic> json) {
    final customerJson = _mapValue(json['customer']);
    if (customerJson == null || _stringValue(customerJson['id']).isEmpty) {
      throw const FormatException(
        'Customer response is missing a customer id.',
      );
    }
    return CustomerDashboardResponse(
      customer: CustomerProfile.fromJson(customerJson),
      summary: AssetSummary.fromJson(_mapValue(json['summary']) ?? const {}),
      downloadAllZipUrl: _stringValue(json['downloadAllZipUrl']),
      assets: _listValue(json['assets'])
          .map((item) => CustomerAsset.fromJson(item))
          .toList(growable: false),
      stories: _listValue(json['stories'])
          .map((item) => StoryItem.fromJson(item))
          .toList(growable: false),
    );
  }
}

Map<String, dynamic>? _mapValue(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  return null;
}

List<Map<String, dynamic>> _listValue(dynamic value) {
  if (value is! List) return const [];
  return value.whereType<Map<String, dynamic>>().toList(growable: false);
}

String _stringValue(dynamic value, {String fallback = ''}) {
  if (value == null) return fallback;
  final result = value.toString().trim();
  return result.isEmpty ? fallback : result;
}

String? _nullableString(dynamic value) {
  final result = _stringValue(value);
  return result.isEmpty ? null : result;
}

int _intValue(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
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
