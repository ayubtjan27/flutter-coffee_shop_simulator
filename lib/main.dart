import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'game/coffee_shop_game.dart';
import 'game/shop_simulation_controller.dart';
import 'models/biodata_model.dart';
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
  late Future<List<BiodataModel>> _biodataFuture;

  @override
  void initState() {
    super.initState();
    _biodataFuture = _apiService.getBiodataList(category: 'coffee_shop');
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
            ),
          ),
        ],
      ),
    );
  }
}
