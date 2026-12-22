import 'package:receive_sharing_intent/receive_sharing_intent.dart';

/// The JSON body sent to the save function: the link and any text that came with it.
class SharedContentRequest {
  const SharedContentRequest({this.url, this.rawText});

  final String? url;
  final String? rawText;

  Map<String, String> toJson() {
    return {'url': ?url, 'rawText': ?rawText};
  }
}

final _urlPattern = RegExp(r'https?://\S+');

/// Pulls the first link out of one shared item. Remaining text is sent as [SharedContentRequest.rawText].
///
/// Returns null when there is nothing to send: an image, video or file (its path is a local file, not text), or a text
/// item that is empty.
SharedContentRequest? sharedContentFrom(SharedMediaFile file) {
  if (file.type != SharedMediaType.text && file.type != SharedMediaType.url) {
    return null;
  }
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

/// What to do with everything that was shared: one request for each text or link item, and the items that cannot be
/// sent.
class SharedContents {
  const SharedContents({required this.requests, required this.skipped});

  /// One request for each item with something to send, in the order they were shared.
  final List<SharedContentRequest> requests;

  /// Items that were left out: images, videos, files and empty text. Tell the user about these.
  final List<SharedMediaFile> skipped;
}

/// Splits a share, which can hold several items, into the requests to save and the items to report as skipped.
SharedContents sharedContentsFrom(List<SharedMediaFile> files) {
  final requests = <SharedContentRequest>[];
  final skipped = <SharedMediaFile>[];
  for (final file in files) {
    final request = sharedContentFrom(file);
    if (request == null) {
      skipped.add(file);
    } else {
      requests.add(request);
    }
  }
  return SharedContents(requests: requests, skipped: skipped);
}
