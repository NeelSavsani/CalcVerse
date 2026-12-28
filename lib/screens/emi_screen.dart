import 'dart:math';
import 'package:flutter/material.dart';
import '../widgets/app_drawer.dart';

class EmiScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback toggleTheme;

  const EmiScreen({
    super.key,
    required this.isDark,
    required this.toggleTheme,
  });

  @override
  State<EmiScreen> createState() => _EmiScreenState();
}

class _EmiScreenState extends State<EmiScreen> {
  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController principalController = TextEditingController();
  final TextEditingController rateController = TextEditingController();
  final TextEditingController tenureController = TextEditingController();

  String monthlyEmi = '-';
  String totalAmount = '-';
  String totalInterest = '-';
  bool showResult = false;

  @override
  void dispose() {
    principalController.dispose();
    rateController.dispose();
    tenureController.dispose();
    super.dispose();
  }

  void clearAll() {
    principalController.clear();
    rateController.clear();
    tenureController.clear();

    setState(() {
      monthlyEmi = '-';
      totalAmount = '-';
      totalInterest = '-';
      showResult = false;
    });
  }

  String formatValue(double value) {
    final String formatted = value.toStringAsFixed(2);
    if (formatted.contains('e') || formatted.contains('E')) {
      return formatted;
    }
    return formatted
        .replaceAll(RegExp(r'0+$'), '')
        .replaceAll(RegExp(r'\.$'), '');
  }

  void calculateEMI() {
    FocusScope.of(context).unfocus();

    final double principal = double.tryParse(principalController.text) ?? 0;
    final double annualRate = double.tryParse(rateController.text) ?? 0;
    final double months = double.tryParse(tenureController.text) ?? 0;

    if (principal <= 0 || annualRate <= 0 || months <= 0) {
      setState(() {
        showResult = false;
      });
      return;
    }

    final double monthlyRate = annualRate / 12 / 100;
    final double compound = pow(1 + monthlyRate, months).toDouble();
    final double emi = principal * monthlyRate * compound / (compound - 1);
    final double total = emi * months;
    final double interest = total - principal;

    if (!emi.isFinite || !total.isFinite || !interest.isFinite) {
      setState(() {
        showResult = false;
      });
      return;
    }

    setState(() {
      monthlyEmi = '\u20b9 ${formatValue(emi)}';
      totalAmount = '\u20b9 ${formatValue(total)}';
      totalInterest = '\u20b9 ${formatValue(interest)}';
      showResult = true;
    });
  }

  Widget buildInput({
    required String label,
    required String hint,
    required TextEditingController controller,
    required Color cardColor,
    required Color primaryText,
    required Color secondaryText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: secondaryText,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(18),
          ),
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: TextStyle(
              color: primaryText,
              fontSize: 18,
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: secondaryText),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 18,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget buildResultCard({
    required String title,
    required String value,
    required Color cardColor,
    required Color primaryText,
    required Color secondaryText,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 15,
              color: secondaryText,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: primaryText,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bgColor = isDark ? const Color(0xFF0D1326) : Colors.white;
    final Color cardColor =
        isDark ? const Color(0xFF1A2238) : const Color(0xFFF4F4F4);
    final Color primaryText = isDark ? Colors.white : Colors.black;
    final Color secondaryText =
        isDark ? Colors.grey.shade400 : Colors.grey.shade700;

    return Scaffold(
      key: scaffoldKey,
      backgroundColor: bgColor,
      drawer: const AppDrawer(
        currentRoute: AppDrawer.emiRoute,
      ),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: bgColor,
        automaticallyImplyLeading: false,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () => scaffoldKey.currentState?.openDrawer(),
              icon: Icon(
                Icons.menu,
                color: primaryText,
              ),
            ),
            Expanded(
              child: Text(
                'EMI Calculator',
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: primaryText,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              onPressed: widget.toggleTheme,
              icon: Icon(
                isDark ? Icons.light_mode : Icons.dark_mode,
                color: primaryText,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildInput(
                label: 'Principal Amount (\u20b9)',
                hint: 'e.g. 500000',
                controller: principalController,
                cardColor: cardColor,
                primaryText: primaryText,
                secondaryText: secondaryText,
              ),
              const SizedBox(height: 20),
              buildInput(
                label: 'Annual Interest Rate (%)',
                hint: 'e.g. 8.5',
                controller: rateController,
                cardColor: cardColor,
                primaryText: primaryText,
                secondaryText: secondaryText,
              ),
              const SizedBox(height: 20),
              buildInput(
                label: 'Tenure (Months)',
                hint: 'e.g. 60',
                controller: tenureController,
                cardColor: cardColor,
                primaryText: primaryText,
                secondaryText: secondaryText,
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 58,
                      child: ElevatedButton(
                        onPressed: calculateEMI,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: const Text(
                          'Calculate EMI',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 58,
                    child: ElevatedButton(
                      onPressed: clearAll,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                      ),
                      child: const Text(
                        'AC',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              if (showResult) ...[
                buildResultCard(
                  title: 'Monthly EMI',
                  value: monthlyEmi,
                  cardColor: cardColor,
                  primaryText: primaryText,
                  secondaryText: secondaryText,
                ),
                const SizedBox(height: 16),
                buildResultCard(
                  title: 'Total Amount',
                  value: totalAmount,
                  cardColor: cardColor,
                  primaryText: primaryText,
                  secondaryText: secondaryText,
                ),
                const SizedBox(height: 16),
                buildResultCard(
                  title: 'Total Interest',
                  value: totalInterest,
                  cardColor: cardColor,
                  primaryText: primaryText,
                  secondaryText: secondaryText,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
