import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/database_provider.dart';

class ExpenseSearch extends StatefulWidget {
  const ExpenseSearch({super.key});

  @override
  State<ExpenseSearch> createState() => _ExpenseSearchState();
}

class _ExpenseSearchState extends State<ExpenseSearch> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<DatabaseProvider>();
    if (_controller.text != provider.searchText) {
      _controller.value = _controller.value.copyWith(
        text: provider.searchText,
        selection: TextSelection.collapsed(offset: provider.searchText.length),
        composing: TextRange.empty,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.read<DatabaseProvider>();
    return TextField(
      controller: _controller,
      onChanged: (value) => provider.searchText = value,
      decoration: const InputDecoration(labelText: 'Search Expense'),
    );
  }
}
