import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import '../services/local_ai_service.dart';
import 'local_ai_page.dart';
import 'widgets/library_widgets.dart';

class LocalAiSettingsPage extends StatefulWidget {
  const LocalAiSettingsPage({super.key});

  @override
  State<LocalAiSettingsPage> createState() => _LocalAiSettingsPageState();
}

class _LocalAiSettingsPageState extends State<LocalAiSettingsPage> {
  final _ai = LocalAiService.instance;
  final _pathController = TextEditingController();
  final _tokenController = TextEditingController();
  bool _showTokenField = false;
  String? _actionMessage;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _ai.initialize();
    if (_ai.customSourcePath != null && _ai.customSourcePath!.isNotEmpty) {
      _pathController.text = _ai.customSourcePath!;
    } else if (_ai.modelPath != null && _ai.modelPath!.isNotEmpty) {
      _pathController.text = _ai.modelPath!;
    }
  }

  @override
  void dispose() {
    _pathController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.any,
      );
      if (files.isNotEmpty) {
        final path = files.single.path;
        if (path != null && path.isNotEmpty) {
          setState(() {
            _pathController.text = path;
            _errorMessage = null;
          });
        }
      }
    } catch (e) {
      setState(() => _errorMessage = 'Erro ao abrir seletor de arquivos: $e');
    }
  }

  Future<void> _linkModel([String? explicitPath]) async {
    final path = (explicitPath ?? _pathController.text).trim();
    if (path.isEmpty) {
      setState(() => _errorMessage = 'Informe ou selecione o caminho do arquivo do modelo.');
      return;
    }
    setState(() {
      _errorMessage = null;
      _actionMessage = 'Validando e vinculando o modelo local…';
    });
    try {
      await _ai.linkLocalModelFile(path);
      if (mounted) {
        setState(() {
          _pathController.text = path;
          _actionMessage = 'Modelo vinculado com sucesso e pronto para uso offline!';
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = '$e';
          _actionMessage = null;
        });
      }
    }
  }

  Future<void> _startScan({bool deep = false}) async {
    setState(() {
      _errorMessage = null;
      _actionMessage = deep
          ? 'Varredura ampla em todas as unidades iniciada…'
          : 'Varrendo pastas do usuário e caches locais…';
    });
    try {
      final results = await _ai.scanForLocalModels(
        autoLinkIfFound: true,
        deepScan: deep,
      );
      if (mounted) {
        setState(() {
          if (results.isEmpty) {
            _actionMessage = 'Nenhum arquivo do Gemma 4 E2B foi detectado.';
          } else {
            _actionMessage = _ai.installed
                ? 'Modelo encontrado e ativado automaticamente!'
                : '${results.length} arquivo(s) de modelo encontrado(s). Escolha um abaixo para vincular.';
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Falha na varredura: $e';
          _actionMessage = null;
        });
      }
    }
  }

  Future<void> _startDownload() async {
    final token = _tokenController.text.trim();
    setState(() {
      _errorMessage = null;
      _actionMessage = 'Iniciando download oficial do Gemma 4 E2B…';
    });
    try {
      await _ai.install(token: token.isEmpty ? null : token);
      if (mounted && _ai.installed) {
        setState(() {
          _actionMessage = 'Download concluído! Modelo instalado e ativo.';
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = '$e';
          _actionMessage = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurações da IA Local'),
        actions: [
          if (_ai.installed)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.tonalIcon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const LocalAiPage()),
                ),
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                label: const Text('Abrir Tutor Chat'),
              ),
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _ai,
        builder: (context, _) {
          return LibraryViewport(
            maxWidth: 920,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              children: [
                // 1. Banner Principal de Status (Liquid Glass)
                _buildStatusBanner(colors),
                const SizedBox(height: 18),

                // 2. Escaneamento Automático de Modelos Baixados (Liquid Glass)
                _buildScannerSection(colors),
                const SizedBox(height: 18),

                // 3. Aceleração de Hardware (GPU / CPU / NPU)
                _buildHardwareSection(colors),
                const SizedBox(height: 18),

                // 4. Obtenção do Modelo (Baixar ou Indicar Localização)
                _buildModelSourceSection(colors),
                const SizedBox(height: 18),

                // Mensagens de Feedback
                if (_errorMessage != null || _ai.error != null) ...[
                  LiquidGlassCard(
                    accent: colors.error,
                    padding: const EdgeInsets.all(14),
                    borderRadius: 14,
                    child: Row(
                      children: [
                        Icon(Icons.error_outline_rounded, color: colors.error, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _errorMessage ?? _ai.error!,
                            style: TextStyle(
                              color: colors.error,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (_actionMessage != null && _errorMessage == null && _ai.error == null) ...[
                  LiquidGlassCard(
                    accent: colors.primary,
                    padding: const EdgeInsets.all(14),
                    borderRadius: 14,
                    child: Row(
                      children: [
                        Icon(Icons.check_circle_outline_rounded, color: colors.primary, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _actionMessage!,
                            style: TextStyle(
                              color: colors.primary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // 5. Se instalado: Informações de Caminho e Desinstalação
                if (_ai.installed) _buildInstalledManagementSection(colors),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusBanner(ColorScheme colors) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isOnline = _ai.installed && _ai.enabled;

    return LiquidGlassCard(
      accent: colors.primary,
      borderRadius: 20,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: (isOnline ? const Color(0xFF10B981) : colors.primary)
                      .withValues(alpha: dark ? 0.14 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: (isOnline ? const Color(0xFF10B981) : colors.primary)
                        .withValues(alpha: dark ? 0.28 : 0.20),
                  ),
                ),
                child: Icon(
                  isOnline
                      ? Icons.auto_awesome_rounded
                      : _ai.downloading || _ai.isScanning
                          ? Icons.sync_rounded
                          : Icons.psychology_outlined,
                  color: isOnline ? const Color(0xFF10B981) : colors.primary,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Gemma 4 E2B',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              color: colors.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isOnline
                                ? const Color(0xFF10B981).withValues(alpha: dark ? 0.16 : 0.10)
                                : colors.surfaceContainerHighest.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isOnline
                                  ? const Color(0xFF10B981).withValues(alpha: 0.35)
                                  : colors.outlineVariant.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6.5,
                                height: 6.5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isOnline ? const Color(0xFF10B981) : colors.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                isOnline ? 'Ativo Offline' : 'Inativo',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: isOnline ? const Color(0xFF10B981) : colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _ai.installed
                          ? 'Modelo pronto para diagnóstico pedagógico e geração de exercícios offline'
                          : _ai.isScanning
                              ? 'Varrendo arquivos locais por modelo baixado…'
                              : _ai.downloading
                                  ? 'Baixando modelo oficial…'
                                  : 'Nenhum modelo configurado no momento',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: _ai.enabled,
                onChanged: _ai.installed ? (val) => _ai.setEnabled(val) : null,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest.withValues(alpha: dark ? 0.35 : 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: dark ? 0.18 : 0.25),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.shield_outlined, size: 17, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Privacidade total: todas as respostas do tutor e resoluções são executadas localmente via tensores matemáticos. Nada sai do seu computador.',
                    style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Nova Seção Liquid Glass: Varredura Automática de Modelos Locais
  Widget _buildScannerSection(ColorScheme colors) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return LiquidGlassCard(
      accent: colors.primary,
      borderRadius: 20,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: dark ? 0.14 : 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colors.primary.withValues(alpha: dark ? 0.25 : 0.18),
                  ),
                ),
                child: Icon(Icons.travel_explore_rounded, color: colors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Detector Automático de Modelos Baixados',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: colors.onSurface,
                      ),
                    ),
                    Text(
                      'Localize o Gemma 4 E2B onde quer que esteja armazenado no aparelho',
                      style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Se você já baixou o arquivo gemma-4-E2B-it.litertlm (ou outro modelo compatível) no navegador, pelo Hugging Face ou em outro aplicativo, o LearnLoop pode escanear o seu armazenamento e vinculá-lo instantaneamente.',
            style: TextStyle(fontSize: 12.5, color: colors.onSurfaceVariant, height: 1.4),
          ),
          const SizedBox(height: 16),

          // Botões de Varredura
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: _ai.busy || _ai.isScanning ? null : () => _startScan(deep: false),
                icon: const Icon(Icons.flash_on_rounded, size: 18),
                label: const Text('Varredura Rápida (Pastas de Usuário & Cache)'),
              ),
              OutlinedButton.icon(
                onPressed: _ai.busy || _ai.isScanning ? null : () => _startScan(deep: true),
                icon: const Icon(Icons.manage_search_rounded, size: 18),
                label: const Text('Varredura Completa no Computador'),
              ),
              if (_ai.isScanning)
                TextButton.icon(
                  onPressed: _ai.cancelScan,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: const Text('Cancelar Varredura'),
                ),
            ],
          ),

          // Indicador de Progresso de Varredura
          if (_ai.isScanning) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest.withValues(alpha: dark ? 0.35 : 0.45),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colors.primary.withValues(alpha: 0.30),
                ),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: colors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _ai.scanProgressMessage.isNotEmpty
                          ? _ai.scanProgressMessage
                          : 'Escaneando diretórios por modelos neurais…',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Lista de Modelos Encontrados
          if (_ai.discoveredModels.isNotEmpty) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Icon(Icons.folder_special_outlined, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Text(
                  'Modelos Encontrados no Dispositivo (${_ai.discoveredModels.length}):',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: colors.onSurface),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final candidate in _ai.discoveredModels) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: dark ? 0.35 : 0.45),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: candidate.isExactGemma
                        ? colors.primary.withValues(alpha: 0.40)
                        : colors.outlineVariant.withValues(alpha: dark ? 0.18 : 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: dark ? 0.16 : 0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: colors.primary.withValues(alpha: dark ? 0.25 : 0.18),
                        ),
                      ),
                      child: Icon(
                        candidate.isExactGemma
                            ? Icons.verified_rounded
                            : Icons.insert_drive_file_outlined,
                        color: colors.primary,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  candidate.fileName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: colors.onSurface,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: colors.primaryContainer.withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  candidate.formattedSize,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: colors.onPrimaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            candidate.directoryPath,
                            style: TextStyle(
                              fontSize: 11,
                              color: colors.onSurfaceVariant,
                              fontFamily: 'monospace',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (_ai.installed &&
                        (_ai.customSourcePath?.replaceAll('/', '\\').toLowerCase() == candidate.path.replaceAll('/', '\\').toLowerCase() ||
                         _ai.modelPath?.replaceAll('/', '\\').toLowerCase() == candidate.path.replaceAll('/', '\\').toLowerCase() ||
                         (_ai.customSourcePath == null && candidate.isExactGemma))) ...[
                      Chip(
                        avatar: const Icon(Icons.check_circle_rounded, size: 16, color: Color(0xFF10B981)),
                        label: const Text('Vinculado', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold)),
                        backgroundColor: const Color(0xFF10B981).withValues(alpha: dark ? 0.16 : 0.10),
                        side: BorderSide(color: const Color(0xFF10B981).withValues(alpha: 0.35)),
                        visualDensity: VisualDensity.compact,
                      ),
                    ] else ...[
                      FilledButton.tonalIcon(
                        onPressed: _ai.busy ? null : () => _linkModel(candidate.path),
                        icon: const Icon(Icons.link_rounded, size: 16),
                        label: const Text('Vincular'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildHardwareSection(ColorScheme colors) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return LiquidGlassCard(
      accent: colors.primary,
      borderRadius: 20,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: dark ? 0.14 : 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colors.primary.withValues(alpha: dark ? 0.25 : 0.18),
                  ),
                ),
                child: Icon(Icons.tune_rounded, color: colors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                'Aceleração de Hardware (Processamento)',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Escolha onde o modelo executará os cálculos matemáticos dos tensores no seu aparelho:',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12.5),
          ),
          const SizedBox(height: 14),

          // Opções GPU / CPU / NPU
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth > 580;
              final items = [
                _backendOption(
                  title: 'GPU (Placa de Vídeo)',
                  badge: 'Recomendado',
                  subtitle: 'Máxima velocidade de geração de tokens via Vulkan, Metal ou DirectX.',
                  icon: Icons.videogame_asset_outlined,
                  backend: PreferredBackend.gpu,
                  colors: colors,
                ),
                _backendOption(
                  title: 'NPU (Acelerador Neural)',
                  badge: 'Mais Econômico',
                  subtitle: 'Menor consumo em chips com NPU dedicada (Snapdragon, Apple M-series, Intel Core Ultra).',
                  icon: Icons.speed_rounded,
                  backend: PreferredBackend.npu,
                  colors: colors,
                ),
                _backendOption(
                  title: 'CPU (Processador)',
                  badge: 'Universal',
                  subtitle: 'Compatibilidade total caso sua GPU/NPU não possua drivers compatíveis.',
                  icon: Icons.memory_outlined,
                  backend: PreferredBackend.cpu,
                  colors: colors,
                ),
              ];

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: items
                      .map((w) => Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: w)))
                      .toList(),
                );
              }
              return Column(
                children: items
                    .map((w) => Padding(padding: const EdgeInsets.only(bottom: 8), child: w))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _backendOption({
    required String title,
    required String badge,
    required String subtitle,
    required IconData icon,
    required PreferredBackend backend,
    required ColorScheme colors,
  }) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final isSelected = _ai.backend == backend;
    return InkWell(
      onTap: _ai.busy || _ai.downloading
          ? null
          : () async {
              try {
                await _ai.setBackend(backend);
              } catch (e) {
                setState(() => _errorMessage = 'Erro ao alterar backend: $e');
              }
            },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.primary.withValues(alpha: dark ? 0.16 : 0.10)
              : colors.surfaceContainerHighest.withValues(alpha: dark ? 0.35 : 0.45),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? colors.primary.withValues(alpha: dark ? 0.65 : 0.50)
                : colors.outlineVariant.withValues(alpha: dark ? 0.18 : 0.25),
            width: isSelected ? 1.4 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: colors.primary.withValues(alpha: dark ? 0.16 : 0.10),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: isSelected ? colors.primary : colors.onSurfaceVariant, size: 20),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colors.primaryContainer
                        : colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? colors.onPrimaryContainer : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: colors.onSurface,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(Icons.check_circle_rounded, color: colors.primary, size: 16),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 11,
                color: colors.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModelSourceSection(ColorScheme colors) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return LiquidGlassCard(
      accent: colors.primary,
      borderRadius: 20,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: dark ? 0.14 : 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colors.primary.withValues(alpha: dark ? 0.25 : 0.18),
                  ),
                ),
                child: Icon(Icons.download_for_offline_outlined, color: colors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                'Indicação Manual & Download Oficial',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Você também pode indicar o caminho exato do arquivo manualmente ou baixar a versão oficial diretamente do Hugging Face:',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12.5),
          ),
          const SizedBox(height: 16),

          // Opção 1: Indicar Arquivo Local
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest.withValues(alpha: dark ? 0.35 : 0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: dark ? 0.18 : 0.25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.folder_open_rounded, color: colors.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Indicar caminho exato do arquivo',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: colors.onSurface),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Informe o arquivo .litertlm diretamente caso esteja em um pen drive ou pasta personalizada:',
                  style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _pathController,
                        enabled: !_ai.busy && !_ai.downloading && !_ai.isLinking,
                        decoration: InputDecoration(
                          labelText: 'Caminho do arquivo ou pasta do modelo',
                          hintText: Platform.isWindows
                              ? 'C:\\Modelos\\gemma-4-E2B-it.litertlm'
                              : '/storage/emulated/0/Download/gemma-4-E2B-it.litertlm',
                          prefixIcon: const Icon(Icons.insert_drive_file_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      onPressed: _ai.busy || _ai.downloading || _ai.isLinking ? null : _pickFile,
                      icon: const Icon(Icons.file_open_outlined, size: 18),
                      label: const Text('Procurar…'),
                    ),
                  ],
                ),
                if (_ai.isLinking) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: _ai.linkProgress > 0 ? _ai.linkProgress / 100.0 : null,
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _ai.linkProgressMessage.isNotEmpty ? _ai.linkProgressMessage : 'Vinculando arquivo do modelo…',
                    style: TextStyle(fontSize: 12, color: colors.primary, fontWeight: FontWeight.w600),
                  ),
                ],
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _ai.busy || _ai.downloading || _ai.isLinking ? null : _linkModel,
                    icon: _ai.isLinking
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: colors.onPrimary),
                          )
                        : const Icon(Icons.link_rounded, size: 18),
                    label: Text(_ai.isLinking ? 'Vinculando…' : 'Vincular Modelo Informado'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Opção 2: Download Oficial com Barra de Progresso e Informações Detalhadas
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest.withValues(alpha: dark ? 0.35 : 0.45),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _ai.downloading
                    ? colors.primary.withValues(alpha: 0.45)
                    : colors.outlineVariant.withValues(alpha: dark ? 0.18 : 0.25),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: colors.primary.withValues(alpha: dark ? 0.14 : 0.10),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.cloud_download_outlined, color: colors.primary, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Baixar Modelo Oficial (Hugging Face)',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: colors.onSurface),
                          ),
                          Text(
                            'Gemma 4 E2B-it (LiteRT-LM otimizado para inferência local no dispositivo)',
                            style: TextStyle(fontSize: 11.5, color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    if (_ai.downloading)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${_ai.progress}%',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),

                // Painel de Progresso Ativo
                if (_ai.downloading) ...[
                  // Barra de Progresso Estilizada
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Stack(
                      children: [
                        LinearProgressIndicator(
                          value: _ai.progress > 0 ? _ai.progress / 100.0 : null,
                          minHeight: 12,
                          backgroundColor: colors.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Grade de Métricas do Download
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest.withValues(alpha: dark ? 0.50 : 0.60),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.primary.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _downloadMetricItem(
                                icon: Icons.sd_storage_outlined,
                                label: 'Transferido',
                                value: _ai.formattedDownloadSize,
                                colors: colors,
                              ),
                            ),
                            Container(width: 1, height: 32, color: colors.outlineVariant.withValues(alpha: 0.4)),
                            Expanded(
                              child: _downloadMetricItem(
                                icon: Icons.speed_rounded,
                                label: 'Velocidade',
                                value: _ai.formattedDownloadSpeed,
                                colors: colors,
                              ),
                            ),
                            Container(width: 1, height: 32, color: colors.outlineVariant.withValues(alpha: 0.4)),
                            Expanded(
                              child: _downloadMetricItem(
                                icon: Icons.hourglass_top_rounded,
                                label: 'Tempo Restante',
                                value: _ai.formattedDownloadEta,
                                colors: colors,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        const Divider(height: 1),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.info_outline_rounded, size: 14, color: colors.primary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _ai.status,
                                style: TextStyle(fontSize: 11.5, color: colors.onSurfaceVariant),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: _ai.cancelDownload,
                              icon: const Icon(Icons.cancel_outlined, size: 15),
                              label: const Text('Cancelar', style: TextStyle(fontSize: 12)),
                              style: OutlinedButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  // Informações pré-download
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest.withValues(alpha: dark ? 0.25 : 0.35),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colors.outlineVariant.withValues(alpha: dark ? 0.16 : 0.20),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.verified_outlined, size: 16, color: colors.primary),
                            const SizedBox(width: 6),
                            Text(
                              'Informações do Modelo Oficial',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: colors.onSurface),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          children: [
                            _infoPill(Icons.folder_zip_outlined, 'Tamanho: ~2.5 GB', colors),
                            _infoPill(Icons.memory_rounded, 'Formato: LiteRT-LM (.litertlm)', colors),
                            _infoPill(Icons.cloud_done_outlined, 'Download único (100% offline após baixar)', colors),
                            _infoPill(Icons.lock_outline_rounded, 'Privacidade total (sem telemetria)', colors),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!_showTokenField) ...[
                    TextButton.icon(
                      onPressed: () => setState(() => _showTokenField = true),
                      icon: const Icon(Icons.key_outlined, size: 16),
                      label: const Text('Precisa de Token da Hugging Face? Clique aqui'),
                    ),
                  ] else ...[
                    TextField(
                      controller: _tokenController,
                      decoration: const InputDecoration(
                        labelText: 'Token de Leitura da Hugging Face (opcional)',
                        hintText: 'hf_…',
                        prefixIcon: Icon(Icons.vpn_key_outlined),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: _ai.busy || _ai.isLinking ? null : _startDownload,
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: Text(_ai.installed ? 'Baixar Novamente / Atualizar' : 'Baixar Modelo Agora'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstalledManagementSection(ColorScheme colors) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final path = _ai.customSourcePath ?? _ai.modelPath ?? 'Armazenamento interno';
    return LiquidGlassCard(
      accent: colors.primary,
      borderRadius: 20,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: dark ? 0.15 : 0.10),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFF10B981).withValues(alpha: dark ? 0.25 : 0.18),
                  ),
                ),
                child: const Icon(Icons.inventory_2_outlined, color: Color(0xFF10B981), size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                'Modelo Ativo no Dispositivo',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SelectableText(
            'Localização: $path',
            style: TextStyle(
              fontSize: 12,
              color: colors.onSurfaceVariant,
              fontFamily: 'monospace',
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: () => _ai.openModelDirectory(),
                icon: const Icon(Icons.folder_open_outlined, size: 18),
                label: const Text('Abrir Pasta do Modelo'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: colors.error,
                  side: BorderSide(color: colors.error.withValues(alpha: .5)),
                ),
                onPressed: _ai.busy || _ai.downloading
                    ? null
                    : () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Remover modelo local?'),
                            content: const Text(
                              'O modelo Gemma 4 E2B será desvinculado e o arquivo local será removido para liberar espaço. Seus estudos e materiais salvos continuam intactos.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancelar'),
                              ),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: colors.error,
                                  foregroundColor: colors.onError,
                                ),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Remover'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed == true) {
                          await _ai.uninstall();
                          setState(() {
                            _actionMessage = 'Modelo removido com sucesso.';
                            _pathController.clear();
                          });
                        }
                      },
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: const Text('Desvincular / Desinstalar Modelo'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _downloadMetricItem({
    required IconData icon,
    required String label,
    required String value,
    required ColorScheme colors,
  }) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: colors.primary),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: colors.onSurface,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  Widget _infoPill(IconData icon, String label, ColorScheme colors) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: colors.primary.withValues(alpha: 0.85)),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
