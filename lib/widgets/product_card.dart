import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';
import '../providers/shopping_list_provider.dart';
import '../utils/app_constants.dart';

class ProductCard extends StatefulWidget {
  final Product product;
  const ProductCard({super.key, required this.product});

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  late TextEditingController _desiredQtyController;
  late TextEditingController _purchasedQtyController;
  late TextEditingController _priceController;
  final FocusNode _priceFocusNode = FocusNode();
  final FocusNode _desiredQtyFocusNode = FocusNode();
  final FocusNode _purchasedQtyFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _desiredQtyController = TextEditingController(
      text: widget.product.desiredQuantity.toString(),
    );
    _purchasedQtyController = TextEditingController(
      text: widget.product.purchasedQuantity.toString(),
    );
    _priceController = TextEditingController(
      text: widget.product.unitPrice.toStringAsFixed(2).replaceAll('.', ','),
    );

    _priceController.addListener(_onPriceChanged);
    _priceFocusNode.addListener(_onPriceFocusChanged);
    _desiredQtyFocusNode.addListener(_onDesiredFocusChanged);
    _purchasedQtyFocusNode.addListener(_onPurchasedFocusChanged);
  }

  void _onPriceChanged() {
    String text = _priceController.text;
    if (_priceFocusNode.hasFocus && text.isEmpty) return;
    String digits = text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) digits = '0';
    double value = int.parse(digits) / 100;
    String newText = value.toStringAsFixed(2).replaceAll('.', ',');
    if (newText != text) {
      _priceController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newText.length),
      );
    }
  }

  void _onPriceFocusChanged() {
    if (_priceFocusNode.hasFocus) {
      if (_priceController.text == '0,00') {
        _priceController.text = '';
      }
    } else {
      if (_priceController.text.isEmpty) {
        _priceController.text = '0,00';
      }
    }
  }

  void _onDesiredFocusChanged() {
    if (_desiredQtyFocusNode.hasFocus) {
      if (_desiredQtyController.text == '1' ||
          _desiredQtyController.text == '0') {
        _desiredQtyController.text = '';
      }
    } else {
      if (_desiredQtyController.text.isEmpty) {
        _desiredQtyController.text = widget.product.desiredQuantity.toString();
      }
    }
  }

  void _onPurchasedFocusChanged() {
    if (_purchasedQtyFocusNode.hasFocus) {
      if (_purchasedQtyController.text == '1' ||
          _purchasedQtyController.text == '0') {
        _purchasedQtyController.text = '';
      }
    } else {
      if (_purchasedQtyController.text.isEmpty) {
        _purchasedQtyController.text = widget.product.purchasedQuantity
            .toString();
      }
    }
  }

  @override
  void didUpdateWidget(ProductCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.product != oldWidget.product) {
      if (!_desiredQtyFocusNode.hasFocus) {
        if (int.tryParse(_desiredQtyController.text) !=
            widget.product.desiredQuantity) {
          _desiredQtyController.text = widget.product.desiredQuantity
              .toString();
        }
      }
      if (!_purchasedQtyFocusNode.hasFocus) {
        if (int.tryParse(_purchasedQtyController.text) !=
            widget.product.purchasedQuantity) {
          _purchasedQtyController.text = widget.product.purchasedQuantity
              .toString();
        }
      }
      if (!_priceFocusNode.hasFocus) {
        final currentPrice =
            double.tryParse(_priceController.text.replaceAll(',', '.')) ?? 0.0;
        if ((currentPrice - widget.product.unitPrice).abs() > 0.01) {
          _priceController.text = widget.product.unitPrice
              .toStringAsFixed(2)
              .replaceAll('.', ',');
        }
      }
    }
  }

  @override
  void dispose() {
    _desiredQtyController.dispose();
    _purchasedQtyController.dispose();
    _priceController.removeListener(_onPriceChanged);
    _priceController.dispose();
    _priceFocusNode.removeListener(_onPriceFocusChanged);
    _priceFocusNode.dispose();
    _desiredQtyFocusNode.dispose();
    _purchasedQtyFocusNode.dispose();
    super.dispose();
  }

  void _updateProduct(ShoppingListProvider provider) {
    final desired = int.tryParse(_desiredQtyController.text) ?? 0;
    final purchased = int.tryParse(_purchasedQtyController.text) ?? 0;
    final price =
        double.tryParse(_priceController.text.replaceAll(',', '.')) ?? 0.0;

    provider.updateProduct(
      widget.product.copyWith(
        desiredQuantity: desired,
        purchasedQuantity: purchased,
        unitPrice: price,
      ),
    );
  }

  void _incrementDesired(ShoppingListProvider provider) {
    final current = int.tryParse(_desiredQtyController.text) ?? 0;
    _desiredQtyController.text = (current + 1).toString();
    _updateProduct(provider);
  }

  void _decrementDesired(ShoppingListProvider provider) {
    final current = int.tryParse(_desiredQtyController.text) ?? 0;
    if (current > 0) {
      _desiredQtyController.text = (current - 1).toString();
      _updateProduct(provider);
    }
  }

  void _incrementPurchased(ShoppingListProvider provider) {
    final current = int.tryParse(_purchasedQtyController.text) ?? 0;
    _purchasedQtyController.text = (current + 1).toString();
    _updateProduct(provider);
  }

  void _decrementPurchased(ShoppingListProvider provider) {
    final current = int.tryParse(_purchasedQtyController.text) ?? 0;
    if (current > 0) {
      _purchasedQtyController.text = (current - 1).toString();
      _updateProduct(provider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ShoppingListProvider>(context, listen: false);
    final total = widget.product.unitPrice * widget.product.purchasedQuantity;

    // Warning color: if checked AND desired != purchased
    Color? cardColor;
    if (widget.product.isChecked) {
      if (widget.product.desiredQuantity == widget.product.purchasedQuantity) {
        cardColor = AppConstants.cardCheckedSuccess;
      } else {
        cardColor = AppConstants.cardCheckedWarning;
      }
    }

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppConstants.edgePadding,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: cardColor ?? Colors.white,
        borderRadius: BorderRadius.circular(
          12,
        ), // Mantendo 12 para itens da lista
        boxShadow: AppConstants.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Linha 1: Nome + Checkbox
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.product.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      decoration: widget.product.isChecked
                          ? TextDecoration.lineThrough
                          : null,
                      color: widget.product.isChecked ? Colors.grey : null,
                    ),
                  ),
                ),
                Checkbox(
                  value: widget.product.isChecked,
                  onChanged: (value) {
                    provider.updateProduct(
                      widget.product.copyWith(isChecked: value ?? false),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20, color: Colors.grey),
                  onPressed: () => provider.deleteProduct(widget.product.id!),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Linha 2: Quantidades com Botões
            Row(
              children: [
                // Qtd Desejada
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Desejada',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      Row(
                        children: [
                          _IconButtonQty(
                            icon: Icons.remove,
                            onPressed: () => _decrementDesired(provider),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _desiredQtyController,
                              focusNode: _desiredQtyFocusNode,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                                border: InputBorder.none,
                              ),
                              onSubmitted: (_) => _updateProduct(provider),
                              onTapOutside: (_) => _updateProduct(provider),
                            ),
                          ),
                          _IconButtonQty(
                            icon: Icons.add,
                            onPressed: () => _incrementDesired(provider),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                // Qtd Comprada
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Comprada',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      Row(
                        children: [
                          _IconButtonQty(
                            icon: Icons.remove,
                            onPressed: () => _decrementPurchased(provider),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _purchasedQtyController,
                              focusNode: _purchasedQtyFocusNode,
                              keyboardType: TextInputType.number,
                              textAlign: TextAlign.center,
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                                border: InputBorder.none,
                              ),
                              onSubmitted: (_) => _updateProduct(provider),
                              onTapOutside: (_) => _updateProduct(provider),
                            ),
                          ),
                          _IconButtonQty(
                            icon: Icons.add,
                            onPressed: () => _incrementPurchased(provider),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Linha 3: Valor
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _priceController,
                    focusNode: _priceFocusNode,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'R\$ Unitário',
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                    ),
                    onSubmitted: (_) => _updateProduct(provider),
                    onTapOutside: (_) => _updateProduct(provider),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'Subtotal',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    Text(
                      NumberFormat.currency(
                        locale: 'pt_BR',
                        symbol: 'R\$',
                      ).format(total),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _IconButtonQty extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _IconButtonQty({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 20, color: Colors.blueGrey),
      ),
    );
  }
}
