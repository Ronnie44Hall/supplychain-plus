import 'package:flutter/material.dart';

class VendorDashboardPage extends StatelessWidget {
  const VendorDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final stats = [
      ('Revenue', '\$12,430'),
      ('Orders', '184'),
      ('Low Stock', '9'),
      ('Payouts', '2 pending'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Vendor Dashboard')),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16),
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        children: stats
            .map(
              (stat) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(stat.$1, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      Text(stat.$2, style: Theme.of(context).textTheme.headlineSmall),
                    ],
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

