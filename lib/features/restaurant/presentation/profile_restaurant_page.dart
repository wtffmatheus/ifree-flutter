import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/image_upload_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_validators.dart';
import '../../../core/widgets/account_card.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/responsive.dart';

/// Perfil do estabelecimento: dados que aparecem para os freelancers.
class ProfileRestaurantPage extends ConsumerStatefulWidget {
  const ProfileRestaurantPage({super.key});

  @override
  ConsumerState<ProfileRestaurantPage> createState() =>
      _ProfileRestaurantPageState();
}

class _ProfileRestaurantPageState extends ConsumerState<ProfileRestaurantPage> {
  final _formKey = GlobalKey<FormState>();
  final _nomeCtrl = TextEditingController();
  final _responsavelCtrl = TextEditingController();
  final _telefoneCtrl = TextEditingController();
  final _enderecoCtrl = TextEditingController();
  final _tipoCtrl = TextEditingController();
  final _descricaoCtrl = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _uploading = false;
  String? _photoUrl;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _nomeCtrl,
      _responsavelCtrl,
      _telefoneCtrl,
      _enderecoCtrl,
      _tipoCtrl,
      _descricaoCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final d =
          await ref.read(authRepositoryProvider).getUserData(user.uid) ?? {};
      _nomeCtrl.text =
          (d['companyName'] ?? d['name'] ?? user.displayName ?? '').toString();
      _responsavelCtrl.text =
          (d['responsibleName'] ?? d['responsible'] ?? '').toString();
      _telefoneCtrl.text = (d['phone'] ?? '').toString();
      _enderecoCtrl.text = (d['address'] ?? d['city'] ?? '').toString();
      _tipoCtrl.text = (d['establishmentType'] ?? d['type'] ?? '').toString();
      _descricaoCtrl.text = (d['description'] ?? '').toString();
      _photoUrl = d['photoUrl']?.toString();
    } catch (_) {
      if (mounted) AppSnack.error(context, 'Não foi possível carregar o perfil.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _trocarFoto() async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null) return;
    setState(() => _uploading = true);
    try {
      final foto = await ImageUploadService().pickAndUploadProfileImage(
        uid: user.uid,
      );
      if (foto == null) return;
      await ref.read(authRepositoryProvider).updateUserData(user.uid, {
        'photoUrl': foto,
      });
      if (!mounted) return;
      setState(() => _photoUrl = foto);
      AppSnack.success(context, 'Logo atualizada.');
    } catch (_) {
      if (mounted) AppSnack.error(context, 'Não foi possível trocar a imagem.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _salvar() async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null || !_formKey.currentState!.validate()) return;
    final nome = _nomeCtrl.text.trim();
    setState(() => _saving = true);
    try {
      await user.updateDisplayName(nome);
      await ref.read(authRepositoryProvider).updateUserData(user.uid, {
        'name': nome,
        'companyName': nome,
        'responsibleName': _responsavelCtrl.text.trim(),
        'phone': _telefoneCtrl.text.trim(),
        'address': _enderecoCtrl.text.trim(),
        'establishmentType': _tipoCtrl.text.trim(),
        'description': _descricaoCtrl.text.trim(),
        'profileComplete':
            nome.isNotEmpty &&
            _telefoneCtrl.text.trim().isNotEmpty &&
            _enderecoCtrl.text.trim().isNotEmpty,
      });
      if (mounted) AppSnack.success(context, 'Perfil salvo.');
    } catch (_) {
      if (mounted) AppSnack.error(context, 'Não foi possível salvar o perfil.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return ListView(
        padding: pagePadding(context),
        children: const [LoadingCards(count: 3, height: 140)],
      );
    }
    final theme = Theme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 1100;

    final resumo = AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          UserAvatar(
            name: _nomeCtrl.text.isEmpty ? 'Empresa' : _nomeCtrl.text,
            photoUrl: _photoUrl,
            size: 88,
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _uploading ? null : _trocarFoto,
            icon: _uploading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.photo_camera_outlined, size: 18),
            label: const Text('Trocar logo'),
          ),
          Text(
            _nomeCtrl.text.isEmpty ? 'Seu estabelecimento' : _nomeCtrl.text,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          if (_tipoCtrl.text.isNotEmpty)
            Text(_tipoCtrl.text, style: theme.textTheme.bodyMedium),
          if (_enderecoCtrl.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            InfoPill(icon: Icons.place_outlined, label: _enderecoCtrl.text),
          ],
        ],
      ),
    );

    Widget pair(Widget a, Widget b) => LayoutBuilder(
      builder: (context, c) => c.maxWidth < 480
          ? Column(children: [a, const SizedBox(height: 14), b])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: a),
                const SizedBox(width: 14),
                Expanded(child: b),
              ],
            ),
    );

    final form = AppCard(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Dados do estabelecimento', style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nomeCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nome do estabelecimento',
              ),
              validator: (v) => AppValidators.minLength(
                v,
                2,
                message: 'Informe o nome do estabelecimento.',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            pair(
              TextFormField(
                controller: _tipoCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Tipo',
                  hintText: 'Restaurante, bar, buffet...',
                ),
                onChanged: (_) => setState(() {}),
              ),
              TextFormField(
                controller: _responsavelCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Responsável pelas contratações',
                ),
              ),
            ),
            const SizedBox(height: 14),
            pair(
              TextFormField(
                controller: _telefoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Telefone',
                  hintText: '(15) 3333-3333',
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ? null : AppValidators.phone(v),
              ),
              TextFormField(
                controller: _enderecoCtrl,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Endereço'),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descricaoCtrl,
              minLines: 3,
              maxLines: 5,
              maxLength: 400,
              decoration: const InputDecoration(
                labelText: 'Sobre o estabelecimento',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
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
                    : const Text('Salvar perfil'),
              ),
            ),
          ],
        ),
      ),
    );

    return ListView(
      padding: pagePadding(context),
      children: [
        const PageHeader(
          title: 'Perfil da empresa',
          subtitle:
              'O nome aparece nas vagas que você publica e nas conversas.',
        ),
        const SizedBox(height: AppSpacing.lg),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: resumo),
              const SizedBox(width: AppSpacing.xl),
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    form,
                    const SizedBox(height: AppSpacing.lg),
                    const AccountCard(),
                  ],
                ),
              ),
            ],
          )
        else ...[
          resumo,
          const SizedBox(height: AppSpacing.lg),
          form,
          const SizedBox(height: AppSpacing.lg),
          const AccountCard(),
        ],
      ],
    );
  }
}
