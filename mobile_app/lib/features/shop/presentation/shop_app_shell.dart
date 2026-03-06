import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../auth/presentation/login_page.dart';
import '../../vendor/presentation/vendor_dashboard_page.dart';
import '../data/demo_data.dart';
import '../domain/models.dart';
import 'widgets/product_details_page.dart';

class ShopAppShell extends StatefulWidget {
  const ShopAppShell({super.key});

  @override
  State<ShopAppShell> createState() => _ShopAppShellState();
}

class _ShopAppShellState extends State<ShopAppShell> {
  int _currentIndex = 0;
  final Set<String> _wishlist = {'p1', 'p4'};
  final Map<String, int> _cart = {'p1': 1, 'p6': 2};
  final NumberFormat _money = NumberFormat.currency(
    locale: 'en_KE',
    symbol: 'KSh ',
    decimalDigits: 0,
  );

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomePage(),
      _buildCategoriesPage(),
      _buildCartPage(),
      _buildAccountPage(),
    ];

    return Scaffold(
      body: SafeArea(child: pages[_currentIndex]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view), label: 'Categories'),
          NavigationDestination(icon: Icon(Icons.shopping_cart_outlined), selectedIcon: Icon(Icons.shopping_cart), label: 'Cart'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Account'),
        ],
      ),
    );
  }

  Widget _buildHomePage() {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            color: const Color(0xFFF68B1E),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Row(
                          children: [
                            SizedBox(width: 16),
                            Icon(Icons.search, color: Colors.black54),
                            SizedBox(width: 12),
                            Text('Search products, brands and categories'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.notifications_none, color: Colors.white),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 160,
                  child: PageView.builder(
                    itemCount: promoBanners.length,
                    controller: PageController(viewportFraction: 0.92),
                    itemBuilder: (context, index) {
                      return Container(
                        margin: const EdgeInsets.only(right: 12),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          gradient: LinearGradient(
                            colors: [
                              index.isEven ? const Color(0xFF1D3557) : const Color(0xFF9C2C2C),
                              index.isEven ? const Color(0xFF457B9D) : const Color(0xFFF4A261),
                            ],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: const Text(
                                'Limited campaign',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                              ),
                            ),
                            Text(
                              promoBanners[index],
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const Text(
                              'Shop now',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Top categories', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                    TextButton(onPressed: () => setState(() => _currentIndex = 1), child: const Text('See all')),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 0.88,
                  ),
                  itemCount: categoryItems.length,
                  itemBuilder: (context, index) {
                    final item = categoryItems[index];
                    return Column(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: const Color(0xFFFFF0E0),
                          child: Icon(_iconFor(item.icon), color: const Color(0xFFF68B1E)),
                        ),
                        const SizedBox(height: 8),
                        Text(item.label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: _SectionHeader(
              title: 'Flash Sale',
              action: 'Ends in 02:15:08',
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          sliver: SliverGrid(
            delegate: SliverChildBuilderDelegate(
              (context, index) => _ProductCard(
                product: demoProducts[index],
                wishlisted: _wishlist.contains(demoProducts[index].id),
                onToggleWishlist: () {
                  setState(() {
                    if (_wishlist.contains(demoProducts[index].id)) {
                      _wishlist.remove(demoProducts[index].id);
                    } else {
                      _wishlist.add(demoProducts[index].id);
                    }
                  });
                },
                onOpen: () => _openProduct(demoProducts[index]),
              ),
              childCount: demoProducts.length,
            ),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.58,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF1F2937),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Official Stores',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Shop verified brands with warranty, original products, and faster delivery.',
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoriesPage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('All Categories', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        ...categoryItems.map(
          (item) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFFFF0E0),
                child: Icon(_iconFor(item.icon), color: const Color(0xFFF68B1E)),
              ),
              title: Text(item.label),
              subtitle: const Text('Browse best sellers, deals and official stores'),
              trailing: const Icon(Icons.chevron_right),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCartPage() {
    final cartProducts = demoProducts.where((product) => _cart.containsKey(product.id)).toList();
    final total = cartProducts.fold<double>(
      0,
      (sum, product) => sum + (product.price * (_cart[product.id] ?? 0)),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('My Cart', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        ...cartProducts.map(
          (product) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Color(product.imageTint),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.shopping_bag, color: Colors.white),
              ),
              title: Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text('${_cart[product.id]} item(s)'),
              trailing: Text(_money.format(product.price * (_cart[product.id] ?? 0))),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Cart Summary', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text('Subtotal: ${_money.format(total)}'),
              Text('Delivery: ${_money.format(350)}'),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF68B1E),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  onPressed: () {},
                  child: Text('Proceed to Checkout - ${_money.format(total + 350)}'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAccountPage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Row(
            children: [
              CircleAvatar(radius: 28, backgroundColor: Color(0xFFFFF0E0), child: Icon(Icons.person, color: Color(0xFFF68B1E))),
              SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Jane Shopper', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  Text('Gold customer'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _AccountTile(
          title: 'My Orders',
          subtitle: 'Track, return, or buy again',
          icon: Icons.receipt_long,
          onTap: () {},
        ),
        _AccountTile(
          title: 'Wishlist',
          subtitle: '${_wishlist.length} saved products',
          icon: Icons.favorite_border,
          onTap: () {},
        ),
        _AccountTile(
          title: 'Seller Center',
          subtitle: 'Manage products, stock, and sales',
          icon: Icons.storefront,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const VendorDashboardPage(),
              ),
            );
          },
        ),
        _AccountTile(
          title: 'Sign In',
          subtitle: 'Customer authentication flow',
          icon: Icons.login,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const LoginPage(),
              ),
            );
          },
        ),
      ],
    );
  }

  void _openProduct(ProductItem product) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailsPage(
          product: product,
          money: _money,
          isWishlisted: _wishlist.contains(product.id),
          onToggleWishlist: () {
            setState(() {
              if (_wishlist.contains(product.id)) {
                _wishlist.remove(product.id);
              } else {
                _wishlist.add(product.id);
              }
            });
          },
          onAddToCart: () {
            setState(() {
              _cart.update(product.id, (value) => value + 1, ifAbsent: () => 1);
            });
          },
        ),
      ),
    );
  }

  IconData _iconFor(String name) {
    switch (name) {
      case 'phone_iphone':
        return Icons.phone_iphone;
      case 'checkroom':
        return Icons.checkroom;
      case 'kitchen':
        return Icons.kitchen;
      case 'face_retouching_natural':
        return Icons.face_retouching_natural;
      case 'shopping_basket':
        return Icons.shopping_basket;
      case 'sports_esports':
        return Icons.sports_esports;
      case 'favorite':
        return Icons.favorite;
      default:
        return Icons.local_offer;
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.action,
  });

  final String title;
  final String action;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        Text(action, style: const TextStyle(color: Color(0xFFF68B1E), fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.wishlisted,
    required this.onToggleWishlist,
    required this.onOpen,
  });

  final ProductItem product;
  final bool wishlisted;
  final VoidCallback onToggleWishlist;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final money = NumberFormat.currency(
      locale: 'en_KE',
      symbol: 'KSh ',
      decimalDigits: 0,
    );
    final discount = ((1 - (product.price / product.oldPrice)) * 100).round();

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onOpen,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  Container(
                    height: 120,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F0F0),
                      borderRadius: BorderRadius.circular(18),
                      image: DecorationImage(
                        image: NetworkImage(product.imageUrl),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        '-$discount%',
                        style: const TextStyle(
                          color: Color(0xFFF68B1E),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: InkWell(
                      onTap: onToggleWishlist,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.white,
                        child: Icon(
                          wishlisted ? Icons.favorite : Icons.favorite_border,
                          size: 18,
                          color: wishlisted ? Colors.red : Colors.black54,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(money.format(product.price), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text(
                money.format(product.oldPrice),
                style: const TextStyle(
                  color: Colors.black45,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.star, size: 16, color: Color(0xFFFFB703)),
                  const SizedBox(width: 4),
                  Text('${product.rating} (${product.reviews})'),
                ],
              ),
              const SizedBox(height: 4),
              Text(product.badge, style: const TextStyle(color: Color(0xFFF68B1E), fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFFFF0E0),
          child: Icon(icon, color: const Color(0xFFF68B1E)),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
