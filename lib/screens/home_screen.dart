import 'package:flutter/material.dart';
import '../widgets/custom_header.dart';
import 'package:provider/provider.dart';
import '../providers/shopping_list_provider.dart';
import '../providers/qr_code_provider.dart';
import '../widgets/product_card.dart';
import '../widgets/search_bar_widget.dart';
import '../widgets/budget_card.dart';
import '../models/product.dart';
import '../models/category.dart' as category_model;

import 'share_hub_screen.dart';
import 'package:app_links/app_links.dart';
import '../utils/import_helper.dart';
import '../providers/toast_provider.dart';
import '../utils/app_constants.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late AppLinks _appLinks;
  @override
  void initState() {
    super.initState();
    _initDeepLinkListener();
    // Listen to QR scan results
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final qrProvider = Provider.of<QrCodeProvider>(context, listen: false);
      qrProvider.addListener(_handleQrScan);
    });
  }

  void _initDeepLinkListener() {
    _appLinks = AppLinks();

    // Handle initial link if app was closed
    _appLinks.getInitialLink().then((uri) {
      if (uri != null) _handleIncomingData(uri);
    });

    // Handle incoming links while app is running
    _appLinks.uriLinkStream.listen((uri) {
      _handleIncomingData(uri);
    });
  }

  void _handleIncomingData(Uri uri) {
    debugPrint('Handling incoming deep link: $uri');
    final data = uri.toString();

    // Ignore localhost root or empty links that don't contain data
    if (data.contains('localhost') && !data.contains('data=')) return;

    if (ImportHelper.isValidImportData(data)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _navigateToShareHubWithData(data);
      });
    }
  }

  @override
  void dispose() {
    try {
      final qrProvider = Provider.of<QrCodeProvider>(context, listen: false);
      qrProvider.removeListener(_handleQrScan);
    } catch (_) {}
    super.dispose();
  }

  void _handleQrScan() async {
    final qrProvider = Provider.of<QrCodeProvider>(context, listen: false);
    final data = qrProvider.scannedData;

    if (data != null) {
      // Clear data immediately
      qrProvider.clearScannedData();

      if (ImportHelper.isValidImportData(data)) {
        _navigateToShareHubWithData(data);
      } else {
        context.read<ToastProvider>().error(
          'QR Code inválido ou não reconhecido',
        );
      }
    }
  }

  void _navigateToShareHubWithData(String data) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ShareHubScreen(initialData: data)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: Column(
        children: [
          CustomHeader(title: 'Minha Lista'),
          const SizedBox(height: AppConstants.gap),
          const BudgetCard(),
          const SizedBox(height: AppConstants.gap),
          const SearchBarWidget(),
          const SizedBox(height: AppConstants.gap),
          Expanded(
            child: Consumer<ShoppingListProvider>(
              builder: (context, provider, child) {
                if (!provider.isInitialized) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (provider.products.isEmpty) {
                  return Center(
                    child: Text(
                      'Sua lista está vazia',
                      style: TextStyle(color: Colors.grey[600], fontSize: 18),
                    ),
                  );
                }

                // Prepare flattened list
                final List<dynamic> flattenedItems = [];

                // Optimization: Pre-calculate counts/existence instead of full map if possible,
                // but grouping is necessary for the UI.
                for (var category in provider.categories) {
                  final catProducts = provider.products
                      .where(
                        (p) =>
                            p.categoryId == category.id &&
                            (p.desiredQuantity > 0 || p.isChecked),
                      )
                      .toList();

                  if (catProducts.isNotEmpty) {
                    // Ordenar: checkbox desmarcado primeiro
                    catProducts.sort((a, b) {
                      if (a.isChecked == b.isChecked) return 0;
                      return a.isChecked ? 1 : -1;
                    });
                    flattenedItems.add(category);
                    flattenedItems.addAll(catProducts);
                  }
                }

                final others = provider.products
                    .where(
                      (p) =>
                          (p.categoryId == null ||
                              !provider.categories.any(
                                (c) => c.id == p.categoryId,
                              )) &&
                          (p.desiredQuantity > 0 || p.isChecked),
                    )
                    .toList();

                if (others.isNotEmpty) {
                  // Ordenar: checkbox desmarcado primeiro
                  others.sort((a, b) {
                    if (a.isChecked == b.isChecked) return 0;
                    return a.isChecked ? 1 : -1;
                  });
                  flattenedItems.add('Outros');
                  flattenedItems.addAll(others);
                }

                if (flattenedItems.isNotEmpty) {
                  flattenedItems.add(const SizedBox(height: 20));
                  if (provider.products.any((p) => p.isChecked)) {
                    flattenedItems.add('finalize_button');
                  }
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 20),
                  itemCount: flattenedItems.length,
                  itemBuilder: (context, index) {
                    final item = flattenedItems[index];

                    if (item is Product) {
                      return ProductCard(
                        key: ValueKey(item.id ?? item.name),
                        product: item,
                      );
                    } else if (item is category_model.Category) {
                      return _buildCategoryHeader(
                        context,
                        item.name,
                        item.color,
                      );
                    } else if (item is String) {
                      if (item == 'finalize_button') {
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: FilledButton.icon(
                            onPressed: () =>
                                _showFinalizeDialog(context, provider),
                            icon: const Icon(Icons.check),
                            label: const Text('Finalizar'),
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.green,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        );
                      }
                      return _buildCategoryHeader(context, item, Colors.grey);
                    } else if (item is SizedBox) {
                      return item;
                    }
                    return const SizedBox.shrink();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryHeader(BuildContext context, String title, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: color.withAlpha((0.1 * 255).toInt()), // 10% de opacidade
      child: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: color,
          fontSize: 16,
        ),
      ),
    );
  }

  void _showFinalizeDialog(
    BuildContext context,
    ShoppingListProvider provider,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finalizar Compras?'),
        content: const Text(
          'Isso limpará sua lista atual. Os itens serão mantidos no histórico.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              provider.clearList();
              Navigator.pop(context);
            },
            child: const Text('Confirmar'),
          ),
        ],
      ),
    );
  }
}
