import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';
import 'game/coffee_shop_game.dart';
import 'models/biodata_model.dart';
import 'services/game_api_service.dart';

void main() {
  runApp(const CoffeeShopApp());
}

class CoffeeShopApp extends StatelessWidget {
  const CoffeeShopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Coffee Shop Simulator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF6F4E37),
        useMaterial3: true,
      ),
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
                decoration: const InputDecoration(labelText: 'Nama Coffee Shop'),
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
      appBar: AppBar(
        title: const Text('Coffee Shop Simulator'),
        actions: [
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateDialog,
        icon: const Icon(Icons.add),
        label: const Text('Profil Baru'),
      ),
      body: FutureBuilder<List<BiodataModel>>(
        future: _biodataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Gagal memuat data: ${snapshot.error}'),
              ),
            );
          }

          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return const Center(
              child: Text('Belum ada biodata Coffee Shop. Tekan Profil Baru.'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                child: ListTile(
                  title: Text('${item.businessName} (${item.displayName})'),
                  subtitle: Text(
                    'Lv.${item.level} - Saldo: Rp ${item.balance.toStringAsFixed(0)} - Terjual: ${item.cupsSold} gelas',
                  ),
                  trailing: FilledButton(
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

  const CoffeeShopGameScreen({
    super.key,
    required this.initialBiodata,
  });

  @override
  State<CoffeeShopGameScreen> createState() => _CoffeeShopGameScreenState();
}

class _CoffeeShopGameScreenState extends State<CoffeeShopGameScreen> {
  final GameApiService _apiService = GameApiService();
  late final CoffeeShopGame _game;
  String _syncStatus = 'Siap';

  @override
  void initState() {
    super.initState();
    _game = CoffeeShopGame(
      biodata: widget.initialBiodata,
      onProgressChanged: _syncToBackend,
    );
  }

  Future<void> _syncToBackend(BiodataModel updated) async {
    setState(() => _syncStatus = 'Menyimpan...');
    try {
      await _apiService.updateBiodata(updated.id, {
        'exp': updated.exp,
        'player_exp': updated.exp,
        'cash': updated.cash,
        'balance': updated.balance,
        'cups_sold': updated.cupsSold,
        'stamina': updated.stamina,
      });
      if (mounted) {
        setState(() => _syncStatus = 'Tersimpan ke DB');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _syncStatus = 'Gagal simpan');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_game.biodata.businessName),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Center(child: Text(_syncStatus)),
          ),
        ],
      ),
      body: GameWidget(game: _game),
    );
  }
}
