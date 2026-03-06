import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/models.dart';

class ProductDetailsPage extends StatelessWidget {
  const ProductDetailsPage({
    super.key,
    required this.product,
    required this.money,
    required this.isWishlisted,
    required this.onToggleWishlist,
    required this.onAddToCart,
  });

  final ProductItem product;
  final NumberFormat money;
  final bool isWishlisted;
  final VoidCallback onToggleWishlist;
  final VoidCallback onAddToCart;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onToggleWishlist,
                icon: Icon(isWishlisted ? Icons.favorite : Icons.favorite_border),
                label: const Text('Wishlist'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFF68B1E),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () {
                  onAddToCart();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Added to cart')),
                  );
                },
                child: const Text('Add to Cart'),
              ),
            ),
          ],
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                color: const Color(0xFFF0F0F0),
                child: Image.network(
                  product.imageUrl,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0E0),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      product.badge,
                      style: const TextStyle(color: Color(0xFFF68B1E), fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(product.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text('by ${product.vendor}', style: const TextStyle(color: Colors.black54)),
                  const SizedBox(height: 12),
                  Text(
                    money.format(product.price),
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    money.format(product.oldPrice),
                    style: const TextStyle(
                      color: Colors.black45,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.star, color: Color(0xFFFFB703)),
                      const SizedBox(width: 6),
                      Text('${product.rating}'),
                      const SizedBox(width: 6),
                      Text('(${product.reviews} verified reviews)'),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text('Product Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  const Text(
                    'This product page is structured like a marketplace shopping app: strong pricing hierarchy, vendor trust indicators, visible rating signals, and a fixed conversion bar for wishlist and cart actions.',
                    style: TextStyle(height: 1.45),
                  ),
                  const SizedBox(height: 20),
                  const Text('Delivery & Returns', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.local_shipping_outlined),
                    title: Text('Delivery from tomorrow'),
                    subtitle: Text('Available for express delivery in major cities'),
                  ),
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.assignment_return_outlined),
                    title: Text('7-day return policy'),
                    subtitle: Text('Eligible for returns and refunds under marketplace rules'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
