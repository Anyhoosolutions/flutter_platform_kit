/// Every string the profile page shows. Apps build it from their own translations; all fields are required so a
/// string added here fails to compile in apps until it is mapped.
class ProfileStrings {
  const ProfileStrings({
    required this.header,
    required this.nameNotSet,
    required this.editName,
    required this.editNameTitle,
    required this.editNameHint,
    required this.privateRelay,
    required this.notVerified,
    required this.sendVerification,
    required this.signInMethods,
    required this.changePassword,
    required this.currentPassword,
    required this.newPassword,
    required this.logout,
    required this.deleteAccount,
    required this.deleteAccountTitle,
    required this.deleteAccountBody,
    required this.deleteAccountConfirm,
    required this.cancel,
    required this.save,
    required this.guest,
    required this.noEmail,
    required this.verified,
    required this.providerEmail,
    required this.providerGoogle,
    required this.providerApple,
    required this.providerPhone,
    required this.providerUnknown,
    required this.nameSaved,
    required this.verificationSent,
    required this.passwordChanged,
    required this.wrongPassword,
    required this.weakPassword,
    required this.recentLoginRequired,
    required this.genericError,
    required this.formatList,
  });

  final String header;
  final String nameNotSet;
  final String editName;
  final String editNameTitle;
  final String editNameHint;
  final String privateRelay;
  final String notVerified;
  final String sendVerification;
  final String signInMethods;
  final String changePassword;
  final String currentPassword;
  final String newPassword;
  final String logout;
  final String deleteAccount;
  final String deleteAccountTitle;
  final String deleteAccountBody;
  final String deleteAccountConfirm;
  final String cancel;
  final String save;
  final String guest;
  final String noEmail;
  final String verified;
  final String providerEmail;
  final String providerGoogle;
  final String providerApple;
  final String providerPhone;
  final String providerUnknown;
  final String nameSaved;
  final String verificationSent;
  final String passwordChanged;
  final String wrongPassword;
  final String weakPassword;
  final String recentLoginRequired;
  final String genericError;

  /// Joins labels into one text, for example "Email, Google" in the app's language.
  final String Function(Iterable<String> labels) formatList;

  String providerLabel(String providerId) => switch (providerId) {
    'password' => providerEmail,
    'google.com' => providerGoogle,
    'apple.com' => providerApple,
    'phone' => providerPhone,
    _ => providerUnknown,
  };
}
