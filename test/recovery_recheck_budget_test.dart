import 'package:flutter_test/flutter_test.dart';
import 'package:natter/messaging/message_recovery.dart';

void main() {
  test('recovery rechecks are delayed and bounded, not indefinite polling', () {
    final budget = RecoveryRecheckBudget();
    expect(budget.nextDelay, const Duration(seconds: 2));
    budget.consume();
    expect(budget.nextDelay, const Duration(seconds: 4));
    budget.consume();
    expect(budget.nextDelay, const Duration(seconds: 8));
    budget.consume();
    expect(budget.nextDelay, isNull);
    budget.consume();
    expect(budget.nextDelay, isNull);
    budget.reset();
    expect(budget.nextDelay, const Duration(seconds: 2));
  });
}
