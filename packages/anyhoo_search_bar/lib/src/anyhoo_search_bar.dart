import 'package:flutter/material.dart';

@Deprecated(
    'anyhoo_search_bar is deprecated and will be removed. No app imports it. '
    'Use the Material SearchBar, or ask for a search field in anyhoo_design_system.')
class AnyhooSearchBar extends StatefulWidget {
  final bool showIncludeEverythingCheckbox;
  final void Function(String) onChanged;
  final void Function(bool)? onIncludeEverythingChanged;
  final IconData icon;
  final String labelText;
  final bool wrapInSliver;

  const AnyhooSearchBar({
    super.key,
    this.labelText = 'Search...',
    this.showIncludeEverythingCheckbox = false,
    required this.onChanged,
    this.onIncludeEverythingChanged,
    this.icon = Icons.search,
    this.wrapInSliver = true,
  });

  @override
  State<AnyhooSearchBar> createState() => _AnyhooSearchBarState();
}

class _AnyhooSearchBarState extends State<AnyhooSearchBar> {
  bool includeEverything = false;
  late final SearchController searchController;

  @override
  void initState() {
    super.initState();
    searchController = SearchController();
    searchController.addListener(() {
      widget.onChanged(searchController.text);
    });
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Expanded(
            child: SearchBar(controller: searchController, hintText: widget.labelText, leading: Icon(widget.icon)),
          ),
          if (widget.showIncludeEverythingCheckbox)
            Checkbox(
              value: includeEverything,
              onChanged: (value) {
                widget.onIncludeEverythingChanged?.call(value ?? false);
                setState(() {
                  includeEverything = value ?? false;
                });
              },
            ),
          if (widget.showIncludeEverythingCheckbox) Text('Full'),
        ],
      ),
    );
    if (widget.wrapInSliver) {
      return SliverToBoxAdapter(child: child);
    }
    return child;
  }
}
