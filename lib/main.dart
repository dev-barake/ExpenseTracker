import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import './models/database_provider.dart';
import './screens/home_screen.dart';
import './screens/category_screen.dart';
import './screens/expense_screen.dart';
import './screens/all_expenses.dart';
import './screens/money_plan_screen.dart';
import './screens/money_plan_mapping_screen.dart';
import './screens/money_plan_report_screen.dart';
import './screens/mpesa_transactions_screen.dart';
import './theme/app_theme.dart';

void main() {
  runApp(MultiProvider(providers: [
    ChangeNotifierProvider(create: (_) => DatabaseProvider()),
    ChangeNotifierProvider(create: (_) => ThemeController()),
  ], child: const MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: theme.mode,
      initialRoute: HomeScreen.name,
      routes: {
        HomeScreen.name: (_) => const HomeScreen(),
        CategoryScreen.name: (_) => const CategoryScreen(),
        ExpenseScreen.name: (_) => const ExpenseScreen(),
        AllExpenses.name: (_) => const AllExpenses(),
        MoneyPlanScreen.name: (_) => const MoneyPlanScreen(),
        MoneyPlanMappingScreen.name: (_) => const MoneyPlanMappingScreen(),
        MoneyPlanReportScreen.name: (_) => const MoneyPlanReportScreen(),
        MpesaTransactionsScreen.name: (_) => const MpesaTransactionsScreen(),
      },
    );
  }
}
