import 'package:flutter/material.dart';

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(
          Icons.favorite_rounded,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
          size: 30,
        ),
      ),
      const SizedBox(width: 12),
      Text(
        'GLUCOVA',
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold, letterSpacing: 2),
      ),
    ],
  );
}
