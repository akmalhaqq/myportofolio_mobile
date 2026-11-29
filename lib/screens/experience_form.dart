import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/experience.dart';
import 'package:myportofolio_mobile/screens/experience_list_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/utils/experience_tags.dart';
import 'package:myportofolio_mobile/validators/experience_validators.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/experience_preview.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

class ExperienceFormPage extends StatefulWidget {
  const ExperienceFormPage({super.key});

  @override
  State<ExperienceFormPage> createState() => _ExperienceFormPageState();
}

class _ExperienceFormPageState extends State<ExperienceFormPage> {
  static const _unconfirmedSave =
      'Penyimpanan belum terkonfirmasi. Periksa daftar pengalaman sebelum mencoba lagi.';

  final _formKey = GlobalKey<FormState>();
  bool _hasSubmitted = false;
  bool _isSaving = false;

  String _title = '';
  String _company = '';
  String _period = '';
  String _category = experienceDefaultCategory;
  String _description = '';
  String _tags = '';

  Future<void> _saveExperience() async {
    if (_isSaving) return;
    setState(() => _hasSubmitted = true);
    final form = _formKey.currentState!;
    if (!form.validate()) return;

    form.save();
    final experience = Experience(
      title: _title,
      company: _company,
      period: _period,
      category: _category,
      description: _description,
      tags: _tags,
    );
    final auth = context.read<AuthState>();
    final api = context.read<ApiClient>();
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    String? requestToken;
    try {
      if (!await ensureLoggedIn(context) || !mounted) return;
      final token = auth.token;
      if (token == null || auth.isLoggingOut) return;
      requestToken = token;

      final saved = await api.createExperience(experience, token: token);
      if (!mounted) return;
      _clearForm();
      if (ModalRoute.of(context)?.isCurrent != true) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      await _showConfirmation(saved);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401 && requestToken != null) {
        auth.invalidateToken(requestToken);
        if (ModalRoute.of(context)?.isCurrent != true) return;
        _showMessage('Sesi berakhir. Silakan login kembali.');
        if (await ensureLoggedIn(context) &&
            mounted &&
            ModalRoute.of(context)?.isCurrent == true) {
          _showMessage('Login berhasil. Tekan Simpan untuk mengirim ulang.');
        }
        return;
      }
      if (ModalRoute.of(context)?.isCurrent != true) return;
      _showMessage(switch (error.statusCode) {
        400 => 'Django menolak isian pengalaman. Periksa data lalu coba lagi.',
        403 => 'Akun ini tidak punya izin untuk menambahkan pengalaman.',
        < 300 || >= 500 => _unconfirmedSave,
        _ => 'Pengalaman gagal disimpan (${error.statusCode}).',
      });
    } catch (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        _showMessage(_unconfirmedSave);
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showConfirmation(Experience experience) async {
    final openList = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          scrollable: true,
          title: const Text('Pengalaman berhasil ditambahkan!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Jabatan / Nama Pengalaman: ${experience.title}'),
              Text('Perusahaan / Organisasi: ${experience.company}'),
              Text('Periode: ${experience.period}'),
              Text('Kategori: ${experience.category}'),
              Text('Deskripsi: ${experience.description}'),
              Text('Tags: ${parseExperienceTags(experience.tags).join(', ')}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tutup'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Lihat Pengalaman'),
            ),
          ],
        );
      },
    );
    if (openList != true ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    Navigator.of(context).pushReplacement<void, void>(
      MaterialPageRoute<void>(builder: (_) => const ExperienceListScreen()),
    );
  }

  Future<void> _resetExperience() async {
    if (_isSaving) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          scrollable: true,
          title: const Text('Reset formulir?'),
          content: const Text(
            'Semua isian pengalaman akan dikosongkan dan kategori '
            'dikembalikan ke Other.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Reset'),
            ),
          ],
        );
      },
    );
    if (!mounted || confirmed != true) return;

    FocusScope.of(context).unfocus();
    _clearForm();
  }

  void _clearForm() {
    setState(() {
      _hasSubmitted = false;
      _title = '';
      _company = '';
      _period = '';
      _category = experienceDefaultCategory;
      _description = '';
      _tags = '';
    });
    _formKey.currentState!.reset();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tambah Pengalaman')),
      drawer: const LeftDrawer(),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _hasSubmitted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  readOnly: _isSaving,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Jabatan / Nama Pengalaman',
                    helperText: 'Maksimal 255 karakter.',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => validateExperienceText(
                    value,
                    label: 'Jabatan / Nama Pengalaman',
                    maxLength: experienceTextMaxLength,
                  ),
                  onSaved: (value) => _title = value!.trim(),
                  onChanged: (value) => setState(() => _title = value),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  readOnly: _isSaving,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Perusahaan / Organisasi',
                    helperText: 'Maksimal 255 karakter.',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => validateExperienceText(
                    value,
                    label: 'Perusahaan / Organisasi',
                    maxLength: experienceTextMaxLength,
                  ),
                  onSaved: (value) => _company = value!.trim(),
                  onChanged: (value) => setState(() => _company = value),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  readOnly: _isSaving,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Periode',
                    hintText: 'Agustus–Desember 2026',
                    helperText: 'Maksimal 100 karakter.',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => validateExperienceText(
                    value,
                    label: 'Periode',
                    maxLength: experiencePeriodMaxLength,
                  ),
                  onSaved: (value) => _period = value!.trim(),
                  onChanged: (value) => setState(() => _period = value),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: experienceDefaultCategory,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final category in experienceCategories)
                      DropdownMenuItem(
                        value: category,
                        child: Text(category, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  validator: validateExperienceCategory,
                  onSaved: (value) => _category = value!,
                  onChanged: _isSaving
                      ? null
                      : (value) => setState(
                          () => _category = value ?? experienceDefaultCategory,
                        ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  readOnly: _isSaving,
                  maxLines: 5,
                  textInputAction: TextInputAction.newline,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      validateExperienceText(value, label: 'Deskripsi'),
                  onSaved: (value) => _description = value!.trim(),
                  onChanged: (value) => setState(() => _description = value),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  readOnly: _isSaving,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _saveExperience(),
                  decoration: const InputDecoration(
                    labelText: 'Tags',
                    hintText: 'Flutter, Leadership, Mentoring',
                    helperText: 'Pisahkan dengan koma. Maksimal 255 karakter.',
                    border: OutlineInputBorder(),
                  ),
                  validator: validateExperienceTags,
                  onSaved: (value) => _tags = value!.trim(),
                  onChanged: (value) => setState(() => _tags = value),
                ),
                const SizedBox(height: 16),
                ExpansionTile(
                  title: const Text('Pratinjau Pengalaman'),
                  children: [
                    ExperiencePreview(
                      title: _title,
                      company: _company,
                      period: _period,
                      category: _category,
                      description: _description,
                      tags: _tags,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _isSaving ? null : _saveExperience,
                  child: Text(_isSaving ? 'Menyimpan…' : 'Simpan'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _isSaving ? null : _resetExperience,
                  child: const Text('Reset'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
