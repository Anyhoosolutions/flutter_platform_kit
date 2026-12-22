import 'package:receive_sharing_intent/receive_sharing_intent.dart';

/// The JSON body sent to the save function: the link and any text that came with it.
class SharedContentRequest {
  const SharedContentRequest({this.url, this.rawText});

  final String? url;
  final String? rawText;

  Map<String, String> toJson() {
    return {
      'url': ?url,
      'rawText': ?rawText,
    };
  }
}

final _urlPattern = RegExp(r'https?://\S+');

/// Pulls the first link out of a share. Remaining text is sent as [SharedContentRequest.rawText].
///
/// Returns null when the share has no text at all, for example a bare image.
SharedContentRequest? sharedContentFrom(SharedMediaFile file) {
  final text = [
    file.path,
    if (file.message != null && file.message!.isNotEmpty) file.message!,
  ].join('\n').trim();
  if (text.isEmpty) {
    return null;
  }

  final match = _urlPattern.firstMatch(text);
  if (match == null) {
    return SharedContentRequest(rawText: text);
  }

  final url = match.group(0)!.replaceFirst(RegExp(r'[)\].,>]+$'), '');
  final rawText = [
    text.substring(0, match.start).trim(),
    text.substring(match.end).trim(),
  ].where((part) => part.isNotEmpty).join('\n');

  return SharedContentRequest(
    url: url,
    rawText: rawText.isEmpty ? null : rawText,
  );
}
