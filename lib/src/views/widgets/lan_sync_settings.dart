import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/lan_sync_service.dart';

class LanSyncSettings extends ConsumerStatefulWidget {
  const LanSyncSettings({super.key});
  @override
  ConsumerState<LanSyncSettings> createState() => _LanSyncSettingsState();
}

class _LanSyncSettingsState extends ConsumerState<LanSyncSettings> {
  final _host = TextEditingController();
  final _code = TextEditingController();
  bool _initialized = false, _saving = false, _primary = true;
  String? _error;

  Future<void> _save(bool active) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(lanSyncProvider)
          .configure(active, _primary ? '' : _host.text, _code.text);
      _code.text = ref.read(lanSyncProvider).code;
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sync = ref.watch(lanSyncProvider);
    if (!sync.ready) return const LinearProgressIndicator();
    if (!_initialized) {
      _initialized = true;
      _host.text = sync.host;
      _code.text = sync.code;
      _primary = sync.host.isEmpty;
    }
    final locked = _saving || sync.busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Sincronizar na mesma rede'),
          subtitle: const Text(
            'Troque StudyFlows, materiais e progresso entre seus dispositivos.',
          ),
          value: sync.enabled,
          onChanged: locked ? null : _save,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<bool>(
          initialValue: _primary,
          decoration: const InputDecoration(
            labelText: 'Função deste dispositivo',
          ),
          items: const [
            DropdownMenuItem(value: true, child: Text('Dispositivo principal')),
            DropdownMenuItem(
              value: false,
              child: Text('Conectar a outro dispositivo'),
            ),
          ],
          onChanged: locked || sync.enabled
              ? null
              : (value) => setState(() => _primary = value!),
        ),
        const SizedBox(height: 16),
        if (!_primary) ...[
          TextField(
            controller: _host,
            enabled: !locked && !sync.enabled,
            decoration: const InputDecoration(
              labelText: 'IP local do dispositivo principal',
              hintText: '192.168.1.10',
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _code,
            enabled: !locked && !sync.enabled,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'Código de pareamento',
            ),
          ),
        ],
        if (_primary && sync.enabled) ...[
          const Text(
            'No outro dispositivo, selecione “Conectar a outro dispositivo” e informe um dos IPs abaixo e este código.',
          ),
          const SizedBox(height: 12),
          SelectableText(
            'IP local: ${sync.addresses.join(' / ')}\nPorta: ${LanSyncService.port}',
          ),
          const SizedBox(height: 8),
          SelectableText('Código: ${sync.code}'),
          TextButton.icon(
            onPressed: () => Clipboard.setData(ClipboardData(text: sync.code)),
            icon: const Icon(Icons.copy),
            label: const Text('Copiar código'),
          ),
        ],
        const SizedBox(height: 16),
        Text(
          sync.status,
          semanticsLabel: 'Estado da sincronização: ${sync.status}',
        ),
        if (sync.lastSync != null)
          Text(
            'Última sincronização: ${TimeOfDay.fromDateTime(sync.lastSync!).format(context)}',
          ),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (locked) const LinearProgressIndicator(),
        if (sync.enabled && !_primary)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: OutlinedButton.icon(
              onPressed: locked ? null : sync.sync,
              icon: const Icon(Icons.sync),
              label: const Text('Sincronizar agora'),
            ),
          ),
        const SizedBox(height: 12),
        const Text(
          'Mantenha o LearnLoop aberto nos dispositivos e use a mesma rede Wi-Fi ou Ethernet. A troca ocorre a cada 10 segundos. Sem conexão, continue estudando localmente; a sincronização retoma quando a rede voltar.',
        ),
        const SizedBox(height: 8),
        const Text(
          'Use uma rede de confiança: a transferência local usa HTTP e código de pareamento, sem criptografia. Permita a porta 45831 no firewall da rede privada. Arquivos importados, preferências e chaves de API ficam apenas neste dispositivo.',
        ),
      ],
    );
  }

  @override
  void dispose() {
    _host.dispose();
    _code.dispose();
    super.dispose();
  }
}
