import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/app_providers.dart';
import '../../../core/services/image_upload_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_validators.dart';
import '../../../core/widgets/account_card.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/responsive.dart';

/// Perfil profissional do freelancer: dados, disponibilidade e avaliações.
class ProfileFreelancerPage extends ConsumerStatefulWidget {
  const ProfileFreelancerPage({super.key});

  @override
  ConsumerState<ProfileFreelancerPage> createState() =>
      _ProfileFreelancerPageState();
}

class _ProfileFreelancerPageState extends ConsumerState<ProfileFreelancerPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _skillsCtrl = TextEditingController();

  bool _loading = true;
  bool _saving = false;
  bool _uploading = false;
  bool _available = true;
  String? _photoUrl;
  double _media = 0;
  int _totalJobs = 0;
  List<Map<String, dynamic>> _reviews = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _cityCtrl.dispose();
    _bioCtrl.dispose();
    _skillsCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final data =
          await ref.read(authRepositoryProvider).getUserData(user.uid) ?? {};
      if (!mounted) return;
      _nameCtrl.text = data['name']?.toString() ?? user.displayName ?? '';
      _phoneCtrl.text = data['phone']?.toString() ?? '';
      _cityCtrl.text = data['city']?.toString() ?? '';
      _bioCtrl.text = data['bio']?.toString() ?? '';
      final skills = data['skills'];
      _skillsCtrl.text = skills is List ? skills.join(', ') : '';
      _photoUrl = data['photoUrl']?.toString();
      _available = data['available'] is bool ? data['available'] as bool : true;
      _media = (data['avaliacaoMedia'] as num?)?.toDouble() ?? 0;
      final reviews = data['reviews'];
      _reviews = reviews is List
          ? reviews
                .whereType<Map>()
                .map((r) => Map<String, dynamic>.from(r))
                .toList()
          : [];
      _totalJobs = (data['totalJobs'] as num?)?.toInt() ?? _reviews.length;
    } catch (_) {
      if (mounted) {
        AppSnack.error(context, 'Não foi possível carregar seu perfil.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changePhoto() async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null) return;
    setState(() => _uploading = true);
    try {
      final photo = await ImageUploadService().pickAndUploadProfileImage(
        uid: user.uid,
      );
      if (photo == null) return;
      await ref.read(authRepositoryProvider).updateUserData(user.uid, {
        'photoUrl': photo,
      });
      if (!mounted) return;
      setState(() => _photoUrl = photo);
      AppSnack.success(context, 'Foto atualizada.');
    } catch (_) {
      if (mounted) AppSnack.error(context, 'Não foi possível trocar a foto.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null || !_formKey.currentState!.validate()) return;

    final skills = _skillsCtrl.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    setState(() => _saving = true);
    try {
      await user.updateDisplayName(_nameCtrl.text.trim());
      // Avaliações (reviews, avaliacaoMedia, totalJobs) não são enviadas:
      // só a empresa que contratou pode gravá-las (regra do Firestore).
      await ref.read(authRepositoryProvider).updateUserData(user.uid, {
        'name': _nameCtrl.text.trim(),
        'email': user.email ?? '',
        'phone': _phoneCtrl.text.trim(),
        'city': _cityCtrl.text.trim(),
        'bio': _bioCtrl.text.trim(),
        'skills': skills,
        'available': _available,
        'profileComplete':
            _nameCtrl.text.trim().isNotEmpty &&
            _cityCtrl.text.trim().isNotEmpty &&
            _phoneCtrl.text.trim().isNotEmpty &&
            skills.isNotEmpty,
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

    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final summary = _Summary(
      name: _nameCtrl.text,
      city: _cityCtrl.text,
      photoUrl: _photoUrl,
      media: _media,
      totalJobs: _totalJobs,
      available: _available,
      uploading: _uploading,
      onChangePhoto: _changePhoto,
      onAvailable: (v) => setState(() => _available = v),
    );
    final reviews = _Reviews(reviews: _reviews);
    final form = _form();

    return ListView(
      padding: pagePadding(context),
      children: [
        const PageHeader(
          title: 'Meu perfil',
          subtitle: 'É isso que as empresas veem quando você se candidata.',
        ),
        const SizedBox(height: AppSpacing.lg),
        if (wide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    summary,
                    const SizedBox(height: AppSpacing.lg),
                    reviews,
                  ],
                ),
              ),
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
          summary,
          const SizedBox(height: AppSpacing.lg),
          form,
          const SizedBox(height: AppSpacing.lg),
          reviews,
          const SizedBox(height: AppSpacing.lg),
          const AccountCard(),
        ],
      ],
    );
  }

  Widget _form() {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Dados profissionais', style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nome completo'),
              validator: (v) => AppValidators.minLength(
                v,
                2,
                message: 'Informe seu nome.',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                _half(
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Telefone (WhatsApp)',
                      hintText: '(15) 99999-9999',
                    ),
                    validator: (v) => (v ?? '').trim().isEmpty
                        ? null
                        : AppValidators.phone(v),
                  ),
                ),
                _half(
                  TextFormField(
                    controller: _cityCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Cidade',
                      hintText: 'Sorocaba',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _skillsCtrl,
              decoration: const InputDecoration(
                labelText: 'Funções que você exerce',
                hintText: 'Garçom, Barista, Atendente',
                helperText: 'Separe por vírgula.',
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _bioCtrl,
              minLines: 3,
              maxLines: 5,
              maxLength: 400,
              decoration: const InputDecoration(
                labelText: 'Sobre você',
                hintText: 'Experiência, disponibilidade de horários, eventos em que já trabalhou...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: _saving ? null : _save,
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
  }

  Widget _half(Widget child) {
    return LayoutBuilder(
      builder: (context, c) => SizedBox(
        width: c.maxWidth >= 480 ? (c.maxWidth - 14) / 2 : c.maxWidth,
        child: child,
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  final String name;
  final String city;
  final String? photoUrl;
  final double media;
  final int totalJobs;
  final bool available;
  final bool uploading;
  final VoidCallback onChangePhoto;
  final ValueChanged<bool> onAvailable;

  const _Summary({
    required this.name,
    required this.city,
    required this.photoUrl,
    required this.media,
    required this.totalJobs,
    required this.available,
    required this.uploading,
    required this.onChangePhoto,
    required this.onAvailable,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          UserAvatar(
            name: name.isEmpty ? 'Freelancer' : name,
            photoUrl: photoUrl,
            size: 88,
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: uploading ? null : onChangePhoto,
            icon: uploading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.photo_camera_outlined, size: 18),
            label: const Text('Trocar foto'),
          ),
          Text(
            name.isEmpty ? 'Seu nome' : name,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          if (city.isNotEmpty)
            Text(city, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  value: totalJobs == 0 ? '–' : media.toStringAsFixed(1),
                  label: 'Nota média',
                  icon: Icons.star_rounded,
                  color: AppColors.star,
                ),
              ),
              Expanded(
                child: _Metric(
                  value: '$totalJobs',
                  label: totalJobs == 1 ? 'Trabalho avaliado' : 'Trabalhos avaliados',
                  icon: Icons.task_alt_rounded,
                  color: AppColors.info,
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Disponível para diárias'),
            subtitle: Text(
              available
                  ? 'Empresas sabem que você está aceitando trabalhos.'
                  : 'Você aparece como indisponível. Salve o perfil para aplicar.',
              style: theme.textTheme.bodySmall,
            ),
            value: available,
            onChanged: onAvailable,
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _Metric({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: 4),
            Text(value, style: theme.textTheme.titleLarge),
          ],
        ),
        Text(label, textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

class _Reviews extends StatelessWidget {
  final List<Map<String, dynamic>> reviews;

  const _Reviews({required this.reviews});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Avaliações recebidas', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          if (reviews.isEmpty)
            Text(
              'Quando uma empresa finalizar um trabalho com você, a avaliação aparece aqui.',
              style: theme.textTheme.bodyMedium,
            )
          else
            for (final r in reviews.take(10)) ...[
              _ReviewTile(review: r),
              if (r != reviews.take(10).last) const Divider(height: 24),
            ],
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final Map<String, dynamic> review;

  const _ReviewTile({required this.review});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rating = (review['rating'] as num?)?.toDouble() ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                review['name']?.toString() ?? 'Empresa',
                style: theme.textTheme.titleSmall,
              ),
            ),
            Semantics(
              label: 'Nota ${rating.toStringAsFixed(0)} de 5',
              child: ExcludeSemantics(
                child: Row(
                  children: [
                    for (var i = 1; i <= 5; i++)
                      Icon(
                        i <= rating
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 16,
                        color: AppColors.star,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if ((review['job']?.toString() ?? '').isNotEmpty)
          Text(review['job'].toString(), style: theme.textTheme.bodySmall),
        const SizedBox(height: 6),
        Text(
          review['comment']?.toString() ?? '',
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}
