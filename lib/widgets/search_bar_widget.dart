import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/product.dart' as model;
import '../providers/shopping_list_provider.dart';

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
      padding: const EdgeInsets.all(16.0),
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

              return TextField(
                controller: textEditingController,
                focusNode: focusNode,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Buscar ou adicionar item...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 14,
                    horizontal: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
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
              );
            },
        optionsViewBuilder: (context, onSelected, options) {
          final List<model.Product> finalOptions = options.toList();

          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxHeight: 300,
                  maxWidth: 340,
                ),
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
    final ScaffoldMessengerState scaffoldMessenger = ScaffoldMessenger.of(
      context,
    );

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
    scaffoldMessenger.hideCurrentSnackBar();
    scaffoldMessenger.showSnackBar(
      SnackBar(
        content: Text('${product.name} adicionado!'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );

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
