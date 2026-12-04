import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:oyuncu_dukkani/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  int ms(DateTime t) => t.millisecondsSinceEpoch;
  final sinir = ReklamServisi.ucretsizOldugu;

  void kanal(Object? Function() cevap) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ReklamServisi.kurulumKanali, (call) async {
      final c = cevap();
      if (c is Exception) throw PlatformException(code: 'x');
      return c;
    });
  }

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ReklamServisi.kurulumKanali, null);
  });

  group('eskiAliciMi (tarih kararı)', () {
    test('sınırdan 1 ms önce → eski alıcı, sınırda ve sonra → değil', () {
      expect(ReklamServisi.eskiAliciMi(ms(sinir) - 1), isTrue);
      expect(ReklamServisi.eskiAliciMi(ms(sinir)), isFalse);
      expect(ReklamServisi.eskiAliciMi(ms(sinir) + 1), isFalse);
    });
    test('ücretli dönemde (Ağustos, geçiş günü öğlen) kuran → eski alıcı', () {
      expect(ReklamServisi.eskiAliciMi(ms(DateTime.utc(2026, 8, 17))), isTrue);
      expect(ReklamServisi.eskiAliciMi(ms(DateTime.utc(2026, 11, 24, 12))), isTrue);
    });
    test('bugün kuran ve geçersiz değer → değil', () {
      expect(ReklamServisi.eskiAliciMi(ms(DateTime.utc(2026, 12, 5))), isFalse);
      expect(ReklamServisi.eskiAliciMi(null), isFalse);
      expect(ReklamServisi.eskiAliciMi(0), isFalse);
    });
  });

  group('eskiAliciAlgila (akış)', () {
    test('eski kurulum → reklamsız ve bayrak yazılır; sonraki açılış bayraktan', () async {
      SharedPreferences.setMockInitialValues({});
      kanal(() => ms(DateTime.utc(2026, 9, 1)));
      await ReklamServisi.eskiAliciAlgila(android: true);
      expect(ReklamServisi.reklamsiz, isTrue);
      final p = await SharedPreferences.getInstance();
      expect(p.getBool(ReklamServisi.eskiAliciAnahtar), isTrue);
      kanal(() => ms(DateTime.utc(2026, 12, 5))); // kanal artık yeni dese de
      await ReklamServisi.eskiAliciAlgila(android: true);
      expect(ReklamServisi.reklamsiz, isTrue);
    });
    test('yeni kurulum → reklamlı, bayrak yok', () async {
      SharedPreferences.setMockInitialValues({});
      kanal(() => ms(DateTime.utc(2026, 12, 5)));
      await ReklamServisi.eskiAliciAlgila(android: true);
      expect(ReklamServisi.reklamsiz, isFalse);
      final p = await SharedPreferences.getInstance();
      expect(p.getBool(ReklamServisi.eskiAliciAnahtar), isNull);
    });
    test('kanal hatası / null → bu oturum reklamsız ama bayrak yazılmaz', () async {
      for (final c in <Object? Function()>[() => Exception('x'), () => null]) {
        SharedPreferences.setMockInitialValues({});
        kanal(c);
        await ReklamServisi.eskiAliciAlgila(android: true);
        expect(ReklamServisi.reklamsiz, isTrue);
        final p = await SharedPreferences.getInstance();
        expect(p.getBool(ReklamServisi.eskiAliciAnahtar), isNull);
      }
    });
    test('iOS → hiç bakılmaz, reklamlı', () async {
      SharedPreferences.setMockInitialValues({ReklamServisi.eskiAliciAnahtar: true});
      await ReklamServisi.eskiAliciAlgila(android: false);
      expect(ReklamServisi.reklamsiz, isFalse);
    });
    test('reklamsızken goster onClosed\'u bir kez hemen çağırır', () {
      ReklamServisi.reklamsiz = true;
      var n = 0;
      ReklamServisi.goster(onClosed: () => n++);
      expect(n, 1);
      ReklamServisi.reklamsiz = false;
    });
  });
}
