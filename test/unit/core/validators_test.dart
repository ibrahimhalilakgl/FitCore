// P-1.4 – Doğrulayıcıların testi (AC-1.6 – AC-1.9, AC-1.16)
import 'package:flutter_test/flutter_test.dart';
import 'package:yenifit/core/utils/validators.dart';

void main() {
  const required = 'Bu alan zorunludur.';

  test('AC-1.6 e-posta: "a@b" hata, "a@b.com" geçerli', () {
    const message = 'Geçerli bir e-posta adresi girin.';
    expect(Validators.email('a@b'), message);
    expect(Validators.email('a b@c.com'), message);
    expect(Validators.email('a@b.com'), isNull);
    expect(Validators.email('  uye@yenifit.com  '), isNull);
    expect(Validators.email(''), required);
    expect(Validators.email(null), required);
  });

  test('AC-1.7 şifre: "abc12" ve "abcdefgh" hata, "abcd1234" geçerli', () {
    const message =
        'Şifre en az 8 karakter olmalı, en az bir harf ve bir rakam '
        'içermelidir.';
    expect(Validators.password('abc12'), message);
    expect(Validators.password('abcdefgh'), message);
    expect(Validators.password('12345678'), message);
    expect(Validators.password('abcd1234'), isNull);
    expect(Validators.password('şifreğ12'), isNull);
    expect(Validators.password(''), required);
  });

  test('AC-1.8 telefon: boş ve 10 hane geçerli, başında 0 olan hata', () {
    const message =
        'Telefon numarasını başında 0 olmadan 10 hane olarak girin.';
    expect(Validators.phone(''), isNull);
    expect(Validators.phone(null), isNull);
    expect(Validators.phone('5321234567'), isNull);
    expect(Validators.phone('05321234567'), message);
    expect(Validators.phone('532123456'), message);
    expect(Validators.phone('532 123 45 67'), message);
  });

  test('AC-1.9 parseDecimal virgül ve noktayı aynı kabul eder', () {
    expect(Validators.parseDecimal('72,5'), 72.5);
    expect(Validators.parseDecimal('72.5'), 72.5);
    expect(Validators.parseDecimal('72,5'), Validators.parseDecimal('72.5'));
    expect(Validators.parseDecimal(' 80 '), 80);
    expect(Validators.parseDecimal('abc'), isNull);
    expect(Validators.parseDecimal('1.234,5'), isNull);
    expect(Validators.parseDecimal('NaN'), isNull);
    expect(Validators.parseDecimal(''), isNull);
  });

  test('AC-1.16 zorunlu alan: boş ve yalnızca boşluk hata', () {
    expect(Validators.requiredField(null), required);
    expect(Validators.requiredField('   '), required);
    expect(Validators.requiredField('Ali'), isNull);
  });

  test('AC-1.16 şifre tekrarı ilk şifreyle aynı olmalıdır', () {
    expect(Validators.confirmPassword('abcd1234', 'abcd1234'), isNull);
    expect(
      Validators.confirmPassword('abcd1235', 'abcd1234'),
      'Şifreler eşleşmiyor.',
    );
    expect(Validators.confirmPassword('', 'abcd1234'), required);
  });

  test('AC-1.16 ad soyad 3–60 karakter olmalıdır', () {
    expect(Validators.fullName('Al'), 'Ad soyad en az 3 karakter olmalıdır.');
    expect(Validators.fullName('Ali Veli'), isNull);
    expect(
      Validators.fullName('a' * 61),
      'En fazla 60 karakter girebilirsiniz.',
    );
    expect(Validators.fullName(''), required);
  });

  test('AC-1.16 sayı aralığı: sınırlar dahil, dışı ve sayı olmayan hata', () {
    const message = 'Değer 30 ile 300 arasında olmalıdır.';
    expect(Validators.numberRange('72,5', 30, 300), isNull);
    expect(Validators.numberRange('30', 30, 300), isNull);
    expect(Validators.numberRange('300', 30, 300), isNull);
    expect(Validators.numberRange('29,9', 30, 300), message);
    expect(Validators.numberRange('abc', 30, 300), message);
    expect(Validators.numberRange('', 30, 300), required);
    expect(Validators.numberRange('', 30, 300, isRequired: false), isNull);
    expect(
      Validators.numberRange('9', 0.5, 2.5),
      'Değer 0,5 ile 2,5 arasında olmalıdır.',
    );
  });

  test('AC-1.16 en fazla ve en az uzunluk', () {
    expect(Validators.maxLength('a' * 200, 200), isNull);
    expect(
      Validators.maxLength('a' * 201, 200),
      'En fazla 200 karakter girebilirsiniz.',
    );
    expect(Validators.maxLength(null, 200), isNull);
    const message = 'Ret nedeni en az 10 karakter olmalıdır.';
    expect(Validators.minLength('kısa', 10, message), message);
    expect(Validators.minLength(null, 10, message), message);
    expect(Validators.minLength('yeterince uzun neden', 10, message), isNull);
  });
}
