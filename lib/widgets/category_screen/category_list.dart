//import 'package:expense_tracker/models/ex_category.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/database_provider.dart';
import './category_card.dart';

class CategoryList extends StatelessWidget {
  final int? limit;
  final bool scrollable;
  const CategoryList({
    this.limit,
    this.scrollable = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<DatabaseProvider>(
      builder: (_, db, __) {
        //get the categories
        var list = db.categories;
        final visible = limit == null ? list : list.take(limit!).toList();
        return ListView.builder(
            shrinkWrap: true,
            physics: scrollable
                ? const BouncingScrollPhysics()
                : const NeverScrollableScrollPhysics(),
            itemCount: visible.length,
            itemBuilder: (_, i) => Categorycard(visible[i]));
      },
    );
  }
}
