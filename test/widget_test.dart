import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_customer_cofflow/main.dart';
import 'package:flutter_customer_cofflow/models.dart';

void main() {
  test('Membership reads tier progress and benefits from the server', () {
    final summary = LoyaltySummary.fromJson({
      'lifetime_points': 75,
      'tier': 'silver',
      'next_tier_at': 100,
      'tiers': [
        {'tier': 'silver', 'threshold': 50},
        {
          'tier': 'gold',
          'threshold': 100,
          'discount_percent': '12.50',
          'benefits': [
            {'title': 'Kue ulang tahun', 'description': 'Klaim ke staf'},
          ],
        },
      ],
    });

    expect(summary.progress, 0.5);
    expect(summary.tiers.first.benefits, isEmpty);
    expect(summary.tiers.last.discountPercent, 12.5);
    expect(summary.tiers.last.benefits.single.title, 'Kue ulang tahun');
    expect(summary.tiers.last.benefits.single.description, 'Klaim ke staf');
  });

  test('Membership also reads the format with tiers named by the admin', () {
    final summary = LoyaltySummary.fromJson({
      'points': 75,
      'tier': 'Silver',
      'next_tier': 'Platinum',
      'next_tier_at': 100,
      'tiers': [
        {'id': 1, 'name': 'Silver', 'threshold': 50, 'discount_percent': 5},
        {'id': 2, 'name': 'Platinum', 'threshold': 100, 'discount_percent': 10},
      ],
    });

    expect(summary.lifetimePoints, 75);
    expect(summary.tier, 'silver');
    expect(summary.nextTier, 'Platinum');
    expect(summary.progress, 0.5);
    expect(summary.tiers.map((t) => t.tier), ['silver', 'Platinum']);
  });

  test('Cart quote reads the tier discount and estimated points', () {
    final quote = OrderQuote.fromJson({
      'subtotal': 40000,
      'tier_discount': '5000.00',
      'total': 35000,
      'estimated_points': 2,
    });

    expect(quote.tierDiscount, 5000);
    expect(quote.total, 35000);
    expect(quote.estimatedPoints, 2);
  });

  testWidgets('Shows splash branding when logged out', (WidgetTester tester) async {
    await tester.pumpWidget(const KoncoSpaceApp(loggedIn: false));
    await tester.pump();

    expect(find.text('Konco Space'), findsOneWidget);

    // Drain the splash → login navigation timer so no timers stay pending.
    await tester.pump(const Duration(seconds: 3));
  });
}
