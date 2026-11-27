import 'package:flutter_test/flutter_test.dart';
import 'package:shagun/core/utils/format.dart';
import 'package:shagun/core/utils/meta.dart';

void main() {
  test('rupees uses Indian digit grouping', () {
    expect(rupees(35000), '₹35,000');
    expect(rupees(100000), '₹1,00,000');
  });

  test('parseRegistryCode accepts codes, deep links and urls', () {
    expect(parseRegistryCode('rahul-priya-7k2m'), 'rahul-priya-7k2m');
    expect(parseRegistryCode('shagun://r/Rahul-Priya-7k2m'), 'rahul-priya-7k2m');
    expect(parseRegistryCode('https://shagun.app/r/rahul-priya-7k2m'), 'rahul-priya-7k2m');
    expect(parseRegistryCode('??'), isNull);
  });

  test('default priority follows price', () {
    expect(defaultPriorityFor(35000), 'HIGH');
    expect(defaultPriorityFor(8000), 'MEDIUM');
    expect(defaultPriorityFor(2500), 'LOW');
  });
}
