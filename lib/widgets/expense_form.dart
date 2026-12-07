import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../constants/icons.dart';
import '../models/database_provider.dart';
import '../models/expense.dart';
import 'app_notification.dart';
import 'package:intl/intl.dart';

class ExpenseForm extends StatefulWidget {
  final bool dialogPresentation;

  const ExpenseForm({super.key, this.dialogPresentation = false});

  @override
  State<ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<ExpenseForm> {
  final categories = <String>[];
  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final provider = context.read<DatabaseProvider>();
    final values = await provider.fetchCategories();
    if (mounted)
      setState(() {
        categories
          ..clear()
          ..addAll(values.map((category) => category.title));
        if (!categories.contains(_initialValue) && categories.isNotEmpty) {
          _initialValue = categories.first;
        }
      });
  }

  final _title = TextEditingController();
  final _amount = TextEditingController();
  DateTime? _date;
  String _initialValue = 'Other expenses';
  bool _saving = false;

  _pickDate() async {
    DateTime? pickedDate = await showDatePicker(
        context: context,
        initialDate: DateTime.now(),
        firstDate: DateTime(2022),
        lastDate: DateTime.now());

    if (pickedDate != null && mounted) {
      setState(() {
        _date = pickedDate;
      });
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<DatabaseProvider>(context, listen: false);
    final size = MediaQuery.sizeOf(context);
    final form = Container(
      height: widget.dialogPresentation ? null : size.height * 0.7,
      padding: const EdgeInsets.all(20.0),
      child: SingleChildScrollView(
        child: Column(
          children: [
            if (widget.dialogPresentation) ...[
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add expense',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Record a cash or manual expense.',
                          style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 18),
            ],
            TextField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Expense title',
                prefixIcon: Icon(Icons.edit_note),
              ),
            ),
            const SizedBox(
              height: 20.0,
            ),
            //amount
            TextField(
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount',
                prefixText: 'KSh ',
                prefixIcon: Icon(Icons.payments_outlined),
              ),
            ),
            const SizedBox(
              height: 20.0,
            ),

            //date picker
            Card(
              child: ListTile(
                leading: const Icon(Icons.calendar_today_outlined),
                title: const Text('Expense date'),
                subtitle: Text(
                    DateFormat('MMMM d, yyyy').format(_date ?? DateTime.now())),
                trailing: const Icon(Icons.edit_calendar_outlined),
                onTap: _pickDate,
              ),
            ),

            const SizedBox(height: 20.0),

            DropdownButtonFormField<String>(
              isExpanded: true,
              menuMaxHeight: 320,
              borderRadius: BorderRadius.circular(16),
              dropdownColor: Theme.of(context).colorScheme.surfaceContainerHigh,
              icon: const Icon(Icons.keyboard_arrow_down_rounded),
              value: (categories.isEmpty
                          ? <String>['Other expenses']
                          : categories)
                      .contains(_initialValue)
                  ? _initialValue
                  : (categories.isEmpty ? 'Other expenses' : categories.first),
              decoration: const InputDecoration(
                labelText: 'Category',
              ),
              items:
                  (categories.isEmpty ? <String>['Other expenses'] : categories)
                      .map((category) => DropdownMenuItem(
                            value: category,
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: Theme.of(context)
                                      .colorScheme
                                      .secondaryContainer,
                                  child: Icon(
                                    icons[category] ?? Icons.category_outlined,
                                    size: 18,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSecondaryContainer,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ))
                      .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _initialValue = value);
              },
            ),

            const SizedBox(
              height: 20.0,
            ),
            if (widget.dialogPresentation)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _addExpenseButton(provider),
                  ),
                ],
              )
            else
              Align(
                alignment: Alignment.centerRight,
                child: _addExpenseButton(provider),
              ),
          ],
        ),
      ),
    );

    if (!widget.dialogPresentation) return form;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 440,
          maxHeight: size.height * 0.85,
        ),
        child: SizedBox(width: size.width * 0.88, child: form),
      ),
    );
  }

  Widget _addExpenseButton(DatabaseProvider provider) => FilledButton.icon(
        onPressed: _saving
            ? null
            : () async {
                final title = _title.text.trim();
                final amount = double.tryParse(_amount.text.trim());
                if (title.isEmpty ||
                    amount == null ||
                    !amount.isFinite ||
                    amount <= 0) {
                  showAppNotification(
                    context,
                    'Enter a title and a valid amount greater than zero.',
                  );
                  return;
                }

                setState(() => _saving = true);
                try {
                  await provider.addExpense(Expense(
                    id: 0,
                    title: title,
                    amount: amount,
                    date: _date ?? DateTime.now(),
                    category: _initialValue.trim().isEmpty
                        ? 'Other expenses'
                        : _initialValue,
                  ));
                  if (mounted) Navigator.of(context).pop();
                } catch (error) {
                  if (mounted) {
                    setState(() => _saving = false);
                    showAppNotification(
                      context,
                      'Could not save expense: $error',
                    );
                  }
                }
              },
        icon: const Icon(Icons.add),
        label: Text(_saving ? 'Saving...' : 'Add'),
      );
}
