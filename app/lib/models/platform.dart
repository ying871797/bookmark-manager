enum Platform {
  zhihu('知乎', 'zhihu'),
  bilibili('B站', 'bilibili'),
  browser('浏览器', 'browser'),
  other('其他', 'other');

  final String displayName;
  final String id;

  const Platform(this.displayName, this.id);

  static Platform fromId(String id) {
    return Platform.values.firstWhere(
      (p) => p.id == id,
      orElse: () => Platform.other,
    );
  }
}
