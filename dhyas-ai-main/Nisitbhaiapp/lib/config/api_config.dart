class ApiConfig {
  ApiConfig._();

  static const String baseUrl = 'http://nishitkansagara.com';

  // Endpoints from DhyasAI_API_postman_collection.json
  static const String loginUrl = '$baseUrl/dhyas/api/festiviya-api.php';
  static const String verifyNumberUrl = '$baseUrl/dhyas/api/festiviya-api.php';

  // Placeholder endpoints from Postman collection (update when backend paths are finalized)
static const String postsUrl = '$baseUrl/';
static const String singlePostDownloadBaseUrl = '$baseUrl/';
static const String downloadAllPostsBaseUrl = '$baseUrl/';

  static const String appId = 'com.bmac.dhyans.ai';
  static const Duration timeout = Duration(seconds: 12);

  // Set to false once Firebase Blaze SMS or a real SMS OTP API is connected.
  static const bool otpTestMode = true;

  // Static Play Store review credentials (Google Play Console -> App access).
  static const String playStoreTestMobile = '9999999999';
  static const String playStoreTestOtp = '123456';

  static bool isPlayStoreTestMobile(String mobileNo) =>
      mobileNo.trim() == playStoreTestMobile;
}
