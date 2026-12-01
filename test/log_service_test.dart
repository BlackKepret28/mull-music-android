import 'package:flutter_test/flutter_test.dart';
import 'package:mullmusic/services/log_service.dart';

void main() {
  test('catat menyimpan baris bertag, galat memuat pesan, hapus mengosongkan', () async {
    final log = LogService.instance;
    await log.hapus();
    log.catat('uji', 'halo');
    log.galat('uji', Exception('rusak'));

    final isi = await log.baca();
    expect(isi, contains('[uji] halo'));
    expect(isi, contains('ERROR Exception: rusak'));

    await log.hapus();
    expect(await log.baca(), isEmpty);
  });
}
