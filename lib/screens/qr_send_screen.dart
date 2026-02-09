import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:provider/provider.dart';
import '../providers/shopping_list_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:convert';

class QrSendScreen extends StatelessWidget {
  const QrSendScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ShoppingListProvider>(context, listen: false);
    final jsonString = provider.exportListToJson();

    return Scaffold(
      appBar: AppBar(title: const Text('Compartilhar Lista')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              'Escaneie o código abaixo para importar a lista em outro dispositivo:',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 32),
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: QrImageView(
                  data: jsonString,
                  version: QrVersions.auto,
                  size: 250.0,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  final encodedData = base64Url.encode(utf8.encode(jsonString));
                  final url = 'compras://import?data=$encodedData';
                  Share.share(
                    '🛒 Confira minha lista de compras!\n\n'
                    'Clique no link para importar:\n$url',
                  );
                },
                icon: const Icon(Icons.link),
                label: const Text('Compartilhar como URL'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
