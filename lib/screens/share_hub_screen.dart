import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../utils/import_helper.dart';
import '../providers/shopping_list_provider.dart';
import '../providers/toast_provider.dart';
import '../models/import_item.dart';
import '../widgets/custom_header.dart';
import 'qr_receive_screen.dart';
import 'qr_send_screen.dart';
import '../widgets/import_preview_dialog.dart';

class ShareHubScreen extends StatefulWidget {
  final String? initialData;
  const ShareHubScreen({super.key, this.initialData});

  @override
  State<ShareHubScreen> createState() => _ShareHubScreenState();
}

class _ShareHubScreenState extends State<ShareHubScreen> {
  final TextEditingController _pasteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleValidationWithData(widget.initialData!);
      });
    }
  }

  void _handleValidation() {
    _handleValidationWithData(_pasteController.text.trim());
  }

  void _handleValidationWithData(String input) {
    if (input.isEmpty) return;

    final processedData = ImportHelper.processImportInput(input);
    if (processedData != null &&
        ImportHelper.validateDecodedData(processedData)) {
      final items = _parseImportedItems(processedData);
      if (items.isNotEmpty) {
        _showImportPreviewDialog(context, items);
      }
    } else {
      context.read<ToastProvider>().error('Código ou link inválido!');
    }
  }

  List<ImportedItem> _parseImportedItems(String jsonString) {
    final List<ImportedItem> items = [];
    try {
      final data = jsonDecode(jsonString) as List;
      for (final item in data.skip(1)) {
        if (item is Map && item['name'] != null) {
          items.add(
            ImportedItem(
              name: item['name'],
              quantity: item['desiredQuantity'] ?? 1,
              category: item['category'],
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error parsing imported items: $e');
    }
    return items;
  }

  void _showImportPreviewDialog(
    BuildContext context,
    List<ImportedItem> items,
  ) async {
    final provider = Provider.of<ShoppingListProvider>(context, listen: false);

    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ImportPreviewDialog(
        items: items,
        onProcessItem: (item) async {
          await provider.importItems([item]);
          await provider.syncMasterProducts([item]);
        },
      ),
    );

    if (context.mounted) {
      _pasteController.clear();
      // The individual success/failure is handled by the provider or toast
      // But we can show one final success message if needed,
      // though the toast might already be triggered inside.
    }
  }

  void _shareList() async {
    final provider = context.read<ShoppingListProvider>();
    final jsonString = provider.exportListToJson();
    const baseUrl = 'https://meuprojeto.com/import?data=';
    final shareUrl = '$baseUrl${ImportHelper.encodeBase64(jsonString)}';

    await Share.share(
      'Confira minha lista de compras: $shareUrl',
      subject: 'Minha Lista de Compras',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          const CustomHeader(title: 'Compartilhamento'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Importar Lista',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1D1B20),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        TextField(
                          controller: _pasteController,
                          decoration: InputDecoration(
                            hintText: 'Cole o link ou código aqui...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: Colors.grey.shade300,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: Colors.grey.shade300,
                              ),
                            ),
                            prefixIcon: const Icon(
                              Icons.link,
                              color: Color(0xFF6750A4),
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade50,
                          ),
                          maxLines: 3,
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _handleValidation,
                            icon: const Icon(Icons.check_circle_outline),
                            label: const Text('Validar e Importar'),
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF6750A4),
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  const Text(
                    'Ações Rápidas',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1D1B20),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _ActionCard(
                          icon: Icons.qr_code_scanner_rounded,
                          label: 'Ler QR\nLista',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const QrReceiveScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ActionCard(
                          icon: Icons.qr_code_rounded,
                          label: 'Exibir QR\nLista',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const QrSendScreen(),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _ActionCard(
                          icon: Icons.send_rounded,
                          label: 'Enviar\nLink',
                          onTap: _shareList,
                        ),
                      ),
                    ],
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

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF6750A4).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: const Color(0xFF6750A4), size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF49454F),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
