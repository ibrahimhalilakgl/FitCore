// P-7.4 – Aynı kodun yeniden okunmasının ayıklanması (AC-7.9)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/utils/visit_utils.dart';

void main() {
  final start = DateTime(2027, 1, 20, 10);

  test('AC-7.9 aynı kod 5 saniye içinde yeniden okunursa yok sayılır', () {
    final debouncer = ScanDebouncer();

    expect(debouncer.shouldProcess('yenifit:member:u1', start), isTrue);
    expect(
      debouncer.shouldProcess(
        'yenifit:member:u1',
        start.add(const Duration(milliseconds: 200)),
      ),
      isFalse,
    );
    expect(
      debouncer.shouldProcess(
        'yenifit:member:u1',
        start.add(const Duration(seconds: 4, milliseconds: 999)),
      ),
      isFalse,
    );
  });

  test('AC-7.9 5 saniye dolunca aynı kod yeniden işlenir', () {
    final debouncer = ScanDebouncer();
    debouncer.shouldProcess('yenifit:member:u1', start);

    expect(
      debouncer.shouldProcess(
        'yenifit:member:u1',
        start.add(const Duration(seconds: 5)),
      ),
      isTrue,
    );
    // Süre son işlenen okumadan sayılır.
    expect(
      debouncer.shouldProcess(
        'yenifit:member:u1',
        start.add(const Duration(seconds: 8)),
      ),
      isFalse,
    );
  });

  test('AC-7.9 farklı kod beklemeden işlenir', () {
    final debouncer = ScanDebouncer();
    debouncer.shouldProcess('yenifit:member:u1', start);

    expect(
      debouncer.shouldProcess(
        'yenifit:member:u2',
        start.add(const Duration(seconds: 1)),
      ),
      isTrue,
    );
    // Araya başka kod girdiği için ilk kod yeniden işlenir.
    expect(
      debouncer.shouldProcess(
        'yenifit:member:u1',
        start.add(const Duration(seconds: 2)),
      ),
      isTrue,
    );
  });
}
