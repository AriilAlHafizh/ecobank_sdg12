import 'package:supabase_flutter/supabase_flutter.dart';

typedef SetoranSampah = Map<String, dynamic>;

class SetoranRepository {
  final _db = Supabase.instance.client;

  Future<List<SetoranSampah>> list() async {
    return await _db
        .from('setoran_sampah')
        .select('id, jenis_sampah, berat_kg, catatan, tanggal, created_at')
        .order('tanggal', ascending: false)
        .order('id', ascending: false);
  }

  Future<void> add({
    required String jenisSampah,
    required double beratKg,
    required String catatan,
    required String tanggal,
  }) async {
    await _db.from('setoran_sampah').insert({
      'jenis_sampah': jenisSampah,
      'berat_kg': beratKg,
      'catatan': catatan,
      'tanggal': tanggal,
    });
  }

  Future<void> edit({
    required int id,
    required String jenisSampah,
    required double beratKg,
    required String catatan,
    required String tanggal,
  }) async {
    final result = await _db
        .from('setoran_sampah')
        .update({
          'jenis_sampah': jenisSampah,
          'berat_kg': beratKg,
          'catatan': catatan,
          'tanggal': tanggal,
        })
        .eq('id', id)
        .select('id')
        .maybeSingle();
    if (result == null) {
      throw StateError('Data setoran tidak dapat diubah.');
    }
  }

  Future<void> remove(int id) async {
    final result = await _db
        .from('setoran_sampah')
        .delete()
        .eq('id', id)
        .select('id')
        .maybeSingle();
    if (result == null) {
      throw StateError('Data setoran tidak dapat dihapus.');
    }
  }
}
