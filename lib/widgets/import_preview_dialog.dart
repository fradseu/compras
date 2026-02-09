import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../models/import_item.dart';

class ImportPreviewDialog extends StatefulWidget {
  final List<ImportedItem> items;
  final Future<void> Function(ImportedItem item)? onProcessItem;

  const ImportPreviewDialog({
    super.key,
    required this.items,
    this.onProcessItem,
  });

  @override
  State<ImportPreviewDialog> createState() => _ImportPreviewDialogState();
}

class _ImportPreviewDialogState extends State<ImportPreviewDialog> {
  int _processingIndex =
      -1; // -1: Not started, 0..N: Processing item i, N: Finished
  double _itemProgress = 0.0;
  bool _isFinished = false;

  Future<void> _startImportAnimation(bool shouldConfirm) async {
    final random = Random();

    for (int i = 0; i < widget.items.length; i++) {
      if (mounted) {
        setState(() {
          _processingIndex = i;
          _itemProgress = 0.0;
        });
      }

      // Animation duration: 500ms to 1300ms (0.5s to 1.3s)
      final double totalItemDurationMs = 500.0 + random.nextDouble() * 800.0;
      const int steps = 20; // 20 steps is enough for 1s range
      final int stepDelay = totalItemDurationMs ~/ steps;

      for (int s = 1; s <= steps; s++) {
        await Future.delayed(Duration(milliseconds: stepDelay));
        if (mounted) {
          setState(() {
            _itemProgress = s / steps;
          });
        }
      }

      // At the end of EACH item animation, if confirming, trigger the real process
      if (shouldConfirm && widget.onProcessItem != null) {
        await widget.onProcessItem!(widget.items[i]);
      }
    }

    if (mounted) {
      setState(() {
        _isFinished = true;
        _processingIndex = widget.items.length;
      });

      await Future.delayed(const Duration(seconds: 3));

      if (mounted) {
        Navigator.pop(context, shouldConfirm);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      title: Text(_isFinished ? 'Tudo pronto! ✨' : 'Importando Itens'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!_isFinished && _processingIndex == -1)
              Text(
                '${widget.items.length} itens encontrados:',
                style: const TextStyle(fontWeight: FontWeight.bold),
              )
            else if (_isFinished)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Lista importada com sucesso!\nO modal fechará em instantes.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.4,
              ),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: widget.items.length,
                itemBuilder: (context, index) {
                  final item = widget.items[index];
                  final isDone = index < _processingIndex;
                  final isProcessing = index == _processingIndex;
                  final isWaiting =
                      index > _processingIndex && _processingIndex != -1;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isDone ||
                                      (_isFinished &&
                                          index < widget.items.length)
                                  ? Icons.check_circle
                                  : isProcessing
                                  ? Icons.sync
                                  : Icons.circle_outlined,
                              size: 18,
                              color: isDone || _isFinished
                                  ? Colors.green
                                  : isProcessing
                                  ? const Color(0xFF6750A4)
                                  : Colors.grey.shade400,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${item.name} (${item.quantity}x)',
                                style: TextStyle(
                                  color: isWaiting
                                      ? Colors.grey
                                      : Colors.black87,
                                  fontWeight: isProcessing
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                            if (isDone ||
                                (_isFinished && index < widget.items.length))
                              const Text(
                                'OK',
                                style: TextStyle(
                                  color: Colors.green,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                          ],
                        ),
                        if (isProcessing) ...[
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: _itemProgress,
                              minHeight: 6,
                              backgroundColor: Colors.grey.shade100,
                              color: const Color(0xFF6750A4),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: _processingIndex != -1
          ? []
          : [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('CANCELAR'),
              ),

              FilledButton(
                onPressed: () => _startImportAnimation(true),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF6750A4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                child: const Text('CONFIRMAR'),
              ),
            ],
    );
  }
}
