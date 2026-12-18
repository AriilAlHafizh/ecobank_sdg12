import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'setoran_repository.dart';

class SetoranPage extends StatefulWidget {
  const SetoranPage({super.key});

  @override
  State<SetoranPage> createState() => _SetoranPageState();
}

class _SetoranPageState extends State<SetoranPage> {
  static const List<String> _presetJenis = [
    'Plastik',
    'Kertas & Kardus',
    'Kaca',
    'Logam & Kaleng',
    'Organik',
    'Elektronik',
  ];

  final _repo = SetoranRepository();
  final _searchController = TextEditingController();
  late Future<List<SetoranSampah>> _setoranFuture;
  String _query = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _setoranFuture = _loadList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<SetoranSampah>> _loadList() async {
    try {
      return await _repo.list();
    } catch (error) {
      _showMessage(_formatError(error), isError: true);
      rethrow;
    }
  }

  Future<void> _refresh() async {
    final future = _loadList();
    setState(() => _setoranFuture = future);
    try {
      await future;
    } catch (_) {
      // Error sudah ditampilkan via SnackBar di _loadList.
    }
  }

  void _showMessage(String text, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.primary,
      ),
    );
  }

  String _formatError(Object error) => switch (error) {
    PostgrestException e => e.message,
    AuthException e => e.message,
    StateError e => e.message.toString(),
    _ => 'Permintaan gagal. Periksa koneksi internet dan coba lagi.',
  };

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  double _parseWeight(dynamic raw) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString() ?? '') ?? 0.0;
  }

  Future<bool> _runAction(Future<void> Function() action) async {
    if (_busy) return false;
    setState(() => _busy = true);
    try {
      await action();
      return true;
    } catch (error) {
      if (!mounted) return false;
      _showMessage(_formatError(error), isError: true);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openSetoranSheet({SetoranSampah? item}) async {
    final formKey = GlobalKey<FormState>();
    final isEdit = item != null;

    final jenisController = TextEditingController(
      text: isEdit ? (item['jenis_sampah'] as String? ?? '') : '',
    );
    final beratController = TextEditingController(
      text: isEdit ? _parseWeight(item['berat_kg']).toString() : '',
    );
    final catatanController = TextEditingController(
      text: isEdit ? (item['catatan'] as String? ?? '') : '',
    );
    final initialDateText = isEdit
        ? (item['tanggal'] as String? ?? _formatDate(DateTime.now()))
        : _formatDate(DateTime.now());
    final tanggalController = TextEditingController(text: initialDateText);

    DateTime selectedDate =
        DateTime.tryParse(initialDateText) ?? DateTime.now();
    bool saving = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final bottomInset = MediaQuery.of(context).viewInsets.bottom;
            final colorScheme = Theme.of(context).colorScheme;

            return Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 20),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Icon(
                            isEdit
                                ? Icons.edit_rounded
                                : Icons.recycling_rounded,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            isEdit ? 'Edit Setoran Sampah' : 'Setoran Baru',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: _presetJenis.map((jenis) {
                          final selected =
                              jenisController.text.trim().toLowerCase() ==
                              jenis.toLowerCase();
                          return ChoiceChip(
                            label: Text(jenis),
                            selected: selected,
                            onSelected: saving
                                ? null
                                : (_) => setSheetState(
                                    () => jenisController.text = jenis,
                                  ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: jenisController,
                        enabled: !saving,
                        maxLength: 80,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Jenis sampah',
                          hintText: 'Contoh: Plastik, Kertas & Kardus, Kaleng',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        validator: (v) => (v ?? '').trim().isEmpty
                            ? 'Jenis sampah wajib diisi.'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: beratController,
                              enabled: !saving,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              textInputAction: TextInputAction.next,
                              decoration: const InputDecoration(
                                labelText: 'Berat (kg)',
                                hintText: 'Contoh: 1.5',
                                prefixIcon: Icon(Icons.scale_outlined),
                              ),
                              validator: (v) {
                                final normalized = (v ?? '')
                                    .trim()
                                    .replaceAll(',', '.');
                                final parsed = double.tryParse(normalized);
                                if (parsed == null || parsed <= 0) {
                                  return 'Isi angka > 0';
                                }
                                if (parsed > 10000) {
                                  return 'Maksimal 10000 kg';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: tanggalController,
                              enabled: !saving,
                              readOnly: true,
                              onTap: saving
                                  ? null
                                  : () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate: selectedDate,
                                        firstDate: DateTime(2020),
                                        lastDate: DateTime(2100),
                                      );
                                      if (picked != null) {
                                        setSheetState(() {
                                          selectedDate = picked;
                                          tanggalController.text = _formatDate(
                                            picked,
                                          );
                                        });
                                      }
                                    },
                              decoration: const InputDecoration(
                                labelText: 'Tanggal',
                                prefixIcon: Icon(Icons.calendar_today_outlined),
                              ),
                              validator: (v) => (v ?? '').trim().isEmpty
                                  ? 'Tanggal wajib diisi'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: catatanController,
                        enabled: !saving,
                        maxLength: 1000,
                        maxLines: 3,
                        minLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Catatan',
                          hintText:
                              'Contoh: Botol PET bersih sudah dipisah dari tutupnya',
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: saving
                                  ? null
                                  : () => Navigator.pop(sheetContext, false),
                              child: const Text('Batal'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              onPressed: saving
                                  ? null
                                  : () async {
                                      if (!formKey.currentState!.validate()) {
                                        return;
                                      }
                                      setSheetState(() => saving = true);

                                      final jenis = jenisController.text.trim();
                                      final berat = double.parse(
                                        beratController.text.trim().replaceAll(
                                          ',',
                                          '.',
                                        ),
                                      );
                                      final catatan = catatanController.text
                                          .trim();
                                      final tanggal = tanggalController.text
                                          .trim();

                                      final ok = await _runAction(() async {
                                        if (isEdit) {
                                          await _repo.edit(
                                            id: item['id'] as int,
                                            jenisSampah: jenis,
                                            beratKg: berat,
                                            catatan: catatan,
                                            tanggal: tanggal,
                                          );
                                        } else {
                                          await _repo.add(
                                            jenisSampah: jenis,
                                            beratKg: berat,
                                            catatan: catatan,
                                            tanggal: tanggal,
                                          );
                                        }
                                      });

                                      if (!sheetContext.mounted) return;
                                      if (ok) {
                                        Navigator.pop(sheetContext, true);
                                      } else {
                                        setSheetState(() => saving = false);
                                      }
                                    },
                              icon: saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.check_rounded),
                              label: Text(
                                saving
                                    ? 'Menyimpan...'
                                    : (isEdit ? 'Simpan Perubahan' : 'Simpan'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    jenisController.dispose();
    beratController.dispose();
    catatanController.dispose();
    tanggalController.dispose();

    if (saved == true && mounted) {
      _showMessage(
        isEdit
            ? 'Data setoran berhasil diperbarui.'
            : 'Setoran sampah baru berhasil ditambahkan.',
      );
      await _refresh();
    }
  }

  Future<void> _confirmDelete(SetoranSampah item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: Icon(
          Icons.delete_outline_rounded,
          color: Theme.of(dialog).colorScheme.error,
          size: 32,
        ),
        title: const Text('Hapus data setoran?'),
        content: Text(
          'Setoran "${item['jenis_sampah']}" (${_parseWeight(item['berat_kg']).toStringAsFixed(2)} kg) akan dihapus permanen.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 42),
              backgroundColor: Theme.of(dialog).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    final ok = await _runAction(() => _repo.remove(item['id'] as int));
    if (ok && mounted) {
      _showMessage('Data setoran berhasil dihapus.');
      await _refresh();
    }
  }

  Future<void> _confirmSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Keluar dari akun?'),
        content: const Text(
          'Anda perlu masuk kembali untuk mengakses catatan bank sampah Anda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 42)),
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    await _runAction(() => Supabase.instance.client.auth.signOut());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final userEmail = Supabase.instance.client.auth.currentUser?.email ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.recycling_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'EcoBank SDG12 - 031',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _busy ? null : _refresh,
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: _busy ? null : _confirmSignOut,
          ),
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : () => _openSetoranSheet(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Setoran Baru'),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<List<SetoranSampah>>(
          future: _setoranFuture,
          builder: (context, snap) {
            final allRows = snap.data ?? <SetoranSampah>[];
            final totalBerat = allRows.fold<double>(
              0.0,
              (sum, row) => sum + _parseWeight(row['berat_kg']),
            );

            final filteredRows = _query.isEmpty
                ? allRows
                : allRows.where((item) {
                    final jenis = (item['jenis_sampah'] as String? ?? '')
                        .toLowerCase();
                    final catatan = (item['catatan'] as String? ?? '')
                        .toLowerCase();
                    final tanggal = (item['tanggal'] as String? ?? '')
                        .toLowerCase();
                    return jenis.contains(_query) ||
                        catatan.contains(_query) ||
                        tanggal.contains(_query);
                  }).toList();

            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                // Header ringkasan bank sampah pribadi
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        colorScheme.primary,
                        colorScheme.primary.withValues(alpha: 0.82),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.primary.withValues(alpha: 0.22),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Bank Sampah Pribadi',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (userEmail.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    userEmail,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(
                                        alpha: 0.9,
                                      ),
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              'SDG 12',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _StatTile(
                              label: 'Total Setoran',
                              value: '${allRows.length} kali',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _StatTile(
                              label: 'Total Daur Ulang',
                              value: '${totalBerat.toStringAsFixed(2)} kg',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Kolom pencarian
                TextField(
                  controller: _searchController,
                  onChanged: (value) =>
                      setState(() => _query = value.trim().toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Cari jenis sampah, catatan, atau tanggal...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            tooltip: 'Bersihkan pencarian',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 16),

                if (snap.connectionState != ConnectionState.done)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (snap.hasError)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Icon(
                            Icons.cloud_off_rounded,
                            size: 44,
                            color: colorScheme.error,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Gagal memuat data setoran.',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Periksa koneksi internet lalu tekan tombol di bawah.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: _refresh,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Muat Ulang'),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (allRows.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 40,
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer.withValues(
                                alpha: 0.6,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.recycling_outlined,
                              size: 40,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Belum ada data setoran sampah',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tekan tombol "Setoran Baru" di bawah untuk mulai mencatat daur ulangmu.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (filteredRows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text(
                        'Tidak ada setoran yang cocok dengan "$_query".',
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                    ),
                  )
                else
                  ...filteredRows.map(
                    (item) => _SetoranCard(
                      item: item,
                      beratKg: _parseWeight(item['berat_kg']),
                      busy: _busy,
                      onEdit: () => _openSetoranSheet(item: item),
                      onDelete: () => _confirmDelete(item),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _SetoranCard extends StatelessWidget {
  const _SetoranCard({
    required this.item,
    required this.beratKg,
    required this.busy,
    required this.onEdit,
    required this.onDelete,
  });

  final SetoranSampah item;
  final double beratKg;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  IconData _iconForJenis(String jenis) {
    final lower = jenis.toLowerCase();
    if (lower.contains('plastik')) return Icons.local_drink_outlined;
    if (lower.contains('kertas') || lower.contains('kardus')) {
      return Icons.description_outlined;
    }
    if (lower.contains('kaca') || lower.contains('botol')) {
      return Icons.wine_bar_outlined;
    }
    if (lower.contains('logam') || lower.contains('kaleng')) {
      return Icons.hardware_outlined;
    }
    if (lower.contains('organik') || lower.contains('kompos')) {
      return Icons.eco_outlined;
    }
    if (lower.contains('elektronik')) return Icons.devices_other_outlined;
    return Icons.recycling_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final jenis = item['jenis_sampah'] as String? ?? '';
    final catatan = item['catatan'] as String? ?? '';
    final tanggal = item['tanggal'] as String? ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: theme.copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _iconForJenis(jenis),
              color: colorScheme.primary,
              size: 22,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  jenis,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${beratKg.toStringAsFixed(2)} kg',
                  style: TextStyle(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  size: 13,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Text(
                  tanggal,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          children: [
            const Divider(height: 1),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                catatan.isEmpty ? 'Tidak ada catatan tambahan.' : catatan,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.5,
                  color: catatan.isEmpty ? colorScheme.onSurfaceVariant : null,
                  fontStyle: catatan.isEmpty ? FontStyle.italic : null,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: busy ? null : onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 6),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.error,
                  ),
                  onPressed: busy ? null : onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Hapus'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
