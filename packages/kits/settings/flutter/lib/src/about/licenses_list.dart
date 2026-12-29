import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// The open-source licenses of everything the app uses, one expandable row per package.
///
/// Unlike Flutter's `LicensePage` this has no app bar of its own, so it fits under an app's top bar.
class LicensesList extends StatefulWidget {
  const LicensesList({super.key});

  @override
  State<LicensesList> createState() => _LicensesListState();
}

class _LicensesListState extends State<LicensesList> {
  late final Future<Map<String, List<LicenseEntry>>> _licenses = _load();

  static Future<Map<String, List<LicenseEntry>>> _load() async {
    final byPackage = <String, List<LicenseEntry>>{};
    await for (final entry in LicenseRegistry.licenses) {
      for (final package in entry.packages) {
        byPackage.putIfAbsent(package, () => []).add(entry);
      }
    }
    return Map.fromEntries(
      byPackage.entries.toList()..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase())),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, List<LicenseEntry>>>(
      future: _licenses,
      builder: (context, snapshot) {
        final licenses = snapshot.data;
        if (licenses == null) return const Center(child: CircularProgressIndicator());
        return ListView(
          padding: const EdgeInsets.all(DesignTokens.spacingMd),
          children: [
            for (final MapEntry(key: package, value: entries) in licenses.entries)
              ExpansionTile(
                key: PageStorageKey(package),
                title: Text(package),
                subtitle: Text('${entries.length} license${entries.length == 1 ? '' : 's'}'),
                childrenPadding: const EdgeInsets.all(DesignTokens.spacingMd),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final entry in entries)
                    for (final paragraph in entry.paragraphs)
                      Padding(
                        padding: EdgeInsets.only(
                          left: paragraph.indent > 0 ? paragraph.indent * 8.0 : 0,
                          bottom: DesignTokens.spacingSm,
                        ),
                        child: Text(
                          paragraph.text,
                          style: paragraph.indent == LicenseParagraph.centeredIndent
                              ? Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold)
                              : Theme.of(context).textTheme.bodySmall,
                          textAlign: paragraph.indent == LicenseParagraph.centeredIndent ? TextAlign.center : null,
                        ),
                      ),
                ],
              ),
          ],
        );
      },
    );
  }
}
