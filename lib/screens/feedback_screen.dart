import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../aksi.dart';
import '../services/laporan_service.dart';
import '../ytdlp.dart';

/// Lapor bug atau kasih saran. Dua jalur: buka formulir GitHub yang sudah
/// terisi (butuh akun GitHub), atau bagikan lewat app lain (WhatsApp, email).
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  static const _repo = '/BlackKepret28/mull-music-android/issues/new';

  final _isi = TextEditingController();
  String _kategori = 'Bug';
  bool _sertakan = true;
  bool _sibuk = false;

  @override
  void dispose() {
    _isi.dispose();
    super.dispose();
  }

  bool _kosong() {
    if (_isi.text.trim().isNotEmpty) return false;
    kabari(context, 'Tulis dulu pesannya.');
    return true;
  }

  Future<void> _bukaGithub() async {
    if (_kosong()) return;
    setState(() => _sibuk = true);
    try {
      final pesan = _isi.text.trim();
      final perangkat = _sertakan ? await LaporanService.ringkasPerangkat() : '';
      final judul = pesan.split('\n').first;
      final uri = Uri.https('github.com', _repo, {
        'title': '[$_kategori] ${judul.length > 70 ? judul.substring(0, 70) : judul}',
        'body': '$pesan\n\n---\n$perangkat',
      });
      await YtDlp.openUrl(uri.toString());
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<String> _laporan() =>
      LaporanService.laporanLengkap(kategori: _kategori, pesan: _isi.text, sertakanLog: _sertakan);

  Future<void> _bagikan() async {
    if (_kosong()) return;
    setState(() => _sibuk = true);
    try {
      await YtDlp.shareText(await _laporan(), title: 'Masukan Mull');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _salin() async {
    if (_kosong()) return;
    await Clipboard.setData(ClipboardData(text: await _laporan()));
    if (mounted) kabari(context, 'Laporan disalin.');
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Kirim masukan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Ceritakan bug yang kamu temui atau saran buat app ini. Makin jelas langkahnya, makin cepat dibenerin.',
            style: tema.bodyMedium,
          ),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Bug', label: Text('Bug')),
              ButtonSegment(value: 'Saran', label: Text('Saran')),
              ButtonSegment(value: 'Lainnya', label: Text('Lainnya')),
            ],
            selected: {_kategori},
            onSelectionChanged: (s) => setState(() => _kategori = s.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _isi,
            minLines: 5,
            maxLines: 10,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'Contoh: notifikasi pemutar nggak muncul setelah aku putar lagu dari Pustaka...',
              border: OutlineInputBorder(),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _sertakan,
            onChanged: (v) => setState(() => _sertakan = v),
            title: const Text('Sertakan info perangkat dan log'),
            subtitle: const Text(
              'Versi app, tipe HP, dan catatan kejadian app. Berguna banget buat melacak bug. Nggak berisi sandi atau akunmu.',
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton(
                onPressed: _sibuk ? null : _bukaGithub,
                child: const Text('Buka di GitHub'),
              ),
              FilledButton.tonal(
                onPressed: _sibuk ? null : _bagikan,
                child: const Text('Bagikan'),
              ),
              OutlinedButton(
                onPressed: _sibuk ? null : _salin,
                child: const Text('Salin'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '"Buka di GitHub" butuh akun GitHub dan hanya membawa info perangkat (tanpa log, karena terlalu panjang). "Bagikan" mengirim laporan lengkap lewat app lain, misalnya WhatsApp.',
            style: tema.bodySmall,
          ),
        ],
      ),
    );
  }
}
