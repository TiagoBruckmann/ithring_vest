class CategoriesPath {
  static final _instance = CategoriesPath._();

  CategoriesPath._();

  factory CategoriesPath() => _instance;

  final String categories = "/categories";
  final String addCategory = "/add-category";
}
