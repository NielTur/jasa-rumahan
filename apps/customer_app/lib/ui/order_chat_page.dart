import 'dart:async';

import 'package:core/core.dart';
import 'package:flutter/material.dart';

import '../service/customer_chat_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class OrderChatPage extends StatefulWidget {
  final String orderCode;
  final String mitraName;

  const OrderChatPage({
    super.key,
    required this.orderCode,
    required this.mitraName,
  });

  @override
  State<OrderChatPage> createState() => _OrderChatPageState();
}

class _OrderChatPageState extends State<OrderChatPage> {
  final CustomerChatService _chatService = CustomerChatService();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  OrderChatThread? _thread;
  Timer? _pollTimer;
  bool _loading = true;
  bool _refreshing = false;
  bool _sending = false;
  String? _error;

  static const List<String> _quickReplies = [
    'Halo Pak, posisi sudah di mana?',
    'Patokan rumah sesuai catatan ya Pak.',
    'Silakan langsung masuk lewat pagar depan.',
    'Terima kasih banyak Pak!',
  ];

  @override
  void initState() {
    super.initState();
    _loadMessages(initial: true);
    _pollTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => _loadMessages(),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages({bool initial = false}) async {
    if (_refreshing) return;
    _refreshing = true;

    if (initial && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final prevCount = _thread?.messages.length ?? 0;
      final thread = await _chatService.getMessages(widget.orderCode);
      if (!mounted) return;

      setState(() {
        _thread = thread;
        _loading = false;
        _error = null;
      });

      if (thread.messages.length > prevCount) {
        _scrollToBottom();
      }
    } catch (e) {
      if (!mounted) return;
      if (initial) {
        setState(() {
          _error = e is ApiException ? e.message : 'Gagal memuat percakapan.';
          _loading = false;
        });
      }
    } finally {
      _refreshing = false;
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);

    try {
      await _chatService.sendMessage(
        orderCode: widget.orderCode,
        body: text,
      );
      if (!mounted) return;

      if (preset == null) {
        _controller.clear();
      }
      await _loadMessages();
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      final msg = e is ApiException ? e.message : 'Gagal mengirim pesan.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: AppColors.coralDanger,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  String _timeLabel(DateTime? dt) {
    if (dt == null) return '';
    return AppFormatters.time(dt);
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _thread?.canSend ?? false;

    return Scaffold(
      backgroundColor: AppColors.canvasCream,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.mitraName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              'Chat Aplikasi · #${widget.orderCode}',
              style: AppTheme.mono(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: AppColors.mutedStone,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _refreshing ? null : () => _loadMessages(),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Perbarui pesan',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.forum_outlined,
                      size: 44,
                      color: AppColors.mutedStone,
                    ),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: () => _loadMessages(initial: true),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : Column(
              children: [
                Expanded(child: _buildMessageList()),
                if (canSend) _buildQuickChips(),
                _buildComposer(canSend),
              ],
            ),
    );
  }

  Widget _buildMessageList() {
    final messages = _thread?.messages ?? const [];

    if (messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.mintTint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: AppColors.forestDeep,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Mulai obrolan dengan mitra',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Tanyakan posisi mitra atau berikan patokan rumah langsung di aplikasi.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      itemCount: messages.length,
      itemBuilder: (context, index) {
        final msg = messages[index];
        final isMine = msg.senderRole == 'customer';

        return Align(
          alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.76,
            ),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isMine ? AppColors.forestDeep : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isMine ? 16 : 4),
                bottomRight: Radius.circular(isMine ? 4 : 16),
              ),
              border: isMine
                  ? null
                  : Border.all(color: AppColors.borderHairline),
            ),
            child: Column(
              crossAxisAlignment:
                  isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (!isMine)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      msg.senderName,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.emeraldActive,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                Text(
                  msg.body,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isMine ? Colors.white : AppColors.charcoalSlate,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _timeLabel(msg.createdAt),
                  style: AppTheme.mono(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: isMine ? Colors.white70 : AppColors.mutedStone,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickChips() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: _quickReplies.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final text = _quickReplies[index];
          return ActionChip(
            backgroundColor: AppColors.surfaceSand,
            label: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.charcoalSlate,
              ),
            ),
            onPressed: _sending ? null : () => _send(text),
          );
        },
      ),
    );
  }

  Widget _buildComposer(bool canSend) {
    if (!canSend) {
      return SafeArea(
        top: false,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          color: AppColors.surfaceSand,
          child: Text(
            'Percakapan ditutup karena pesanan telah selesai atau dibatalkan.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.borderHairline)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: const InputDecoration(
                  hintText: 'Tulis pesan untuk mitra...',
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              height: 48,
              width: 48,
              child: FilledButton(
                onPressed: _sending ? null : () => _send(),
                style: FilledButton.styleFrom(
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
