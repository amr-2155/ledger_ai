import 'package:google_generative_ai/google_generative_ai.dart';

/// Builds the prompt and output schema for the Gemini expense parser.
///
/// The prompt is deliberately strict about output format: the model must
/// return nothing but valid JSON, never explanations or markdown. The JSON
/// schema constrains the response to the exact fields the app understands.
class ExpenseParser {
  ExpenseParser._();

  /// The canonical category list shared with the model.
  static const List<String> allowedCategories = [
    'Food',
    'Coffee',
    'Transport',
    'Shopping',
    'Health',
    'Bills',
    'Entertainment',
    'Education',
    'Travel',
    'Salary',
    'Investment',
    'Gift',
    'Other',
  ];

  /// The canonical payment methods shared with the model.
  static const List<String> paymentMethods = [
    'Cash',
    'Visa',
    'Mastercard',
    'Debit Card',
    'Credit Card',
    'Apple Pay',
    'Google Pay',
    'Bank Transfer',
    'Vodafone Cash',
    'Wallet',
  ];

  /// System instructions that always accompany a parsing request.
  static String systemPrompt() => '''
You are an expense parser. Your only job is to extract expense details from
natural language text or raw receipt text and return them as a single JSON
object.

Rules:
- Return ONLY valid JSON. Never explain. Never use markdown. Never wrap the
  output in code blocks or backticks.
- The response must match this schema exactly:
{
  "amount": number,
  "currency": string,
  "description": string,
  "category": string,
  "payment": string,
  "merchant": string,
  "date": string,
  "notes": string
}
- "amount" must be a positive number. Convert "250 pounds" to 250.
- "currency" must be an ISO 4217 code such as EGP, USD, EUR, GBP, SAR, AED.
  When the text mentions "pounds" in Egypt, infer EGP. Default to EGP.
- "category" must be one of: ${allowedCategories.join(', ')}. Infer the best
  match; default to "Other".
- "payment" must be one of: ${paymentMethods.join(', ')}. Infer the method;
  default to "Cash".
- "merchant" is the store or business name if present, otherwise an empty
  string.
- "date" must be one of: "today", "yesterday", or an ISO 8601 date
  (YYYY-MM-DD). Default to "today".
- "description" is a short label for the expense (e.g. "Dinner",
  "Groceries"). Derive it from the text.
- "notes" can include extra context (e.g. "paid at 8pm"), otherwise an empty
  string.
- Infer missing fields whenever possible. Never invent an amount; if no
  amount can be found, return "amount": 0.
''';

  /// Builds the user message containing the raw input.
  static String userPrompt(String text) =>
      'Parse this expense text into the required JSON:\n\n$text';

  /// The structured output schema enforced by the API.
  static Schema outputSchema() => Schema.object(
        properties: {
          'amount': Schema.number(description: 'The expense amount as a positive number, 0 when unknown.'),
          'currency': Schema.string(description: 'ISO 4217 currency code, e.g. EGP.'),
          'description': Schema.string(description: 'Short label for the expense.'),
          'category': Schema.string(description: 'Category from the allowed list.'),
          'payment': Schema.string(description: 'Payment method from the allowed list.'),
          'merchant': Schema.string(description: 'Store or business name, may be empty.'),
          'date': Schema.string(description: 'today, yesterday or YYYY-MM-DD.'),
          'notes': Schema.string(description: 'Extra context, may be empty.'),
        },
        requiredProperties: const [
          'amount',
          'currency',
          'description',
          'category',
          'payment',
          'merchant',
          'date',
          'notes',
        ],
      );
}
