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
  Map<String, MoneyPlanBucket> mappings = {};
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
    if (mounted)
      setState(() {
        mappings = value;
        loading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    if (loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
        appBar: AppBar(title: const Text('Category mapping')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text(
              'Choose which plan bucket each expense category contributes to.',
              style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 20),
          ...db.categories.map((category) => mappingTile(category.title)),
        ]));
  }

  Widget mappingTile(String category) => Card(
      child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          title: Text(category),
          trailing: DropdownButton<MoneyPlanBucket>(
              value: mappings[category] ?? MoneyPlanBucket.mustHaves,
              items: MoneyPlanBucket.values
                  .map((bucket) => DropdownMenuItem(
                      value: bucket, child: Text(bucket.label)))
                  .toList(),
              onChanged: (value) async {
                if (value == null) return;
                await db.saveCategoryMapping(category, value);
                if (mounted) setState(() => mappings[category] = value);
              })));
}
