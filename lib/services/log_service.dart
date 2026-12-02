import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Catatan kejadian app, disimpan ke berkas supaya masih ada setelah app
/// ditutup atau crash. Dibaca lewat Pengaturan > Pemutar > Diagnostik, atau
/// ikut terlampir waktu mengirim masukan.
///
/// Yang dicatat: kejadian pemutar (lagu dimuat, URL, sampul, kontrol), error
/// Dart yang lolos, semua `print()`, panggilan ke sisi Android yang gagal atau
/// lambat, unduhan, akun, update, pencarian, dan siklus hidup app. Berkasnya
/// dipangkas kalau lebih dari ~300 KB waktu app dibuka.
class LogService {
  LogService._();
  static final instance = LogService._();

  static const _batasAwal = 300000;
  static const _batasSesi = 600000;

  final _baris = <String>[];
  File? _berkas;
  int _tertulis = 0;

  /// Antrean tulis. Tulisan ke berkas yang jalan bersamaan saling menimpa di
  /// akhir berkas (terbukti di log HP: potongan baris, baris hilang), jadi
  /// dikerjakan satu per satu.
  Future<void> _antre = Future.value();

  Future<void> mulai() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final f = File('${dir.path}/mull-log.txt');
      if (await f.exists() && await f.length() > _batasAwal) await f.delete();
      _berkas = f;
      _tertulis = await f.exists() ? await f.length() : 0;
      catat('app', '--- app dibuka ---');
    } catch (_) {
      // Tanpa berkas, log tetap jalan di memori.
    }
  }

  void catat(String tag, String pesan) {
    final t = DateTime.now().toIso8601String().substring(11, 23);
    final baris = '$t [$tag] $pesan';
    _baris.add(baris);
    if (_baris.length > 800) _baris.removeAt(0);
    final f = _berkas;
    if (f != null && _tertulis < _batasSesi) {
      _tertulis += baris.length + 1;
      _antre = _antre.then<void>((_) async {
        try {
          await f.writeAsString('$baris\n', mode: FileMode.append);
        } catch (_) {}
      });
    }
  }

  /// Catat error lengkap dengan tumpukan pemanggilannya.
  void galat(String tag, Object e, [StackTrace? s]) {
    catat(tag, 'ERROR $e${s == null ? '' : '\n$s'}');
  }

  /// Isi log: sisa sesi sebelumnya + sesi ini (dari berkas), atau memori
  /// kalau berkasnya nggak bisa dibaca. Dibatasi [maks] karakter terakhir.
  Future<String> baca({int maks = 80000}) async {
    await _antre;
    try {
      final f = _berkas;
      if (f != null && await f.exists()) {
        final teks = await f.readAsString();
        return teks.length > maks ? teks.substring(teks.length - maks) : teks;
      }
    } catch (_) {}
    return _baris.join('\n');
  }

  Future<void> hapus() async {
    await _antre;
    _baris.clear();
    _tertulis = 0;
    try {
      await _berkas?.writeAsString('');
    } catch (_) {}
  }
}
