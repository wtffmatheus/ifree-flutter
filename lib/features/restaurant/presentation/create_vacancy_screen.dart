import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/vaga_model.dart';
import '../../../core/providers/app_providers.dart';
import '../../../core/services/location_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_validators.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/responsive.dart';

/// Publicar uma vaga nova ou editar uma vaga aberta (quando recebe [vagaId]).
class CreateVacancyScreen extends ConsumerStatefulWidget {
  final String? vagaId;

  const CreateVacancyScreen({super.key, this.vagaId});

  @override
  ConsumerState<CreateVacancyScreen> createState() =>
      _CreateVacancyScreenState();
}

class _CreateVacancyScreenState extends ConsumerState<CreateVacancyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloCtrl = TextEditingController();
  final _localCtrl = TextEditingController();
  final _valorCtrl = TextEditingController();
  final _qtdCtrl = TextEditingController(text: '1');
  final _descCtrl = TextEditingController();
  final _dataCtrl = TextEditingController();
  final _inicioCtrl = TextEditingController();
  final _fimCtrl = TextEditingController();

  String _tipo = VagaModel.categorias.first;
  DateTime? _data;
  TimeOfDay? _inicio;
  TimeOfDay? _fim;
  double? _lat;
  double? _lng;
  bool _localizando = false;
  bool _saving = false;
  bool _loading = false;
  String _empresaNome = '';

  bool get _editando => widget.vagaId != null;

  @override
  void initState() {
    super.initState();
    if (_editando) _carregar();
    for (final c in [_tituloCtrl, _localCtrl, _valorCtrl, _qtdCtrl]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    for (final c in [
      _tituloCtrl,
      _localCtrl,
      _valorCtrl,
      _qtdCtrl,
      _descCtrl,
      _dataCtrl,
      _inicioCtrl,
      _fimCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _carregar() async {
    setState(() => _loading = true);
    final vaga = await ref
        .read(vagaRepositoryProvider)
        .getVagaById(widget.vagaId!);
    if (!mounted) return;
    if (vaga != null) {
      _tituloCtrl.text = vaga.titulo;
      _localCtrl.text = vaga.local;
      _valorCtrl.text = vaga.valor;
      _qtdCtrl.text = '${vaga.quantidade}';
      _descCtrl.text = vaga.descricao;
      _tipo = VagaModel.categorias.contains(vaga.tipo) ? vaga.tipo : 'Outro';
      _data = VagaModel.parseData(vaga.data);
      _dataCtrl.text = _data == null ? '' : vaga.data;
      final h = RegExp(
        r'(\d{1,2}):(\d{2}).*?(\d{1,2}):(\d{2})',
      ).firstMatch(vaga.horario);
      if (h != null) {
        _inicio = TimeOfDay(
          hour: int.parse(h.group(1)!),
          minute: int.parse(h.group(2)!),
        );
        _fim = TimeOfDay(
          hour: int.parse(h.group(3)!),
          minute: int.parse(h.group(4)!),
        );
        _inicioCtrl.text = _hora(_inicio!);
        _fimCtrl.text = _hora(_fim!);
      }
      _lat = vaga.lat;
      _lng = vaga.lng;
      _empresaNome = vaga.empresa;
    }
    setState(() => _loading = false);
  }

  String _hora(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  String _dataTexto(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  String get _horario =>
      _inicio == null || _fim == null ? '' : '${_hora(_inicio!)} às ${_hora(_fim!)}';

  Future<void> _escolherData() async {
    final hoje = DateUtils.dateOnly(DateTime.now());
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data != null && !_data!.isBefore(hoje) ? _data! : hoje,
      firstDate: hoje,
      lastDate: hoje.add(const Duration(days: 365)),
      helpText: 'Data da diária',
    );
    if (escolhida == null) return;
    setState(() {
      _data = escolhida;
      _dataCtrl.text = _dataTexto(escolhida);
    });
  }

  Future<void> _escolherHora(bool inicio) async {
    final atual = inicio ? _inicio : _fim;
    final escolhida = await showTimePicker(
      context: context,
      initialTime:
          atual ??
          (inicio
              ? const TimeOfDay(hour: 18, minute: 0)
              : const TimeOfDay(hour: 23, minute: 0)),
      helpText: inicio ? 'Início' : 'Término',
    );
    if (escolhida == null) return;
    setState(() {
      if (inicio) {
        _inicio = escolhida;
        _inicioCtrl.text = _hora(escolhida);
      } else {
        _fim = escolhida;
        _fimCtrl.text = _hora(escolhida);
      }
    });
  }

  Future<void> _usarLocalizacao() async {
    setState(() => _localizando = true);
    final loc = await LocationService().getCurrentLocation();
    if (!mounted) return;
    setState(() {
      _localizando = false;
      if (loc != null) {
        _lat = loc.latitude;
        _lng = loc.longitude;
      }
    });
    if (loc == null) {
      AppSnack.info(
        context,
        'Não foi possível obter a localização. A vaga funciona sem ela.',
      );
    }
  }

  Future<void> _salvar() async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null || !_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final repo = ref.read(vagaRepositoryProvider);
    final valor = AppValidators.normalizeMoney(_valorCtrl.text);
    final quantidade = int.parse(_qtdCtrl.text.trim());

    try {
      if (_editando) {
        await repo.atualizarVaga(
          vagaId: widget.vagaId!,
          data: {
            'titulo': _tituloCtrl.text.trim(),
            'tipo': _tipo,
            'local': _localCtrl.text.trim(),
            'valor': valor,
            'data': _dataCtrl.text,
            'horario': _horario,
            'descricao': _descCtrl.text.trim(),
            'quantidade': quantidade,
            'lat': _lat,
            'lng': _lng,
          },
        );
      } else {
        final perfil =
            await ref.read(authRepositoryProvider).getUserData(user.uid) ?? {};
        final empresa =
            (perfil['companyName'] ?? perfil['name'] ?? user.displayName ?? '')
                .toString()
                .trim();
        await repo.criarVaga(
          titulo: _tituloCtrl.text,
          empresa: empresa.isEmpty ? 'Empresa' : empresa,
          empresaId: user.uid,
          tipo: _tipo,
          local: _localCtrl.text,
          valor: valor,
          data: _dataCtrl.text,
          horario: _horario,
          descricao: _descCtrl.text,
          quantidade: quantidade,
          lat: _lat,
          lng: _lng,
        );
      }
      if (!mounted) return;
      AppSnack.success(
        context,
        _editando ? 'Alterações salvas.' : 'Vaga publicada.',
      );
      context.go('/company');
    } catch (_) {
      if (mounted) {
        AppSnack.error(
          context,
          _editando
              ? 'Não foi possível salvar as alterações.'
              : 'Não foi possível publicar a vaga.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  VagaModel get _preview => VagaModel(
    id: '',
    titulo: _tituloCtrl.text.trim().isEmpty
        ? 'Título da vaga'
        : _tituloCtrl.text.trim(),
    empresa: _empresaNome.isEmpty
        ? (ref.read(currentUserDataProvider).value?['companyName'] ??
            ref.read(currentUserDataProvider).value?['name']?.toString() ??
              'Sua empresa')
        : _empresaNome,
    empresaId: '',
    tipo: _tipo,
    local: _localCtrl.text.trim().isEmpty ? 'Local' : _localCtrl.text.trim(),
    valor: AppValidators.money(_valorCtrl.text) == null
        ? AppValidators.normalizeMoney(_valorCtrl.text)
        : '',
    data: _dataCtrl.text,
    horario: _horario,
    descricao: '',
    quantidade: int.tryParse(_qtdCtrl.text) ?? 1,
    lat: null,
    lng: null,
    status: 'ativa',
    createdAt: null,
    updatedAt: null,
  );

  @override
  Widget build(BuildContext context) {
    ref.watch(currentUserDataProvider); // atualiza o nome na prévia
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final title = _editando ? 'Editar vaga' : 'Publicar vaga';

    final Widget body = _loading
        ? const Padding(
            padding: EdgeInsets.all(16),
            child: LoadingCards(count: 3),
          )
        : ListView(
            padding: pagePadding(context),
            children: [
              if (!_editando)
                const PageHeader(
                  title: 'Publicar vaga',
                  subtitle:
                      'Quanto mais claro o anúncio, mais certeiras as candidaturas.',
                ),
              if (!_editando) const SizedBox(height: AppSpacing.lg),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: _form()),
                    const SizedBox(width: AppSpacing.xl),
                    Expanded(flex: 2, child: _previewPanel()),
                  ],
                )
              else
                _form(),
            ],
          );

    if (!_editando) return body;

    return Scaffold(
      appBar: AppBar(leading: const BackTo('/company'), title: Text(title)),
      body: body,
    );
  }

  Widget _previewPanel() {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Como os freelancers vão ver', style: theme.textTheme.titleSmall),
        const SizedBox(height: AppSpacing.md),
        ExcludeSemantics(
          child: IgnorePointer(child: JobCard(vaga: _preview, onTap: () {})),
        ),
      ],
    );
  }

  Widget _form() {
    final theme = Theme.of(context);
    const gap = SizedBox(height: 14);

    Widget pair(Widget a, Widget b) => LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 480) {
          return Column(children: [a, gap, b]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: a),
            const SizedBox(width: 14),
            Expanded(child: b),
          ],
        );
      },
    );

    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('O trabalho', style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            TextFormField(
              controller: _tituloCtrl,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Título da vaga',
                hintText: 'Garçom para evento de sábado',
              ),
              validator: (v) => AppValidators.minLength(
                v,
                4,
                message: 'Escreva um título com pelo menos 4 letras.',
              ),
            ),
            gap,
            DropdownButtonFormField<String>(
              initialValue: _tipo,
              decoration: const InputDecoration(labelText: 'Função'),
              items: [
                for (final c in VagaModel.categorias)
                  DropdownMenuItem(value: c, child: Text(c)),
              ],
              onChanged: (v) => setState(() => _tipo = v ?? _tipo),
            ),
            gap,
            TextFormField(
              controller: _descCtrl,
              minLines: 3,
              maxLines: 6,
              maxLength: 600,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Descrição',
                hintText:
                    'Tarefas, traje, se tem refeição no local, experiência desejada...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 10),
            Text('Quando e onde', style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            TextFormField(
              controller: _dataCtrl,
              readOnly: true,
              onTap: _escolherData,
              decoration: const InputDecoration(
                labelText: 'Data',
                hintText: 'Escolha no calendário',
                suffixIcon: Icon(Icons.event_rounded),
              ),
              validator: (v) =>
                  (v ?? '').isEmpty ? 'Escolha a data da diária.' : null,
            ),
            gap,
            pair(
              TextFormField(
                controller: _inicioCtrl,
                readOnly: true,
                onTap: () => _escolherHora(true),
                decoration: const InputDecoration(
                  labelText: 'Início',
                  suffixIcon: Icon(Icons.schedule_rounded),
                ),
                validator: (v) =>
                    (v ?? '').isEmpty ? 'Informe o horário de início.' : null,
              ),
              TextFormField(
                controller: _fimCtrl,
                readOnly: true,
                onTap: () => _escolherHora(false),
                decoration: const InputDecoration(
                  labelText: 'Término',
                  suffixIcon: Icon(Icons.schedule_rounded),
                ),
                validator: (v) =>
                    (v ?? '').isEmpty ? 'Informe o horário de término.' : null,
              ),
            ),
            gap,
            TextFormField(
              controller: _localCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Endereço ou bairro',
                hintText: 'Rua XV de Novembro, 100, Centro, Sorocaba',
              ),
              validator: (v) => AppValidators.requiredText(
                v,
                message: 'Informe onde será o trabalho.',
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _localizando ? null : _usarLocalizacao,
                icon: _localizando
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        _lat != null
                            ? Icons.check_circle_rounded
                            : Icons.my_location_rounded,
                        size: 18,
                      ),
                label: Text(
                  _lat != null
                      ? 'Localização salva (ordena por distância)'
                      : 'Usar minha localização atual (opcional)',
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text('Pagamento', style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            pair(
              TextFormField(
                controller: _valorCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Valor da diária',
                  prefixText: 'R\$ ',
                  hintText: '150,00',
                ),
                validator: AppValidators.money,
              ),
              TextFormField(
                controller: _qtdCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Quantas pessoas',
                ),
                validator: AppValidators.positiveInt,
              ),
            ),
            const SizedBox(height: 24),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 12,
              runSpacing: 12,
              children: [
                OutlinedButton(
                  onPressed: _saving ? null : () => context.go('/company'),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: _saving ? null : _salvar,
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : Text(_editando ? 'Salvar alterações' : 'Publicar vaga'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
