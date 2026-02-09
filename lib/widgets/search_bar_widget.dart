import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart' as model;
import '../providers/shopping_list_provider.dart';
import '../providers/toast_provider.dart';
import '../utils/app_constants.dart';

class SearchBarWidget extends StatefulWidget {
  const SearchBarWidget({super.key});

  @override
  State<SearchBarWidget> createState() => _SearchBarWidgetState();
}

class _SearchBarWidgetState extends State<SearchBarWidget> {
  late final ShoppingListProvider provider;
  FocusNode? _currentFocusNode;
  TextEditingController? _internalController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    provider = Provider.of<ShoppingListProvider>(context, listen: false);
  }

  String normalize(String s) {
    return s
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[àáâãäå]'), 'a')
        .replaceAll(RegExp(r'[èéêë]'), 'e')
        .replaceAll(RegExp(r'[ìíîï]'), 'i')
        .replaceAll(RegExp(r'[òóôõö]'), 'o')
        .replaceAll(RegExp(r'[ùúûü]'), 'u')
        .replaceAll(RegExp(r'[ç]'), 'c');
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.edgePadding,
        vertical: 6, // Espaço para a sombra não ser cortada
      ),
      child: Autocomplete<model.Product>(
        optionsBuilder: (TextEditingValue textEditingValue) {
          final inputText = textEditingValue.text.trim();
          if (inputText.isEmpty) return const Iterable<model.Product>.empty();

          final inputNorm = normalize(inputText);

          // Busca na master catalog
          final matches = provider.catalogProducts.where((p) {
            return normalize(p.name).contains(inputNorm);
          }).toList();

          // Verifica se já existe match exato
          final exactMatch = matches.any((p) => normalize(p.name) == inputNorm);

          // Se não existe, adiciona item virtual
          if (!exactMatch) {
            matches.insert(
              0,
              model.Product(id: null, name: inputText, unitPrice: 0.0),
            );
          }

          return matches;
        },
        displayStringForOption: (model.Product option) => option.name,
        onSelected: (model.Product selection) {
          _handleSelection(selection);
        },
        fieldViewBuilder:
            (context, textEditingController, focusNode, onFieldSubmitted) {
              _internalController = textEditingController;
              _currentFocusNode = focusNode;

              return Container(
                clipBehavior: Clip
                    .antiAlias, // Garante que o TextField não cubra os cantos
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: AppConstants.cardBorderRadius,
                  boxShadow: AppConstants.cardShadow,
                ),
                child: TextField(
                  controller: textEditingController,
                  focusNode: focusNode,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: 'Buscar ou adicionar item...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      vertical:
                          12, // Aproximado ao cardPadding para alinhar texto
                      horizontal: AppConstants.cardPadding,
                    ),
                    border: InputBorder.none,
                    suffixIcon: textEditingController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 20),
                            onPressed: () {
                              textEditingController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) => setState(() {}),
                  onSubmitted: (value) {
                    if (value.trim().isNotEmpty) {
                      _handleSelection(
                        model.Product(name: value.trim(), unitPrice: 0.0),
                      );
                    }
                  },
                ),
              );
            },
        optionsViewBuilder: (context, onSelected, options) {
          final List<model.Product> finalOptions = options.toList();

          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 8,
              borderRadius: AppConstants.cardBorderRadius,
              clipBehavior: Clip.antiAlias,
              child: Container(
                width:
                    MediaQuery.of(context).size.width -
                    (AppConstants.edgePadding * 2),
                constraints: const BoxConstraints(maxHeight: 300),
                child: ListView.builder(
                  padding: EdgeInsets.zero,
                  shrinkWrap: true,
                  itemCount: finalOptions.length,
                  itemBuilder: (BuildContext context, int index) {
                    final product = finalOptions[index];
                    final isVirtual = product.id == null;

                    return ListTile(
                      leading: const Icon(
                        Icons.add_shopping_cart,
                        color: Colors.blue,
                      ),
                      title: Text(
                        isVirtual
                            ? 'Adicionar "${product.name}"'
                            : product.name,
                        style: TextStyle(
                          fontWeight: isVirtual
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: isVirtual ? Colors.blue[800] : null,
                        ),
                      ),
                      onTap: () => onSelected(product),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _handleSelection(model.Product product) async {
    if (product.id == null) {
      // Novo item: adiciona na master e depois na lista de compras
      final newId = await provider.saveToCatalogAndGetId(product);
      final productWithId = product.copyWith(id: newId, desiredQuantity: 1);
      await provider.addProduct(productWithId);
    } else {
      final qty = product.desiredQuantity == 0 ? 1 : product.desiredQuantity;
      await provider.addProduct(product.copyWith(desiredQuantity: qty));
    }

    // Feedback visual
    if (mounted) {
      final isNew = product.id == null;
      final message = isNew
          ? 'Item cadastrado e adicionado com sucesso: ${product.name}'
          : '${product.name} adicionado com sucesso!';
      context.read<ToastProvider>().success(message);
    }

    // Limpar campo e desfocar
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _internalController?.clear();
      if (mounted) setState(() {});
    });

    Future.delayed(const Duration(milliseconds: 50), () {
      if (_currentFocusNode != null && _currentFocusNode!.hasFocus) {
        _currentFocusNode!.unfocus();
      }
    });
  }
}
