import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_config.dart';
import '../state/lobby_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import '../widgets/centered_content.dart';
import '../widgets/player_avatar.dart';
import '../widgets/ui/chunky_button.dart';
import '../widgets/ui/glass_card.dart';
import '../widgets/ui/party_background.dart';
import 'game_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final _nameController = TextEditingController();
  final _focus = FocusNode();
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _add() {
    final error = context.read<LobbyController>().addPlayer(
      _nameController.text,
    );
    setState(() => _error = error);
    if (error == null) _nameController.clear();
    _focus.requestFocus();
  }

  void _play() {
    FocusScope.of(context).unfocus();
    final lobby = context.read<LobbyController>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            GameScreen(playerNames: lobby.players, useMock: lobby.useMock),
      ),
    );
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => const _SettingsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lobby = context.watch<LobbyController>();
    final players = lobby.players;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final missing = LobbyController.minPlayers - players.length;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: PartyBackground(
        child: SafeArea(
          child: CenteredContent(
            maxWidth: 600,
            child: Column(
              children: [
                // Tudo que fica acima do botão rola junto: com o teclado
                // aberto a área encolhe e nada estoura.
                Expanded(
                  child: CustomScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    slivers: [
                      SliverToBoxAdapter(
                        child: _Header(
                          compact: keyboardOpen,
                          onSettings: _openSettings,
                        ),
                      ),
                      SliverToBoxAdapter(child: _addField()),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
                          child: Row(
                            children: [
                              Text('JOGADORES', style: AppText.label(13)),
                              const SizedBox(width: 8),
                              Pill(
                                text:
                                    '${players.length}/${LobbyController.maxPlayers}',
                                color: AppColors.glassStrong,
                                textColor: AppColors.text,
                              ),
                              const SizedBox(width: 8),
                              if (players.length > 1)
                                Expanded(
                                  child: Text(
                                    'segure e arraste ↕',
                                    textAlign: TextAlign.end,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.text(
                                      12,
                                      color: AppColors.textFaint,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (players.isEmpty)
                        const SliverToBoxAdapter(child: _EmptyPlayers())
                      else
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverReorderableList(
                            itemCount: players.length,
                            onReorderItem: lobby.reorder,
                            proxyDecorator: (child, _, _) => Material(
                              color: Colors.transparent,
                              child: Transform.scale(scale: 1.03, child: child),
                            ),
                            itemBuilder: (context, i) =>
                                ReorderableDelayedDragStartListener(
                                  key: ValueKey(players[i]),
                                  index: i,
                                  child: _PlayerTile(
                                    name: players[i],
                                    index: i,
                                    onRemove: () => lobby.removePlayer(i),
                                  ),
                                ),
                          ),
                        ),
                      const SliverToBoxAdapter(child: SizedBox(height: 16)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (lobby.useMock && !keyboardOpen)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GestureDetector(
                            onTap: _openSettings,
                            child: const Pill(
                              text: 'Modo teste ligado',
                              icon: Icons.science_rounded,
                              color: AppColors.yellow,
                            ),
                          ),
                        ),
                      ChunkyButton(
                        label: lobby.canStart
                            ? 'JOGAR!'
                            : 'Falta${missing > 1 ? 'm' : ''} $missing jogador${missing > 1 ? 'es' : ''}',
                        icon: lobby.canStart ? Icons.play_arrow_rounded : null,
                        color: AppColors.pink,
                        height: 64,
                        fontSize: 24,
                        onPressed: lobby.canStart ? _play : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _addField() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: TextField(
              controller: _nameController,
              focusNode: _focus,
              textCapitalization: TextCapitalization.words,
              maxLength: LobbyController.maxNameLength,
              style: AppText.text(18, weight: FontWeight.w700),
              decoration: InputDecoration(
                hintText: 'Nome do jogador',
                prefixIcon: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: AppColors.textMuted,
                ),
                errorText: _error,
                counterText: '',
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _add(),
            ),
          ),
          const SizedBox(width: 10),
          ChunkyButton.icon(
            icon: Icons.add_rounded,
            color: AppColors.mint,
            height: 58,
            onPressed: _add,
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.compact, required this.onSettings});

  final bool compact;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final logo = _Logo(size: compact ? 44 : 88);
    final title = ShaderMask(
      shaderCallback: (r) =>
          const LinearGradient(colors: [AppColors.yellow, AppColors.pink])
              .createShader(r),
      child: Text(
        'GuessIt',
        style: AppText.title(compact ? 30 : 52, color: Colors.white),
      ),
    );

    return Stack(
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, compact ? 12 : 28, 24, 12),
            child: compact
                ? Row(
                    children: [
                      logo,
                      const SizedBox(width: 12),
                      Flexible(
                        child: FittedBox(fit: BoxFit.scaleDown, child: title),
                      ),
                    ],
                  )
                : SizedBox(
                    width: double.infinity,
                    child: Column(
                      children: [
                        logo,
                        const SizedBox(height: 14),
                        title,
                        const SizedBox(height: 6),
                        Text(
                          'Chegue mais perto. Sem estourar! 🎯',
                          textAlign: TextAlign.center,
                          style: AppText.text(17, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: IconButton(
            tooltip: 'Configurações',
            onPressed: onSettings,
            icon: const Icon(Icons.tune_rounded, color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }
}

/// Logo: "dado" inclinado com um ponto de interrogação.
class _Logo extends StatelessWidget {
  const _Logo({required this.size});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.18,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.28),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.yellow, AppColors.orange, AppColors.pink],
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.pink.withValues(alpha: 0.55),
              blurRadius: size * 0.4,
              offset: Offset(0, size * 0.12),
            ),
          ],
        ),
        child: Text(
          '?',
          style: AppText.title(size * 0.68, color: Colors.white, height: 1),
        ),
      ),
    );
  }
}

class _PlayerTile extends StatelessWidget {
  const _PlayerTile({
    required this.name,
    required this.index,
    required this.onRemove,
  });

  final String name;
  final int index;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: GlassCard(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        radius: 22,
        child: Row(
          children: [
            PlayerAvatar(name: name, index: index),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title(20, weight: FontWeight.w600),
                  ),
                  Text(
                    '${index + 1}º a jogar',
                    style: AppText.text(13, color: AppColors.textFaint),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Remover $name',
              onPressed: onRemove,
              icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
            ),
            ReorderableDragStartListener(
              index: index,
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(
                  Icons.drag_indicator_rounded,
                  color: AppColors.textFaint,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyPlayers extends StatelessWidget {
  const _EmptyPlayers();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: GlassCard(
        child: Column(
          children: [
            const Text('🦊 🐸 🐼', style: TextStyle(fontSize: 34)),
            const SizedBox(height: 8),
            Text('Chame a galera!', style: AppText.title(20)),
            const SizedBox(height: 4),
            Text(
              'Adicione pelo menos ${LobbyController.minPlayers} jogadores para começar.',
              textAlign: TextAlign.center,
              style: AppText.text(15, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSheet extends StatelessWidget {
  const _SettingsSheet();

  @override
  Widget build(BuildContext context) {
    final lobby = context.watch<LobbyController>();
    final noKey = !AppConfig.hasRemoteConfig;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Configurações', style: AppText.title(24)),
            const SizedBox(height: 12),
            GlassCard(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: lobby.useMock,
                onChanged: lobby.setUseMock,
                title: Text('🧪 Modo teste', style: AppText.title(18)),
                subtitle: Text(
                  noKey
                      ? 'Perguntas offline. Nenhum servidor de perguntas (API_URL) foi configurado; '
                            'desligue para ver o erro da API.'
                      : 'Perguntas offline, sem gastar a cota da IA.',
                  style: AppText.text(14, color: AppColors.textMuted),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
