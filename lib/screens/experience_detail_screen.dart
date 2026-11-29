import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/utils/experience_tags.dart';

class ExperienceDetailScreen extends StatelessWidget {
  const ExperienceDetailScreen({super.key, required this.experience});

  final Experience experience;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tags = parseExperienceTags(experience.tags);

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Pengalaman')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(experience.title, style: textTheme.headlineSmall),
            Text(experience.company, style: textTheme.titleMedium),
            Text('${experience.category} • ${experience.period}'),
            const SizedBox(height: 16),
            Text('Deskripsi', style: textTheme.titleMedium),
            Text(experience.description),
            const SizedBox(height: 16),
            Text('Tags', style: textTheme.titleMedium),
            if (tags.isEmpty)
              const Text('Tidak ada tag.')
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [for (final tag in tags) Chip(label: Text(tag))],
              ),
            const SizedBox(height: 16),
            Text('Metadata entri', style: textTheme.titleMedium),
            SelectableText('ID · ${experience.id ?? '—'}'),
            Text('Urutan · ${experience.order}'),
            Text('Jumlah bintang · ${experience.starCount}'),
            Text(
              'Ditandai bintang pada respons API · '
              '${experience.isStarred ? 'Ya' : 'Tidak'}',
            ),
          ],
        ),
      ),
    );
  }
}
