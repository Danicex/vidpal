import 'api_client.dart';

/// Ready-made create/read/update/delete for one REST resource.
///
///   final notes = Crud<Note>(api, '/notes', Note.fromJson);
///   await notes.list();
///   await notes.create({'title': 'Hi'});
class Crud<T> {
  Crud(this.api, this.path, this.fromJson);

  final ApiClient api;
  final String path;
  final T Function(Map<String, dynamic> json) fromJson;

  T _parse(dynamic json) => fromJson(json as Map<String, dynamic>);

  Future<List<T>> list() async =>
      (await api.get(path) as List).map(_parse).toList();

  Future<T> read(String id) async => _parse(await api.get(_item(id)));

  Future<T> create(Map<String, dynamic> data) async =>
      _parse(await api.post(path, data));

  Future<T> update(String id, Map<String, dynamic> data) async =>
      _parse(await api.patch(_item(id), data));

  Future<void> delete(String id) async => api.delete(_item(id));

  String _item(String id) => '$path/${Uri.encodeComponent(id)}';
}
