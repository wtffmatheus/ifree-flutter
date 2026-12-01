import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/vaga_model.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/location_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/responsive.dart';

/// Busca de vagas abertas, com texto, categoria e ordenação.
class JobSearchScreen extends ConsumerStatefulWidget {
  /// Categoria vinda do atalho do início (ex.: /freelancer/search?tipo=Barista).
  final String? initialCategory;

  const JobSearchScreen({super.key, this.initialCategory});

  @override
  ConsumerState<JobSearchScreen> createState() => _JobSearchScreenState();
}

enum _Ordem { recentes, proximas }

class _JobSearchScreenState extends ConsumerState<JobSearchScreen> {
  final _searchCtrl = TextEditingController();
  final _location = LocationService();

  late Stream<List<VagaModel>> _vagas;
  late String _categoria = VagaModel.categorias.contains(widget.initialCategory)
      ? widget.initialCategory!
      : 'Todas';
  _Ordem _ordem = _Ordem.recentes;
  UserLocation? _userLocation;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _vagas = ref.read(vagaRepositoryProvider).watchVagasAtivas();
    _searchCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _ordenarPorDistancia() async {
    setState(() {
      _ordem = _Ordem.proximas;
      _locating = true;
    });
    final location = await _location.getCurrentLocation();
    if (!mounted) return;
    setState(() {
      _userLocation = location;
      _locating = false;
      if (location == null) _ordem = _Ordem.recentes;
    });
    if (location == null) {
      AppSnack.info(
        context,
        'Não foi possível usar sua localização. Mostrando as mais recentes.',
      );
    }
  }

  double? _distancia(VagaModel vaga) {
    final u = _userLocation;
    if (u == null || !vaga.hasLocation) return null;
    return _location.distanceInKm(
      fromLat: u.latitude,
      fromLng: u.longitude,
      toLat: vaga.lat!,
      toLng: vaga.lng!,
    );
  }

  List<VagaModel> _filtrar(List<VagaModel> vagas) {
    final busca = _searchCtrl.text.trim().toLowerCase();
    final lista = vagas.where((v) {
      final textoOk =
          busca.isEmpty ||
          v.titulo.toLowerCase().contains(busca) ||
          v.empresa.toLowerCase().contains(busca) ||
          v.local.toLowerCase().contains(busca) ||
          v.tipo.toLowerCase().contains(busca);
      final categoriaOk = _categoria == 'Todas' || v.tipo == _categoria;
      return textoOk && categoriaOk;
    }).toList();

    if (_ordem == _Ordem.proximas && _userLocation != null) {
      lista.sort((a, b) {
        final da = _distancia(a);
        final db = _distancia(b);
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return da.compareTo(db);
      });
    }
    return lista;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return StreamBuilder<List<VagaModel>>(
      stream: _vagas,
      builder: (context, snap) {
        final todas = snap.data ?? const <VagaModel>[];
        final vagas = _filtrar(todas);
        final semCoordenadas =
            _ordem == _Ordem.proximas &&
            _userLocation != null &&
            vagas.where((v) => v.hasLocation).isEmpty;

        return ListView(
          padding: pagePadding(context),
          children: [
            PageHeader(
              title: 'Vagas abertas',
              subtitle: snap.hasData
                  ? (todas.length == 1
                        ? '1 diária disponível agora'
                        : '${todas.length} diárias disponíveis agora')
                  : 'Carregando vagas...',
            ),
            const SizedBox(height: AppSpacing.lg),
            TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Função, empresa ou bairro',
                labelText: 'Buscar vagas',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchCtrl.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpar busca',
                        onPressed: _searchCtrl.clear,
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final c in ['Todas', ...VagaModel.categorias])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c),
                        selected: _categoria == c,
                        onSelected: (_) => setState(() => _categoria = c),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                SegmentedButton<_Ordem>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: _Ordem.recentes,
                      icon: Icon(Icons.schedule_rounded, size: 18),
                      label: Text('Recentes'),
                    ),
                    ButtonSegment(
                      value: _Ordem.proximas,
                      icon: Icon(Icons.near_me_outlined, size: 18),
                      label: Text('Perto de mim'),
                    ),
                  ],
                  selected: {_ordem},
                  onSelectionChanged: (s) {
                    if (s.first == _Ordem.proximas) {
                      _ordenarPorDistancia();
                    } else {
                      setState(() => _ordem = _Ordem.recentes);
                    }
                  },
                ),
                if (_locating)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      semanticsLabel: 'Obtendo localização',
                    ),
                  ),
                if (snap.hasData)
                  Text(
                    vagas.length == 1
                        ? '1 resultado'
                        : '${vagas.length} resultados',
                    style: theme.textTheme.labelMedium,
                  ),
              ],
            ),
            if (semCoordenadas) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Estas vagas não têm localização cadastrada, então a ordem '
                'por distância não se aplica.',
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            if (snap.hasError)
              ErrorState(
                message: 'Não foi possível carregar as vagas.',
                onRetry: () => setState(() {
                  _vagas = ref.read(vagaRepositoryProvider).watchVagasAtivas();
                }),
              )
            else if (!snap.hasData)
              const LoadingCards(count: 3, height: 160)
            else if (vagas.isEmpty)
              EmptyState(
                icon: Icons.search_off_rounded,
                title: todas.isEmpty
                    ? 'Nenhuma vaga aberta agora'
                    : 'Nenhuma vaga com esses filtros',
                message: todas.isEmpty
                    ? 'Volte mais tarde. As vagas aparecem aqui assim que são publicadas.'
                    : 'Tente outra função ou limpe a busca.',
                actionLabel: todas.isEmpty ? null : 'Limpar filtros',
                onAction: todas.isEmpty
                    ? null
                    : () {
                        _searchCtrl.clear();
                        setState(() => _categoria = 'Todas');
                      },
              )
            else
              ResponsiveCardGrid(
                children: [
                  for (final vaga in vagas)
                    JobCard(
                      vaga: vaga,
                      distanceKm: _distancia(vaga),
                      onTap: () => context.go('/freelancer/vaga/${vaga.id}'),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}
