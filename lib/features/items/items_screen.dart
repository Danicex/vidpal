import 'package:flutter/material.dart';

import '../../config/app_style.dart';
import '../../core/api_client.dart';
import '../../core/crud.dart';
import '../../core/services.dart';
import '../../core/validators.dart';
import '../../widgets/async_list.dart';
import '../../widgets/feedback.dart';
import 'item.dart';

/// Example screen showing list, create, update and delete.
class ItemsScreen extends StatefulWidget {
  const ItemsScreen({super.key});

  @override
  State<ItemsScreen> createState() => _ItemsScreenState();
}

class _ItemsScreenState extends State<ItemsScreen> {
  final _items = Crud<Item>(api, '/items', Item.fromJson);
  final _list = GlobalKey<AsyncListState<Item>>();

  /// Run a change, show the result, then refresh the list.
  Future<void> _run(Future<void> Function() action, String success) async {
    try {
      await action();
      if (!mounted) return;
      showToast(context, success);
    } on ApiException catch (e) {
      if (!mounted) return;
      showToast(context, e.message, error: true);
    }
    await _list.currentState?.reload();
  }

  Future<void> _edit([Item? item]) async {
    final title = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ItemForm(initial: item?.title ?? ''),
    );
    if (title == null || !mounted) return;
    final data = {'title': title};
    await _run(
      () => item == null ? _items.create(data) : _items.update(item.id, data),
      item == null ? 'Added' : 'Saved',
    );
  }

  Future<void> _delete(Item item) async {
    final ok = await confirmDialog(
      context,
      title: 'Delete item?',
      message: '"${item.title}" will be removed.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (ok && mounted) await _run(() => _items.delete(item.id), 'Deleted');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      floatingActionButton: FloatingActionButton(
        onPressed: _edit,
        child: const Icon(Icons.add),
      ),
      body: AsyncList<Item>(
        key: _list,
        load: _items.list,
        emptyMessage: 'Tap + to add your first item.',
        itemBuilder: (context, item) => Card(
          child: ListTile(
            title: Text(item.title),
            onTap: () => _edit(item),
            trailing: IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(item),
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemForm extends StatefulWidget {
  const _ItemForm({required this.initial});

  final String initial;

  @override
  State<_ItemForm> createState() => _ItemFormState();
}

class _ItemFormState extends State<_ItemForm> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, _title.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppStyle.spacing,
        0,
        AppStyle.spacing,
        MediaQuery.viewInsetsOf(context).bottom + AppStyle.spacing,
      ),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _title,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: Validators.all([
                Validators.required,
                Validators.maxLength(100),
              ]),
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppStyle.spacing),
            FilledButton(onPressed: _submit, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}
