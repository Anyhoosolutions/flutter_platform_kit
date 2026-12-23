/// What the app receives in a push, parsed one way on both sides.
///
/// FCM data values are always strings, so [data] is `Map<String, String>`. There are
/// no route names here: the app maps [type] and [data] to navigation itself.
class NotificationPayload {
  const NotificationPayload({
    required this.type,
    this.data = const {},
    this.title,
    this.body,
  });

  /// Data key that carries [type].
  static const typeKey = 'type';

  /// Data keys that carry the optional foreground text.
  static const titleKey = 'title';
  static const bodyKey = 'body';

  /// Category id for the event, defined by the app (for example `training_published`).
  final String type;

  /// App-defined values. Does not repeat [type], [title] or [body].
  final Map<String, String> data;

  /// Text to show when the app is in the foreground. The system shows its own
  /// text when the app is in the background.
  final String? title;
  final String? body;

  /// Parses `RemoteMessage.data`. Returns null when there is no non-empty `type`,
  /// because a push without one cannot be routed. Non-string values are converted
  /// with `toString()` and null values are dropped.
  static NotificationPayload? fromRemoteMessageData(Map<String, dynamic> raw) {
    final type = raw[typeKey]?.toString();
    if (type == null || type.isEmpty) return null;

    final data = <String, String>{};
    for (final entry in raw.entries) {
      final value = entry.value;
      if (value == null) continue;
      if (entry.key == typeKey ||
          entry.key == titleKey ||
          entry.key == bodyKey) {
        continue;
      }
      data[entry.key] = value.toString();
    }

    return NotificationPayload(
      type: type,
      data: data,
      title: raw[titleKey]?.toString(),
      body: raw[bodyKey]?.toString(),
    );
  }

  /// The inverse of [fromRemoteMessageData], for the sender.
  Map<String, String> toRemoteMessageData() => {
    ...data,
    typeKey: type,
    titleKey: ?title,
    bodyKey: ?body,
  };

  @override
  bool operator ==(Object other) =>
      other is NotificationPayload &&
      other.type == type &&
      other.title == title &&
      other.body == body &&
      other.data.length == data.length &&
      other.data.entries.every((e) => data[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
    type,
    title,
    body,
    Object.hashAllUnordered(
      data.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );

  @override
  String toString() => 'NotificationPayload($type, $data)';
}
