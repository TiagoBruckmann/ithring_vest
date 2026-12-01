final class EnvSettings {

  static const env = String.fromEnvironment("ENV", defaultValue: "WITHOUT_ENV");

  /// HTTP CONFIGURATIONS
  static const baseUrl = String.fromEnvironment("BASE_URL", defaultValue: "WITHOUT_BASE_URL");
  static const clientName = String.fromEnvironment("CLIENT_NAME", defaultValue: "WITHOUT_CLIENT_NAME");
  static const xApiKey = String.fromEnvironment("X_API_KEY", defaultValue: "WITHOUT_X_API_KEY");

  /// ONESIGNAL
  static const onesignalAppId = String.fromEnvironment("ONESIGNAL_APP_ID", defaultValue: "WITHOUT_ONESIGNAL_APP_ID");

  /// AWESOMEAPI (quotations). The key is optional: without it the API still answers, with a
  /// short cache and a lower usage limit.
  static const quoteApiUrl = String.fromEnvironment("AWESOME_API_URL", defaultValue: "https://economia.awesomeapi.com.br");
  static const quoteApiKey = String.fromEnvironment("AWESOME_API_KEY");

}
