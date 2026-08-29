import 'package:fl_clash/features/himitsu/gallery/connection_list_view.dart';
import 'package:fl_clash/features/himitsu/gallery/gallery_store.dart';
import 'package:fl_clash/features/himitsu/strings.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';

class GalleryView extends StatelessWidget {
  const GalleryView({super.key});

  void _showComingSoon(BuildContext context, String name) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$name · ${context.himitsu.comingSoon}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = context.himitsu;
    return CommonScaffold(
      title: 'Gallery',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            s.selfHostedTools,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          _GalleryCard(
            icon: Icons.terminal,
            title: s.terminal,
            description: s.terminalDesc,
            color: const Color(0xFF252525),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    const ConnectionListView(type: GalleryProfileType.ssh),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _GalleryCard(
            icon: Icons.folder_open_outlined,
            title: 'AList',
            description: s.alistDesc,
            color: const Color(0xFFCC0000),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    const ConnectionListView(type: GalleryProfileType.alist),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _GalleryCard(
            icon: Icons.add_circle_outline,
            title: s.comingSoon,
            description: s.publicEditionDesc,
            color: Theme.of(context).colorScheme.outline,
            onTap: () => _showComingSoon(context, s.comingSoon),
          ),
        ],
      ),
    );
  }
}

class _GalleryCard extends StatelessWidget {
  const _GalleryCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}
