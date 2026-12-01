import '../ytdlp.dart';
import 'log_service.dart';
import 'update_service.dart';

/// Bahan laporan buat Diagnostik dan Masukan: versi, perangkat, log app, dan
/// log sistem Android yang sudah disaring.
class LaporanService {
  LaporanService._();

  static Future<String> ringkasPerangkat() async {
    final b = StringBuffer();
    try {
      b.writeln('Versi: ${await UpdateService.instance.versiLengkap()}');
    } catch (_) {}
    try {
      final d = await YtDlp.diagNotifikasi();
      b.writeln('Perangkat: ${d['perangkat']} (Android SDK ${d['sdk']})');
    } catch (_) {}
    return b.toString().trim();
  }

  /// Dicatat tiap app dibuka: versi, perangkat, izin, dan KENAPA proses
  /// sebelumnya berhenti (crash, macet, dibunuh sistem karena memori, dst.).
  static Future<void> catatAwal() async {
    final log = LogService.instance;
    try {
      log.catat('app', (await ringkasPerangkat()).replaceAll('\n', ' | '));
    } catch (_) {}
    try {
      log.catat('app', 'izin notifikasi=${await YtDlp.hasNotificationPermission()}');
    } catch (_) {}
    try {
      final sebelumnya = await YtDlp.exitInfo();
      if (sebelumnya.isNotEmpty) {
        log.catat('app', 'riwayat berhentinya proses (terbaru dulu):\n${sebelumnya.join('\n')}');
      }
    } catch (_) {}
  }

  static Future<String> laporanLengkap({String? kategori, String? pesan, bool sertakanLog = true}) async {
    final b = StringBuffer('== Laporan Mull ==\n');
    if (kategori != null) b.writeln('Jenis: $kategori');
    if (pesan != null && pesan.trim().isNotEmpty) {
      b
        ..writeln('\nPesan:')
        ..writeln(pesan.trim())
        ..writeln();
    }
    b.writeln(await ringkasPerangkat());
    if (sertakanLog) {
      b
        ..writeln('\n== Log app ==')
        ..writeln(await LogService.instance.baca(maks: 60000))
        ..writeln('\n== Log sistem (disaring) ==');
      try {
        b.writeln(await YtDlp.getLogcat());
      } catch (e) {
        b.writeln('(gagal membaca log sistem: $e)');
      }
    }
    final s = b.toString();
    return s.length > 150000 ? s.substring(s.length - 150000) : s;
  }
}
