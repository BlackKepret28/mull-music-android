import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'app.dart';
import 'services/laporan_service.dart';
import 'services/log_service.dart';
import 'services/player_service.dart';
import 'services/ytdlp_service.dart';
import 'settings.dart';

/// Mencatat perubahan keadaan app (latar/depan) dan tekanan memori. Dua hal
/// ini sering jadi petunjuk kenapa pemutar atau notifikasi tiba-tiba hilang.
class _PengamatSiklus with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    LogService.instance.catat('siklus', state.name);
  }

  @override
  void didHaveMemoryPressure() {
    LogService.instance.catat('memori', 'sistem melaporkan tekanan memori');
  }
}

Future<void> main() async {
  // Semua error yang lolos DAN semua print() (termasuk dari paket pihak
  // ketiga, mis. "Error loading artUri" milik audio_service) masuk ke log.
  await runZonedGuarded<Future<void>>(
    _mulai,
    (e, s) => LogService.instance.galat('zona', e, s),
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, baris) {
        parent.print(zone, baris);
        LogService.instance.catat('print', baris);
      },
    ),
  );
}

Future<void> _mulai() async {
  WidgetsFlutterBinding.ensureInitialized();

  await LogService.instance.mulai();
  FlutterError.onError = (d) {
    LogService.instance.catat('flutter', d.exceptionAsString());
    FlutterError.presentError(d);
  };
  PlatformDispatcher.instance.onError = (e, s) {
    LogService.instance.galat('error', e, s);
    return true;
  };
  WidgetsBinding.instance.addObserver(_PengamatSiklus());
  // Versi, perangkat, izin, dan alasan proses sebelumnya berhenti.
  await LaporanService.catatAwal();

  // Panasin shader kaca duluan. Tanpa ini, panel bawah sempat kedip polos
  // di frame-frame pertama.
  await LiquidGlassWidgets.initialize();

  final settings = await AppSettings.muat();

  // YouTube sering berubah, jadi yt-dlp diperbarui lagi kalau sudah lewat
  // seminggu. Dikerjakan di dalam ensureReady, bukan di sini, supaya start
  // app nggak kehalang jaringan.
  YtDlpService.instance
    ..perluUpdateBerkala = settings.ytdlpPerluDiperbarui
    ..onDiperbarui = settings.tandaiYtDlpDiperbarui;

  // Daftarkan pemutar ke sistem supaya notifikasi dan kontrol di layar kunci
  // langsung jalan begitu lagu pertama diputar.
  try {
    await initAudio();
  } catch (e, s) {
    LogService.instance.galat('init', e, s);
  }

  runApp(
    LiquidGlassWidgets.wrap(
      // Turunkan mutu sendiri kalau frame mulai jatuh. HP target (Infinix
      // Note 30, Helio G99) nggak kuat kaca mutu penuh terus-terusan.
      adaptiveQuality: true,
      child: MullApp(settings: settings),
    ),
  );
}
