/// Example model. Copy this folder for your own data.
class Item {
  Item({required this.id, required this.title});

  final String id;
  final String title;

  factory Item.fromJson(Map<String, dynamic> json) =>
      Item(id: '${json['id']}', title: json['title'] as String? ?? '');
}
