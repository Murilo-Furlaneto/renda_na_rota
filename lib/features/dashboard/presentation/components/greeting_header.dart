import 'package:flutter/material.dart';

class GreetingHeader extends StatelessWidget {
  const GreetingHeader({required this.name, super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final greetingName = name.trim().isEmpty ? 'motorista' : name.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Olá, $greetingName! 👋',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF191C1A),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Confira seus ganhos e despesas do período',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: const Color(0xFF404943),
          ),
        ),
      ],
    );
  }
}
