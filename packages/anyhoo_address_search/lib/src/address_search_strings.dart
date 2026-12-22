/// The words [AddressSearchSheet] shows. Pass translated ones from the app; the defaults are English.
class AddressSearchStrings {
  const AddressSearchStrings({
    this.title = 'Search address',
    this.hint = 'Enter a place or address',
    this.button = 'Search',
    this.prompt = 'Enter an address and tap Search.',
    this.noResults = 'No matching addresses. Try a fuller address.',
    this.error = 'Could not search addresses. Try again.',
    this.quotaUser = "You have reached today's address search limit.",
    this.quotaGlobal =
        'Address search is temporarily unavailable. Try again tomorrow.',
    this.signInRequired = 'Sign in to search addresses.',
    this.notConfigured = 'Address search is not set up for this build.',
  });

  final String title;
  final String hint;
  final String button;
  final String prompt;
  final String noResults;
  final String error;
  final String quotaUser;
  final String quotaGlobal;
  final String signInRequired;
  final String notConfigured;
}
