import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/database_provider.dart';
import '../models/money_plan_models.dart';

class MoneyPlanMappingScreen extends StatefulWidget {
  const MoneyPlanMappingScreen({super.key});
  static const name = '/money_plan_mapping';
  @override
  State<MoneyPlanMappingScreen> createState() => _MoneyPlanMappingScreenState();
}

class _MoneyPlanMappingScreenState extends State<MoneyPlanMappingScreen> {
  Map<String, String> mappings = {};
  MoneyPlanSettings? allocationPlan;
  bool loading = true;
  DatabaseProvider get db => context.read<DatabaseProvider>();
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    await db.fetchCategories();
    final value = await db.getCategoryMappings();
    final plan = await db.getMoneyPlanSettings(
        DateTime(DateTime.now().year, DateTime.now().month));
    if (mounted)
      setState(() {
        mappings = value;
        allocationPlan = plan;
        loading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    if (loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(title: const Text('Category mapping')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        children: [
          Text(
            'Link each detailed expense category to one broad allocation group. For example, Groceries and Housing & rent can both contribute to Essentials & regular.',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          ...db.categories.map(
            (category) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: mappingTile(category.title),
            ),
          ),
        ],
      ),
    );
  }

  List<String> get allocationOptions => [
        ...MoneyPlanBucket.values.map((bucket) => bucket.name),
        ...?allocationPlan?.customAllocations.keys,
      ];

  String allocationLabel(String key) {
    for (final bucket in MoneyPlanBucket.values) {
      if (bucket.name == key) return bucket.label;
    }
    return key;
  }

  Widget mappingTile(String category) => Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(category,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: allocationOptions.contains(mappings[category])
                    ? mappings[category]
                    : MoneyPlanBucket.mustHaves.name,
                isExpanded: true,
                menuMaxHeight: 320,
                borderRadius: BorderRadius.circular(16),
                dropdownColor:
                    Theme.of(context).colorScheme.surfaceContainerHigh,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                decoration:
                    const InputDecoration(labelText: 'Broad allocation group'),
                items: allocationOptions
                    .map((key) => DropdownMenuItem<String>(
                          value: key,
                          child: Text(allocationLabel(key)),
                        ))
                    .toList(),
                onChanged: (value) async {
                  if (value == null) return;
                  await db.saveCategoryMapping(category, value);
                  if (mounted) setState(() => mappings[category] = value);
                },
              ),
            ],
          ),
        ),
      );
}
