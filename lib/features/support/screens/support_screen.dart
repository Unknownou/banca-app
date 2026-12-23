import '../../../core/errors/friendly_error.dart';
import '../../../core/widgets/account_tools.dart';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_colors.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key, this.initialSubject});

  /// Opens a new request already titled, e.g. to report an incident.
  final String? initialSubject;

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _subject = TextEditingController();
  final _description = TextEditingController();
  bool _loading = true;
  bool _sending = false;
  String? _error;
  List<Map<String, dynamic>> _tickets = [];

  SupabaseClient get _db => ApiClient.client;
  String? get _userId => ApiClient.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _load();
    final subject = widget.initialSubject;
    if (subject != null) {
      _subject.text = subject;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _newTicket();
      });
    }
  }

  @override
  void dispose() {
    _subject.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_userId == null) {
      setState(() {
        _loading = false;
        _error = 'Inicie sessão para contactar o suporte.';
      });
      return;
    }
    try {
      final rows = await _db
          .from('support_tickets')
          .select('id,subject,description,category,status,priority,created_at')
          .eq('user_id', _userId!)
          .order('created_at', ascending: false);
      if (!mounted) return;
      setState(() {
        _tickets = List<Map<String, dynamic>>.from(rows);
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _friendly(e);
      });
    }
  }

  String _friendly(Object e) {
    final s = e.toString().replaceFirst('Exception: ', '');
    if (s.contains('permission') ||
        s.contains('policy') ||
        s.contains('42501')) {
      return 'Sem permissão para aceder ao suporte. Termine sessão e volte a entrar.';
    }
    return s;
  }

  Future<void> _submit({required VoidCallback refreshSheet}) async {
    final subject = _subject.text.trim();
    final description = _description.text.trim();
    if (subject.length < 4 || description.length < 10) {
      setState(
        () => _error = 'Indique um assunto e descreva o problema com pelo menos 10 caracteres.',
      );
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    refreshSheet();
    try {
      await _db.from('support_tickets').insert({
        'user_id': _userId,
        'subject': subject,
        'description': description,
        'category': 'general',
        'status': 'open',
        'priority': 'normal',
      });
      _subject.clear();
      _description.clear();
      if (!mounted) return;
      setState(() => _sending = false);
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: TrText('Pedido enviado. A administração já pode recebê-lo.'),
        ),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = _friendly(e);
        _sending = false;
      });
      refreshSheet();
    }
  }

  Future<void> _openTicket(Map<String, dynamic> ticket) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _SupportConversationScreen(ticket: ticket),
      ),
    );
    _load();
  }

  void _newTicket() {
    _error = null;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const TrText(
                    'Enviar pedido ao suporte',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const TrText(
                    'A sua mensagem será encaminhada à equipa de administração.',
                  ),
                  const UserIdTile(),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _subject,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Assunto'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _description,
                    minLines: 4,
                    maxLines: 7,
                    decoration: InputDecoration(
                      labelText: tr(context, 'Descreva o problema'),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    TrText(
                      _error!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ],
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _sending
                        ? null
                        : () async {
                            await _submit(
                              refreshSheet: () => setSheetState(() {}),
                            );
                          },
                    child: _sending
                        ? const CircularProgressIndicator()
                        : const TrText('Enviar pedido'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const TrText('Suporte BANCA')),
    body: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TrText(
                  'Como podemos ajudar?',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 6),
                TrText(
                  'Envie uma mensagem. A equipa de administração receberá o pedido e poderá responder nesta conversa.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _newTicket,
            icon: const Icon(Icons.support_agent),
            label: const TrText('Enviar pedido ao suporte'),
          ),
          const SizedBox(height: 22),
          const TrText(
            'Os meus pedidos',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            ),
          if (!_loading && _error != null)
            TrText(_error!, style: const TextStyle(color: AppColors.error)),
          if (!_loading && _tickets.isEmpty && _error == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: TrText(
                'Ainda não enviou pedidos ao suporte.',
                textAlign: TextAlign.center,
              ),
            ),
          ..._tickets.map(
            (t) => Card(
              child: ListTile(
                title: TrText(t['subject']?.toString() ?? 'Pedido de suporte'),
                subtitle: TrText(
                  '${t['status']} • ${t['created_at']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _openTicket(t),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SupportConversationScreen extends StatefulWidget {
  const _SupportConversationScreen({required this.ticket});
  final Map<String, dynamic> ticket;
  @override
  State<_SupportConversationScreen> createState() =>
      _SupportConversationScreenState();
}

class _SupportConversationScreenState
    extends State<_SupportConversationScreen> {
  final _message = TextEditingController();
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;
  SupabaseClient get _db => ApiClient.client;
  String? get _userId => ApiClient.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await _db
          .from('ticket_messages')
          .select('id,sender_id,message,is_admin,created_at,attachment_path')
          .eq('ticket_id', widget.ticket['id'])
          .order('created_at');
      if (!mounted) return;
      setState(() {
        _messages = List<Map<String, dynamic>>.from(rows);
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
  }

  Future<void> _send() async {
    final text = _message.text.trim();
    if (text.isEmpty || _userId == null || _sending) return;
    setState(() => _sending = true);
    try {
      await _db.from('ticket_messages').insert({
        'ticket_id': widget.ticket['id'],
        'sender_id': _userId,
        'message': text,
        'is_admin': false,
      });
      _message.clear();
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
    if (mounted) setState(() => _sending = false);
  }

  /// A photo, typically the proof of an M-Pesa or e-Mola transfer.
  Future<void> _sendPhoto() async {
    if (_userId == null || _sending) return;
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (file == null) return;
    setState(() => _sending = true);
    try {
      final bytes = await file.readAsBytes();
      if (bytes.length > 5 * 1024 * 1024) {
        throw 'A imagem deve ter no máximo 5 MB.';
      }
      final ext = file.name.split('.').last.toLowerCase();
      final type = ext == 'png' || ext == 'webp' ? ext : 'jpeg';
      final path = '$_userId/${DateTime.now().millisecondsSinceEpoch}.$type';
      await _db.storage
          .from('support-attachments')
          .uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: 'image/$type'),
          );
      final note = _message.text.trim();
      await _db.from('ticket_messages').insert({
        'ticket_id': widget.ticket['id'],
        'sender_id': _userId,
        'message': note.isEmpty ? 'Fotografia enviada' : note,
        'is_admin': false,
        'attachment_path': path,
      });
      _message.clear();
      await _load();
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    }
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: TrText(
        widget.ticket['subject']?.toString() ?? 'Conversa de suporte',
      ),
    ),
    body: Column(
      children: [
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    TrText(
                      widget.ticket['description']?.toString() ?? '',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const Divider(height: 28),
                    ..._messages.map((m) {
                      final mine = m['sender_id'] == _userId;
                      return Align(
                        alignment: mine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 320),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: mine
                                ? AppColors.primarySurface
                                : AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TrText(
                                mine ? 'Você' : 'Suporte BANCA',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(m['message']?.toString() ?? ''),
                              if (m['attachment_path'] != null)
                                _Attachment(
                                  key: ValueKey(m['attachment_path']),
                                  path: m['attachment_path'] as String,
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                    if (_error != null)
                      TrText(
                        _error!,
                        style: const TextStyle(color: AppColors.error),
                      ),
                  ],
                ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                IconButton(
                  tooltip: tr(context, 'Enviar fotografia'),
                  onPressed: _sending ? null : _sendPhoto,
                  icon: const Icon(
                    Icons.add_photo_alternate_outlined,
                    color: AppColors.primary,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _message,
                    minLines: 1,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: tr(context, 'Escreva a sua mensagem...'),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _sending ? null : _send,
                  icon: const Icon(Icons.send, color: AppColors.primary),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Private images are shown through a short-lived link.
class _Attachment extends StatefulWidget {
  const _Attachment({super.key, required this.path});
  final String path;

  @override
  State<_Attachment> createState() => _AttachmentState();
}

class _AttachmentState extends State<_Attachment> {
  late final Future<String> _url = ApiClient.client.storage
      .from('support-attachments')
      .createSignedUrl(widget.path, 3600);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: FutureBuilder<String>(
      future: _url,
      builder: (context, url) => url.data == null
          ? const Icon(Icons.image_outlined)
          : GestureDetector(
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => Dialog(
                  child: InteractiveViewer(child: Image.network(url.data!)),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(url.data!, width: 220, fit: BoxFit.cover),
              ),
            ),
    ),
  );
}
