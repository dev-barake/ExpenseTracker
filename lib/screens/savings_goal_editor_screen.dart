import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/database_provider.dart';
import '../models/money_plan_models.dart';
import '../widgets/app_notification.dart';

class SavingsGoalEditorScreen extends StatefulWidget {
  final SavingsGoal? goal;
  const SavingsGoalEditorScreen({super.key, this.goal});
  @override
  State<SavingsGoalEditorScreen> createState() =>
      _SavingsGoalEditorScreenState();
}

class _SavingsGoalEditorScreenState extends State<SavingsGoalEditorScreen> {
  late final TextEditingController name;
  late final TextEditingController target;
  late final TextEditingController description;
  late DateTime targetDate;
  @override
  void initState() {
    super.initState();
    final goal = widget.goal;
    name = TextEditingController(text: goal?.name);
    target = TextEditingController(text: goal?.targetAmount.toString());
    description = TextEditingController(text: goal?.description);
    targetDate =
        goal?.targetDate ?? DateTime.now().add(const Duration(days: 365));
  }

  @override
  void dispose() {
    name.dispose();
    target.dispose();
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: Text(
              widget.goal == null ? 'New savings goal' : 'Edit savings goal')),
      body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: [
            TextField(
                controller: name,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Goal name',
                  prefixIcon: Icon(Icons.flag_outlined),
                )),
            const SizedBox(height: 18),
            TextField(
                controller: target,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Target amount',
                  prefixText: 'KSh ',
                  prefixIcon: Icon(Icons.payments_outlined),
                )),
            const SizedBox(height: 18),
            TextField(
                controller: description,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.notes_outlined),
                )),
            const SizedBox(height: 20),
            Card(
                child: ListTile(
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    title: const Text('Target date'),
                    subtitle: Text(DateFormat.yMMMd().format(targetDate)),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final value = await showDatePicker(
                          context: context,
                          initialDate: targetDate,
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 3650)));
                      if (value != null) setState(() => targetDate = value);
                    })),
            const SizedBox(height: 20),
            ElevatedButton(onPressed: save, child: const Text('Save goal'))
          ]));
  Future<void> save() async {
    final amount = double.tryParse(target.text);
    if (name.text.trim().isEmpty ||
        amount == null ||
        !amount.isFinite ||
        amount <= 0) {
      showAppNotification(
          context, "Enter a goal name and positive target amount.");
      return;
    }
    final db = context.read<DatabaseProvider>();
    final goal = SavingsGoal(
        id: widget.goal?.id,
        name: name.text.trim(),
        targetAmount: amount,
        targetDate: targetDate,
        description: description.text.trim(),
        savedAmount: widget.goal?.savedAmount ?? 0);
    if (widget.goal == null) {
      await db.addSavingsGoal(goal);
    } else {
      await db.updateSavingsGoal(goal);
    }
    if (mounted) Navigator.pop(context, true);
  }
}
