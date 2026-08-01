import 'package:flutter/material.dart';

import '../../core/utils/money_formatter.dart';

/// Renders an amount with the correct currency symbol, locale and style.
class MoneyText extends StatelessWidget {
  const MoneyText({
    super.key,
    required this.amount,
    required this.currencyCode,
    this.locale = 'en',
    this.style,
    this.color,
    this.decimalDigits = 2,
  });

  final double amount;
  final String currencyCode;
  final String locale;
  final TextStyle? style;
  final Color? color;
  final int decimalDigits;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveStyle = style ??
        theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700) ??
        const TextStyle();
    return Text(
      MoneyFormatter.format(
        amount,
        currencyCode: currencyCode,
        locale: locale,
        decimalDigits: decimalDigits,
      ),
      style: effectiveStyle.copyWith(color: color ?? effectiveStyle.color),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// A money text that colors itself by sign (expense vs income).
class SignedMoneyText extends StatelessWidget {
  const SignedMoneyText({
    super.key,
    required this.amount,
    required this.currencyCode,
    this.isIncome = false,
    this.locale = 'en',
    this.style,
  });

  final double amount;
  final String currencyCode;
  final bool isIncome;
  final String locale;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = isIncome ? scheme.tertiary : scheme.error;
    return MoneyText(
      amount: amount,
      currencyCode: currencyCode,
      locale: locale,
      style: style,
      color: color,
    );
  }
}
