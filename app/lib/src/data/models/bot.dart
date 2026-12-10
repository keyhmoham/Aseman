import '../../core/l10n/l10n.dart';
import 'agent_humanoid.dart';

/// A bot VM (an agent, or an app) as returned by the bots namespace.
class Bot {
  const Bot({
    required this.id,
    required this.ownerId,
    required this.accountId,
    required this.name,
    this.kind = 'agent',
    required this.vmType,
    required this.status,
    this.imageRef = '',
    this.hasFrontend = false,
    this.avatar = '',
    this.humanoid,
  });

  final String id;
  final String ownerId;
  final String accountId;
  final String name;
  final String kind; // agent | tool (an app)
  final String vmType; // langchain | wasm | docker | container | modal
  final String status; // pending | running | stopped | paused | failed
  final String imageRef;
  final bool hasFrontend;

  /// Its picture: a stored file's id, "" when it has none.
  final String avatar;

  /// Platform-default humanoid look (random at create). Personal overrides
  /// live on-device per person and are not stored here.
  final AgentHumanoid? humanoid;

  bool get isAgent => kind == 'agent';
  bool get isTool => kind == 'tool';
  bool get isTheme => kind == 'theme';

  /// Built-in Decillion assistant or lead — personal assistant chat, not a New-chat peer.
  bool get isBuiltin =>
      imageRef == 'decillion-chat' || imageRef == 'decillion.wasm';

  /// The space's own computer (its sandbox), shown as the space's files
  /// rather than as an app. Matches the backend [Bot.IsSandbox] rule.
  bool get isSandbox =>
      isTool &&
      name.startsWith('sbx-') &&
      const {'container', 'docker', 'modal'}.contains(vmType);

  /// A tool whose backend serves microtools over MCP — an external server, a
  /// backend this node runs (Elpian VM, QuickJS or docker) or one installed
  /// into each space's sandbox. It is used through its frontend
  /// (features/tools).
  bool get isUnifiedTool =>
      isTool &&
      !isSandbox &&
      const {'mcp', 'elpian', 'quickjs', 'installed', 'docker'}
          .contains(vmType);

  /// Where a tool's backend runs, for display: External, Managed (with its
  /// runtime) or Installed.
  String get toolModeLabel => switch (vmType) {
        'mcp' => appL10n.externalLabel,
        'installed' => appL10n.installed,
        'elpian' => appL10n.managedElpianVm,
        'quickjs' => appL10n.managedQuickjs,
        'docker' => appL10n.managedDocker,
        _ => appL10n.app,
      };

  /// The same bot with another picture.
  Bot withAvatar(String avatar) => Bot(
        id: id,
        ownerId: ownerId,
        accountId: accountId,
        name: name,
        kind: kind,
        vmType: vmType,
        status: status,
        imageRef: imageRef,
        hasFrontend: hasFrontend,
        avatar: avatar,
        humanoid: humanoid,
      );

  /// What it is, for display: an agent, an app, or a theme.
  String get kindLabel =>
      isTheme ? appL10n.theme : (isAgent ? 'Agent' : 'App');

  factory Bot.fromJson(Map<String, dynamic> json) => Bot(
        id: json['id'] as String? ?? '',
        ownerId: json['owner_id'] as String? ?? '',
        accountId: json['account_id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        kind: json['kind'] as String? ?? 'agent',
        vmType: json['vm_type'] as String? ?? 'docker',
        status: json['status'] as String? ?? 'pending',
        imageRef: json['image_ref'] as String? ?? '',
        hasFrontend: json['has_frontend'] as bool? ?? false,
        avatar: '${json['avatar'] ?? ''}',
        humanoid: AgentHumanoid.tryParse(json['humanoid']),
      );
}

/// A marketplace listing, optionally joined with its bot.
class MarketListing {
  const MarketListing({
    required this.id,
    required this.publisherId,
    required this.botId,
    required this.type,
    required this.name,
    this.description = '',
    this.price = 0,
    this.category = '',
    this.installs = 0,
    this.status = 'active',
    this.bot,
    this.avatar = '',
  });

  final String id;
  final String publisherId;
  final String botId;
  final String type; // agent | tool (an app) | theme
  final String name;
  final String description;
  final int price;
  final String category;
  final int installs;
  final String status;
  final Bot? bot;

  /// The listed bot's picture: a stored file's id, "" when it has none.
  final String avatar;

  bool get isApp => type == 'tool';
  bool get isTheme => type == 'theme';

  /// What it lists, for display: an agent, an app, or a theme.
  String get kindLabel =>
      isTheme ? appL10n.theme : (isAgent ? 'Agent' : 'App');
  bool get isAgent => type == 'agent';

  factory MarketListing.fromJson(Map<String, dynamic> json) {
    final botJson = json['bot'];
    return MarketListing(
      id: json['id'] as String? ?? '',
      publisherId: json['publisher_id'] as String? ?? '',
      botId: json['bot_id'] as String? ?? '',
      type: json['type'] as String? ?? 'agent',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      price: (json['price'] as num?)?.toInt() ?? 0,
      category: json['category'] as String? ?? '',
      installs: (json['installs'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'active',
      bot: botJson is Map<String, dynamic> ? Bot.fromJson(botJson) : null,
      avatar: '${json['avatar'] ?? ''}',
    );
  }
}

/// A wallet as returned by the finance namespace.
class Wallet {
  const Wallet({required this.balance, required this.locked});

  final int balance;
  final int locked;

  int get available => balance - locked;

  factory Wallet.fromJson(Map<String, dynamic> json) => Wallet(
        balance: (json['balance'] as num?)?.toInt() ?? 0,
        locked: (json['locked'] as num?)?.toInt() ?? 0,
      );
}

/// A user account summary.
class AccountSummary {
  const AccountSummary({
    required this.id,
    required this.handle,
    this.kind = 'user',
    this.status = 'active',
    this.avatar = '',
  });

  final String id;
  final String handle;
  final String kind;
  final String status;

  /// The account's picture: a stored file's id, "" when it has none.
  final String avatar;

  factory AccountSummary.fromJson(Map<String, dynamic> json) => AccountSummary(
        id: json['id'] as String? ?? '',
        handle: json['handle'] as String? ?? '',
        kind: json['kind'] as String? ?? 'user',
        status: json['status'] as String? ?? 'active',
        avatar: '${json['avatar'] ?? ''}',
      );
}
