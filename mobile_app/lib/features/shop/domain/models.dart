class CategoryItem {
  const CategoryItem({
    required this.label,
    required this.icon,
  });

  final String label;
  final String icon;
}

class ProductItem {
  const ProductItem({
    required this.id,
    required this.name,
    required this.price,
    required this.oldPrice,
    required this.rating,
    required this.reviews,
    required this.badge,
    required this.vendor,
    required this.imageTint,
    required this.imageUrl,
  });

  final String id;
  final String name;
  final double price;
  final double oldPrice;
  final double rating;
  final int reviews;
  final String badge;
  final String vendor;
  final int imageTint;
  final String imageUrl;
}
