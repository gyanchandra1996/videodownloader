import 'package:flutter/material.dart';

class UrlInputCard extends StatelessWidget {
  final TextEditingController controller;
  final String? detectedPlatform;
  final String? errorText;
  final bool isAnalyzing;
  final VoidCallback onPaste;
  final VoidCallback onClear;
  final VoidCallback onAnalyze;
  final ValueChanged<String> onChanged;

  const UrlInputCard({
    super.key,
    required this.controller,
    required this.onPaste,
    required this.onClear,
    required this.onAnalyze,
    required this.onChanged,
    this.detectedPlatform,
    this.errorText,
    this.isAnalyzing = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.link_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Smart URL Analyzer',
                  style: theme.textTheme.titleMedium,
                ),
                const Spacer(),
                if (detectedPlatform != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      detectedPlatform!,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              onChanged: onChanged,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => onAnalyze(),
              decoration: InputDecoration(
                hintText: 'Paste media or YouTube playlist URL...',
                errorText: errorText,
                prefixIcon: const Icon(Icons.public_rounded, size: 20),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        tooltip: 'Clear',
                        onPressed: onClear,
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: isAnalyzing ? null : onPaste,
                  icon: const Icon(Icons.content_paste_rounded, size: 18),
                  label: const Text('Paste URL'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: isAnalyzing ? null : onAnalyze,
                    icon: isAnalyzing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.search_rounded, size: 18),
                    label: Text(isAnalyzing ? 'Analyzing...' : 'Analyze Link'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
