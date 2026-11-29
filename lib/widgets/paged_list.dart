import 'dart:async';

import 'package:flutter/material.dart' hide Text;

import 'text.dart';
import '../core/i18n.dart';

import '../core/api.dart';
import '../core/models.dart';
import '../core/theme.dart';
import 'common.dart';

typedef PageFetcher<T> = Future<PageResult<T>> Function(int page, String search);

/// Lets a screen reload its list (after create/edit/delete).
class PagedListController {
  VoidCallback? _reload;
  void reload() => _reload?.call();
}

/// Searchable list with pull-to-refresh and infinite scroll.
class PagedList<T> extends StatefulWidget {
  const PagedList({
    super.key,
    required this.fetch,
    required this.itemBuilder,
    this.controller,
    this.filterKey,
    this.searchHint = 'Search',
    this.filters,
    this.emptyIcon = Icons.inbox_outlined,
    this.emptyTitle = 'Nothing here yet',
    this.emptyMessage,
  });

  final PageFetcher<T> fetch;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final PagedListController? controller;

  /// Change this (e.g. to the selected filter) to start the list over.
  final Object? filterKey;
  final String? searchHint; // null hides the search field
  final Widget? filters;
  final IconData emptyIcon;
  final String emptyTitle;
  final String? emptyMessage;

  @override
  State<PagedList<T>> createState() => _PagedListState<T>();
}

class _PagedListState<T> extends State<PagedList<T>> {
  final _items = <T>[];
  final _scroll = ScrollController();
  Timer? _debounce;
  String _search = '';
  int _page = 0;
  int _pages = 1;
  bool _loading = false;
  Object? _error;
  int _generation = 0; // ignores answers to outdated requests

  @override
  void initState() {
    super.initState();
    widget.controller?._reload = () => _load(reset: true);
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) _load();
    });
    _load(reset: true);
  }

  @override
  void didUpdateWidget(PagedList<T> old) {
    super.didUpdateWidget(old);
    widget.controller?._reload = () => _load(reset: true);
    if (old.filterKey != widget.filterKey) _load(reset: true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (!reset && (_loading || _page >= _pages)) return;
    final gen = reset ? ++_generation : _generation;
    final page = reset ? 1 : _page + 1;
    setState(() {
      _loading = true;
      if (reset) _error = null;
    });
    try {
      final result = await widget.fetch(page, _search);
      if (!mounted || gen != _generation) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(result.items);
        _page = result.page;
        _pages = result.pages;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || gen != _generation) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      _search = v.trim();
      _load(reset: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      if (widget.searchHint != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: TextField(
            onChanged: _onSearch,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: tx(widget.searchHint!),
              prefixIcon: const Icon(Icons.search),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      if (widget.filters != null) widget.filters!,
      Expanded(
        child: RefreshIndicator(
          onRefresh: () => _load(reset: true),
          child: _body(),
        ),
      ),
    ]);
  }

  Widget _body() {
    if (_items.isEmpty) {
      Widget child;
      if (_loading) {
        child = const Center(child: CircularProgressIndicator());
      } else if (_error != null) {
        child = EmptyView(icon: Icons.cloud_off_outlined, title: 'Could not load', message: _errorText(_error!));
      } else {
        child = EmptyView(
          icon: widget.emptyIcon,
          title: _search.isEmpty ? widget.emptyTitle : 'No matches',
          message: _search.isEmpty ? widget.emptyMessage : 'Try a different search.',
        );
      }
      // Scrollable so pull-to-refresh works on an empty list too.
      return LayoutBuilder(
        builder: (c, box) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(height: box.maxHeight, child: child),
        ),
      );
    }
    return ListView.separated(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: _items.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (c, i) {
        if (i < _items.length) return widget.itemBuilder(c, _items[i]);
        if (_loading) {
          return const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator()));
        }
        if (_error != null) {
          return TextButton(onPressed: _load, child: const Text('Could not load more. Tap to retry.'));
        }
        return const SizedBox.shrink();
      },
    );
  }

  String _errorText(Object e) => '${errorMessage(e)}\nPull down to try again.';
}

/// Card-styled list row.
class ListCard extends StatelessWidget {
  const ListCard({super.key, this.leading, required this.title, this.subtitle, this.trailing, this.onTap, this.footer});
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (leading != null) ...[leading!, const SizedBox(width: 12)],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.navy)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: AppColors.muted, fontSize: 13)),
                  ],
                ]),
              ),
              if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            ]),
            if (footer != null) ...[const SizedBox(height: 10), footer!],
          ]),
        ),
      ),
    );
  }
}

/// Horizontal row of filter chips (single choice).
class FilterChips extends StatelessWidget {
  const FilterChips({super.key, required this.options, required this.value, required this.onChanged});
  final Map<String?, String> options; // value -> label; null = "All"
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children: [
          for (final e in options.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(e.value),
                selected: value == e.key,
                onSelected: (_) => onChanged(e.key),
                showCheckmark: false,
                selectedColor: AppColors.primary.withValues(alpha: 0.15),
                labelStyle: TextStyle(
                  color: value == e.key ? AppColors.primary : AppColors.navy,
                  fontWeight: value == e.key ? FontWeight.w600 : FontWeight.w400,
                ),
                backgroundColor: AppColors.surface,
                side: BorderSide(color: value == e.key ? AppColors.primary : AppColors.border),
              ),
            ),
        ],
      ),
    );
  }
}
