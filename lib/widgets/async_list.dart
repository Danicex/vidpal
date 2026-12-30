import 'package:flutter/material.dart';

import '../config/app_style.dart';
import '../core/api_client.dart';
import 'animations.dart';
import 'states.dart';

/// A list that handles loading, errors, no internet, empty and
/// pull-to-refresh for you. Call reload() through a GlobalKey after changes.
class AsyncList<T> extends StatefulWidget {
  const AsyncList({
    super.key,
    required this.load,
    required this.itemBuilder,
    this.emptyTitle = 'Nothing here yet',
    this.emptyMessage,
  });

  final Future<List<T>> Function() load;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyTitle;
  final String? emptyMessage;

  @override
  State<AsyncList<T>> createState() => AsyncListState<T>();
}

class AsyncListState<T> extends State<AsyncList<T>> {
  List<T>? _items;
  ApiException? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final request = ++_request;
    if (_error != null) setState(() => _error = null);
    try {
      final items = await widget.load();
      // Ignore replies that arrive after a newer request.
      if (!mounted || request != _request) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } catch (e) {
      if (!mounted || request != _request) return;
      setState(
        () => _error = e is ApiException
            ? e
            : ApiException('Something went wrong. Please try again.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final error = _error;
    if (error != null) {
      return MessageView(
        icon: error.offline ? Icons.wifi_off : Icons.error_outline,
        title: error.offline ? 'You seem to be offline' : 'Could not load',
        message: error.message,
        onAction: reload,
      );
    }
    if (items == null) return const SkeletonList();
    if (items.isEmpty) {
      return MessageView(
        icon: Icons.inbox_outlined,
        title: widget.emptyTitle,
        message: widget.emptyMessage,
        actionLabel: 'Refresh',
        onAction: reload,
      );
    }
    return RefreshIndicator(
      onRefresh: reload,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppStyle.spacing,
          AppStyle.spacing,
          AppStyle.spacing,
          88,
        ),
        itemCount: items.length,
        itemBuilder: (context, i) =>
            FadeSlideIn(index: i, child: widget.itemBuilder(context, items[i])),
      ),
    );
  }
}
