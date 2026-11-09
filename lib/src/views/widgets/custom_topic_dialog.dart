import 'package:flutter/material.dart';
import '../../models/category.dart';
import '../../services/category_catalog_service.dart';

class CustomTopicDialog extends StatefulWidget {
  final String? categoryName;
  final String initialTopic;
  const CustomTopicDialog({
    super.key,
    this.categoryName,
    this.initialTopic = '',
  });
  @override
  State<CustomTopicDialog> createState() => _CustomTopicDialogState();
}

class _CustomTopicDialogState extends State<CustomTopicDialog> {
  final _form = GlobalKey<FormState>();
  final _category = TextEditingController();
  late final _topic = TextEditingController(text: widget.initialTopic);
  @override
  void dispose() {
    _category.dispose();
    _topic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.categoryName == null
          ? 'Adicionar categoria e tema'
          : 'Adicionar tema em ${widget.categoryName}',
    ),
    content: SizedBox(
      width: 500,
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Informe o assunto específico que deseja estudar. Ele será salvo no catálogo e usado para buscar material na web.',
              ),
              const SizedBox(height: 16),
              if (widget.categoryName == null) ...[
                TextFormField(
                  controller: _category,
                  autofocus: true,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    labelText: 'Nome da categoria',
                    hintText: 'Ex.: Astronáutica',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Informe uma categoria'
                      : null,
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _topic,
                autofocus: widget.categoryName != null,
                maxLength: 160,
                decoration: const InputDecoration(
                  labelText: 'Tema específico',
                  hintText: 'Ex.: Propulsão de foguetes',
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Informe o tema que deseja estudar'
                    : null,
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton.icon(
        onPressed: () {
          if (!_form.currentState!.validate()) return;
          Navigator.pop(context, (
            category: widget.categoryName ?? _category.text.trim(),
            topic: _topic.text.trim(),
          ));
        },
        icon: const Icon(Icons.travel_explore),
        label: const Text('Adicionar e buscar'),
      ),
    ],
  );
}

class CatalogSearchDialog extends StatefulWidget {
  final List<Category> categories;
  const CatalogSearchDialog({super.key, required this.categories});
  @override
  State<CatalogSearchDialog> createState() => _CatalogSearchDialogState();
}

class _CatalogSearchDialogState extends State<CatalogSearchDialog> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final query = CategoryCatalogService.normalize(_query);
    final matches = [
      for (final category in widget.categories)
        for (final topic in category.subcategories)
          if (CategoryCatalogService.normalize(
            '${category.name} $topic',
          ).contains(query))
            (category: category, topic: topic),
    ];
    return AlertDialog(
      title: const Text('Encontre seu tema'),
      content: SizedBox(
        width: 560,
        height: MediaQuery.sizeOf(context).height * .55,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                labelText: 'Categoria ou tema',
                hintText: 'Ex.: Python, astronomia, redação...',
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: matches.isEmpty
                  ? const Center(
                      child: Text(
                        'Esse tema ainda não está no catálogo.\nAdicione abaixo para buscar conteúdo específico.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.builder(
                      itemCount: matches.length,
                      itemBuilder: (context, i) {
                        final match = matches[i];
                        return ListTile(
                          leading: Text(
                            match.category.icon,
                            style: const TextStyle(fontSize: 23),
                          ),
                          title: Text(match.topic),
                          subtitle: Text(match.category.name),
                          onTap: () => Navigator.pop(context, (
                            categoryId: match.category.id,
                            topic: match.topic,
                          )),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Fechar'),
        ),
        if (_query.trim().isNotEmpty)
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, (
              categoryId: null,
              topic: _query.trim(),
            )),
            icon: const Icon(Icons.add),
            label: const Text('Adicionar este tema'),
          ),
      ],
    );
  }
}
