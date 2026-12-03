import 'dart:async';
import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'game/coffee_shop_game.dart';
import 'game/shop_simulation_controller.dart';
import 'models/biodata_model.dart';
import 'services/app_update_service.dart';
import 'services/game_api_service.dart';
import 'theme/game_theme.dart';
import 'widgets/hud/game_hud_overlay.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  runApp(const CoffeeShopApp());
}

class CoffeeShopApp extends StatelessWidget {
  const CoffeeShopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Coffee Shop Simulator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: GameTheme.forest, useMaterial3: true),
      home: const BiodataHomeScreen(),
    );
  }
}

class BiodataHomeScreen extends StatefulWidget {
  const BiodataHomeScreen({super.key});

  @override
  State<BiodataHomeScreen> createState() => _BiodataHomeScreenState();
}

class _BiodataHomeScreenState extends State<BiodataHomeScreen> {
  final GameApiService _apiService = GameApiService();
  final AppUpdateService _updateService = AppUpdateService();
  late Future<List<BiodataModel>> _biodataFuture;
  bool _checkingForUpdate = false;
  String? _updateStatus;

  @override
  void initState() {
    super.initState();
    _biodataFuture = _apiService.getBiodataList(category: 'coffee_shop');
    if (kReleaseMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_checkForUpdate());
      });
    }
  }

  @override
  void dispose() {
    _updateService.close();
    super.dispose();
  }

  Future<void> _checkForUpdate() async {
    if (_checkingForUpdate || !mounted) return;
    setState(() {
      _checkingForUpdate = true;
      _updateStatus = null;
    });
    try {
      final update = await _updateService.checkForUpdate();
      if (!mounted) return;
      setState(() {
        _checkingForUpdate = false;
        _updateStatus = update == null
            ? 'Tidak ada update baru yang tersedia.'
            : 'Update tersedia: ${update.title}';
      });
      if (update != null) _showUpdatePrompt(update);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _checkingForUpdate = false;
        _updateStatus = 'Pemeriksaan update gagal: $error';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tidak dapat memeriksa update: $error'),
          action: SnackBarAction(
            label: 'Coba lagi',
            onPressed: () => unawaited(_checkForUpdate()),
          ),
        ),
      );
    }
  }

  void _showUpdatePrompt(AvailableAppUpdate update) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        var downloading = false;
        var progress = 0.0;
        var message = '';
        String? cachedApkPath;
        return StatefulBuilder(
          builder: (context, setDialogState) => PopScope(
            canPop: !downloading,
            child: AlertDialog(
              title: Row(
                children: [
                  const Icon(Icons.system_update_alt_rounded),
                  const SizedBox(width: 8),
                  Expanded(child: Text(update.title)),
                ],
              ),
              content: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 430,
                  maxHeight: MediaQuery.sizeOf(context).height * 0.55,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Update aplikasi tersedia '
                        '(${(update.apkSize / (1024 * 1024)).toStringAsFixed(1)} MB).',
                      ),
                      if (update.releaseNotes.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          update.releaseNotes,
                          maxLines: 8,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (downloading) ...[
                        const SizedBox(height: 12),
                        LinearProgressIndicator(value: progress),
                        const SizedBox(height: 4),
                        Text('${(progress * 100).round()}%'),
                      ],
                      if (message.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          message,
                          style: TextStyle(
                            color: message.startsWith('Gagal')
                                ? Theme.of(context).colorScheme.error
                                : null,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: downloading
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Nanti'),
                ),
                FilledButton.icon(
                  onPressed: downloading
                      ? null
                      : () async {
                          setDialogState(() {
                            downloading = true;
                            message = '';
                          });
                          try {
                            if (cachedApkPath == null) {
                              final apk = await _updateService.downloadUpdate(
                                update,
                                onProgress: (received, total) {
                                  if (total <= 0) return;
                                  setDialogState(
                                    () => progress = (received / total)
                                        .clamp(0.0, 1.0)
                                        .toDouble(),
                                  );
                                },
                              );
                              cachedApkPath = apk.path;
                            }
                            final result = await _updateService
                                .installDownloadedApk(File(cachedApkPath!));
                            if (result == 'permission_required') {
                              setDialogState(() {
                                downloading = false;
                                progress = 1;
                                message =
                                    'Izinkan pemasangan aplikasi dari sumber ini '
                                    'di Pengaturan Android, kembali ke aplikasi, '
                                    'lalu tekan Pasang lagi.';
                              });
                            } else if (result == 'installer_opened') {
                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext);
                              }
                            } else {
                              throw StateError(
                                'Status installer tidak dikenal: $result',
                              );
                            }
                          } catch (error) {
                            setDialogState(() {
                              downloading = false;
                              message =
                                  'Gagal mengunduh atau membuka installer: $error';
                            });
                          }
                        },
                  icon: const Icon(Icons.download_rounded),
                  label: Text(
                    downloading
                        ? 'Mengunduh...'
                        : cachedApkPath == null
                        ? 'Unduh & pasang'
                        : 'Pasang lagi',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _reload() {
    setState(() {
      _biodataFuture = _apiService.getBiodataList(category: 'coffee_shop');
    });
  }

  Future<void> _openCreateDialog() async {
    final nameController = TextEditingController();
    final shopController = TextEditingController();
    final taglineController = TextEditingController();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Buat Profil & Coffee Shop'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Nama Barista'),
              ),
              TextField(
                controller: shopController,
                decoration: const InputDecoration(
                  labelText: 'Nama Coffee Shop',
                ),
              ),
              TextField(
                controller: taglineController,
                decoration: const InputDecoration(labelText: 'Tagline'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameController.text.trim().isEmpty ||
                  shopController.text.trim().isEmpty) {
                return;
              }
              await _apiService.createBiodata({
                'display_name': nameController.text.trim(),
                'business_name': shopController.text.trim(),
                'category_code': 'coffee_shop',
                'tagline': taglineController.text.trim(),
                'initial_cash': 150000,
              });
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (created == true) {
      _reload();
    }
  }

  void _enterGame(BiodataModel item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CoffeeShopGameScreen(initialBiodata: item),
      ),
    ).then((_) => _reload());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GameTheme.espresso,
      appBar: AppBar(
        backgroundColor: GameTheme.forest,
        foregroundColor: Colors.white,
        leadingWidth: 48,
        leading: Padding(
          padding: const EdgeInsets.all(6),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/images/logo_ayubtjan.jpg',
              fit: BoxFit.cover,
            ),
          ),
        ),
        title: const Text('Coffee Shop Simulator'),
        actions: [
          IconButton(
            tooltip: _updateStatus ?? 'Periksa update aplikasi',
            onPressed: _checkingForUpdate
                ? null
                : () => unawaited(_checkForUpdate()),
            icon: _checkingForUpdate
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.system_update_alt_rounded),
          ),
          IconButton(onPressed: _reload, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateDialog,
        backgroundColor: GameTheme.bronze,
        foregroundColor: GameTheme.textDark,
        icon: const Icon(Icons.add),
        label: const Text('Profil Baru'),
      ),
      body: FutureBuilder<List<BiodataModel>>(
        future: _biodataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: GameTheme.bronze),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Gagal memuat data: ${snapshot.error}',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            );
          }

          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Center(
              child: Text(
                'Belum ada biodata Coffee Shop. Tekan Profil Baru.',
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                color: GameTheme.paper,
                child: ListTile(
                  title: Text(
                    '${item.businessName} (${item.displayName})',
                    style: const TextStyle(
                      color: GameTheme.textDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    'Lv.${item.level} - Saldo: ${GameTheme.formatRupiah(item.balance)} - Terjual: ${item.cupsSold} gelas',
                    style: const TextStyle(color: GameTheme.textMuted),
                  ),
                  trailing: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: GameTheme.forest,
                    ),
                    onPressed: () => _enterGame(item),
                    child: const Text('Main'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class CoffeeShopGameScreen extends StatefulWidget {
  final BiodataModel initialBiodata;

  const CoffeeShopGameScreen({super.key, required this.initialBiodata});

  @override
  State<CoffeeShopGameScreen> createState() => _CoffeeShopGameScreenState();
}

class _CoffeeShopGameScreenState extends State<CoffeeShopGameScreen> {
  final GameApiService _apiService = GameApiService();
  late final ShopSimulationController _simulation;
  late final CoffeeShopGame _game;
  late BiodataModel _currentBiodata;
  String _syncStatus = 'Siap';

  @override
  void initState() {
    super.initState();
    _currentBiodata = widget.initialBiodata;
    _simulation = ShopSimulationController(
      biodata: widget.initialBiodata,
      onProgressChanged: (updated) => unawaited(_syncToBackend(updated)),
    );
    _game = CoffeeShopGame(controller: _simulation);
  }

  @override
  void dispose() {
    _simulation.dispose();
    super.dispose();
  }

  Future<void> _syncToBackend(BiodataModel updated) async {
    if (mounted) {
      setState(() {
        _currentBiodata = updated;
        _syncStatus = 'Menyimpan...';
      });
    }
    try {
      await _apiService.updateBiodata(updated.id, {
        'exp': updated.exp,
        'player_exp': updated.exp,
        'cash': updated.cash,
        'balance': updated.balance,
        'qris_balance': updated.qrisBalance,
        'debit_balance': updated.debitBalance,
        'cups_sold': updated.cupsSold,
        'stamina': updated.stamina,
        'is_open': updated.isOpen,
      });
      if (mounted) {
        setState(() => _syncStatus = 'Tersimpan');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _syncStatus = 'Offline: $error');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: GameWidget(game: _game)),
          Positioned.fill(
            child: GameHudOverlay(
              controller: _simulation,
              biodata: _currentBiodata,
              syncStatus: _syncStatus,
              onToggleOpen: _simulation.toggleShopOpen,
              onBackPressed: () => Navigator.of(context).pop(),
              onMovementChanged: _game.setMovementInput,
              onCameraLook: _game.lookCamera,
            ),
          ),
        ],
      ),
    );
  }
}
