import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/shopping_list_provider.dart';
import '../utils/app_constants.dart';

class BudgetCard extends StatefulWidget {
  const BudgetCard({super.key});

  @override
  State<BudgetCard> createState() => _BudgetCardState();
}

class _BudgetCardState extends State<BudgetCard> {
  bool _isBudgetCardExpanded = true;
  bool _showBudgetDetails = true;

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ShoppingListProvider>(context);
    final currencyFormat = NumberFormat.currency(
      locale: 'pt_BR',
      symbol: r'R$',
    );

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppConstants.edgePadding,
        vertical: 6, // Vertical margin para não cortar a sombra
      ),
      padding: const EdgeInsets.all(AppConstants.cardPadding),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppConstants.cardBorderRadius,
        boxShadow: AppConstants.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Always Visible Header
          Row(
            children: [
              // Button "Orçamento"
              InkWell(
                onTap: () => _showBudgetDialog(context, provider),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).primaryColor.withAlpha((0.1 * 255).toInt()),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Theme.of(
                        context,
                      ).primaryColor.withAlpha((0.3 * 255).toInt()),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.edit_note,
                        color: Theme.of(context).primaryColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Orçamento',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              // Accordion Toggle Button
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    if (_isBudgetCardExpanded) {
                      // FECHANDO: primeiro anima horizontalmente, depois colapsa
                      setState(() => _showBudgetDetails = false);
                      Future.delayed(const Duration(milliseconds: 200), () {
                        if (mounted) {
                          setState(() => _isBudgetCardExpanded = false);
                        }
                      });
                    } else {
                      // ABRINDO: primeiro expande, depois anima horizontalmente
                      setState(() => _isBudgetCardExpanded = true);
                      Future.delayed(const Duration(milliseconds: 50), () {
                        if (mounted) {
                          setState(() => _showBudgetDetails = true);
                        }
                      });
                    }
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _isBudgetCardExpanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 20,
                      color: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              // Product Counter
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).primaryColor.withAlpha((0.1 * 255).toInt()),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).primaryColor.withAlpha((0.3 * 255).toInt()),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.shopping_bag_outlined,
                      color: Theme.of(context).primaryColor,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      "Produtos: ${provider.checkedItemsCount}/${provider.totalItemsCount}",
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Row 2: Animated Accordion (Disponível and Total Lista)
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            child: SizedBox(
              width: double.infinity,
              height: _isBudgetCardExpanded ? null : 0,
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Row(
                  children: [
                    // DISPONÍVEL → desliza para a ESQUERDA
                    Expanded(
                      child: AnimatedSlide(
                        offset: _showBudgetDetails
                            ? Offset.zero
                            : const Offset(-1, 0),
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        child: AnimatedOpacity(
                          opacity: _showBudgetDetails ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          child: _buildInfoRow(
                            context,
                            icon: Icons.account_balance_wallet_outlined,
                            label: 'Disponível',
                            value: currencyFormat.format(provider.budget),
                            valueColor: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    // TOTAL LISTA → desliza para a DIREITA
                    Expanded(
                      child: AnimatedSlide(
                        offset: _showBudgetDetails
                            ? Offset.zero
                            : const Offset(1, 0),
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOut,
                        child: AnimatedOpacity(
                          opacity: _showBudgetDetails ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          child: _buildInfoRow(
                            context,
                            icon: Icons.list_alt,
                            label: 'Total Lista',
                            value: currencyFormat.format(
                              provider.plannedTotalPrice,
                            ),
                            valueColor: Colors.grey[600],
                            isRightAligned: true,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Row 3: Always Visible Bottom Row (Restante and Carrinho)
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Restante
              Expanded(
                flex: 1,
                child: _buildInfoRow(
                  context,
                  icon: Icons.savings_outlined,
                  label: 'Restante',
                  value: currencyFormat.format(provider.availableBudget),
                  valueColor: provider.availableBudget < 0
                      ? Colors.red
                      : Colors.green[700],
                ),
              ),
              const SizedBox(width: 16),
              // Carrinho
              Expanded(
                flex: 1,
                child: _buildInfoRow(
                  context,
                  icon: Icons.shopping_cart_outlined,
                  label: 'Carrinho',
                  value: currencyFormat.format(provider.totalPrice),
                  valueColor: Theme.of(context).primaryColor,
                  isRightAligned: true,
                  isBig: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showBudgetDialog(BuildContext context, ShoppingListProvider provider) {
    final controller = TextEditingController(
      text: provider.budget.toStringAsFixed(2).replaceAll('.', ','),
    );
    final focusNode = FocusNode();

    void onPriceChanged() {
      String text = controller.text;
      if (focusNode.hasFocus && text.isEmpty) return;
      String digits = text.replaceAll(RegExp(r'[^0-9]'), '');
      if (digits.isEmpty) digits = '0';
      double value = int.parse(digits) / 100;
      String newText = value.toStringAsFixed(2).replaceAll('.', ',');
      if (newText != text) {
        controller.value = TextEditingValue(
          text: newText,
          selection: TextSelection.collapsed(offset: newText.length),
        );
      }
    }

    controller.addListener(onPriceChanged);

    focusNode.addListener(() {
      if (focusNode.hasFocus && controller.text == '0,00') {
        controller.clear();
      } else if (!focusNode.hasFocus && controller.text.isEmpty) {
        controller.text = '0,00';
      }
    });

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Definir Orçamento'),
        content: TextField(
          controller: controller,
          focusNode: focusNode,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: r'Valor disponível (R$)',
            hintText: '0,00',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCELAR'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.replaceAll(',', '.');
              final val = double.tryParse(text) ?? 0.0;
              provider.setBudget(val);
              Navigator.pop(context);
            },
            child: const Text('SALVAR'),
          ),
        ],
      ),
    ).then((_) {
      controller.removeListener(onPriceChanged);
      focusNode.dispose();
      controller.dispose();
    });
  }

  Widget _buildInfoRow(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
    bool isRightAligned = false,
    bool isBig = false,
  }) {
    return Column(
      crossAxisAlignment: isRightAligned
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isRightAligned)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(icon, size: 16, color: Colors.grey[600]),
              ),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: Colors.grey[700],
              ),
            ),
            if (isRightAligned)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: Icon(icon, size: 16, color: Colors.grey[600]),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: isBig ? 18 : 15,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
