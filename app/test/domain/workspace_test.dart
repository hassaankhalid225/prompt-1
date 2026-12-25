import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/onboarding/domain/roles.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';

void main() {
  test('amounts are read in the format of the person', () {
    int read(NumberStyle style, String typed, [String currency = 'USD']) =>
        Formats(number: style).parseMoney(typed, currency).minor;
    expect(read(NumberStyle.commaPoint, '1,500.5'), 150050);
    expect(read(NumberStyle.pointComma, '1.500,50'), 150050);
    expect(read(NumberStyle.spaceComma, '1 500,50'), 150050);
    expect(read(NumberStyle.apostrophePoint, "1'500"), 150000);
    expect(read(NumberStyle.commaPoint, '1500', 'JPY'), 1500);
    expect(read(NumberStyle.commaPoint, '1.234', 'KWD'), 1234);
    for (final typed in ['', '.5', '5.', '-5', '1.500,50', '1,50', '1..5']) {
      expect(
        () => read(NumberStyle.commaPoint, typed),
        throwsA(AmountProblem.notNumber),
        reason: typed,
      );
    }
  });

  test('an amount in a field reads back as the same amount', () {
    for (final style in NumberStyle.values) {
      final formats = Formats(number: style);
      for (final money in const [
        Money(150000, 'USD'),
        Money(150050, 'USD'),
        Money(1000, 'JPY'),
        Money(1234567, 'KWD'),
      ]) {
        final text = formats.editable(money);
        expect(formats.parseMoney(text, money.currency), money, reason: text);
      }
    }
    expect(const Formats().editable(const Money(150000, 'USD')), '1,500');
  });

  test('the first name of a workspace', () {
    String name(String account, String email) =>
        WorkspaceName.startingFrom(account, email);
    expect(name('Ana Silva', 'ana@example.com'), 'Ana Silva');
    expect(name('', 'ana_silva+work@example.com'), 'ana silva work');
    expect(name('', 'a@example.com'), 'My workspace');
    expect(name('محمد', 'm@example.com'), 'محمد');
    expect(WorkspaceName.isAllowed('Acme <b>'), isFalse);
  });

  test('sixty roles, each with suggestions inside the limits', () {
    expect(suggestedRoles, hasLength(60));
    expect({for (final role in suggestedRoles) role.name}, hasLength(60));
    for (final role in suggestedRoles) {
      expect(role.skills.length, inInclusiveRange(3, 12), reason: role.name);
      expect(role.services.length, inInclusiveRange(1, 6), reason: role.name);
      expect(role.skills.toSet(), hasLength(role.skills.length));
      for (final skill in role.skills) {
        expect(skill.length, lessThanOrEqualTo(FactKind.skill.longest));
      }
    }
    expect(matchingRoles('dev').length, 6);
    expect(matchingRoles(' '), isEmpty);
  });
}
