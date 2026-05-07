import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/config/api_config.dart';
import '../models/note.dart';
import '../models/note_task.dart';
import '../models/translate_language.dart';
import '../providers/auth_provider.dart';
import '../providers/notes_provider.dart';
import '../services/translate_api_client.dart';
import '../widgets/note_flow_bottom_bar_item.dart';
import '../widgets/note_preview_card.dart';

const Color _kBg = Color(0xFFF9F8FD);
const Color _kPurple = Color(0xFFA78BFA);
const Color _kPurpleDeep = Color(0xFF6B46C1);

bool _isRtlLanguage(String code) {
  final base = code.split(RegExp('[-_]')).first.toLowerCase();
  const rtl = <String>{
    'ar',
    'arc',
    'dv',
    'fa',
    'ha',
    'he',
    'iw',
    'khw',
    'ks',
    'ku',
    'ps',
    'sd',
    'ug',
    'ur',
    'yi',
  };
  return rtl.contains(base);
}

class TranslateTaskScreen extends StatefulWidget {
  const TranslateTaskScreen({super.key, required this.note});

  final Note note;

  @override
  State<TranslateTaskScreen> createState() => _TranslateTaskScreenState();
}

class _TranslateTaskScreenState extends State<TranslateTaskScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _rotationController;

  List<TranslateLanguage> _languages = [];
  bool _loadingLanguages = true;
  String? _languageLoadError;

  TranslateLanguage? _targetLanguage;
  bool _showTranslated = false;
  bool _translating = false;
  bool _saving = false;

  String _translatedTitle = '';
  String _translatedDescription = '';
  List<String> _translatedItems = [];
  String? _detectedSource;

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLanguages());
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  Future<void> _loadLanguages() async {
    final auth = context.read<AuthProvider>();
    final token = await auth.readAccessToken();
    if (!mounted) return;
    if (token == null || token.isEmpty) {
      setState(() {
        _loadingLanguages = false;
        _languageLoadError = 'Sign in to use translation.';
      });
      return;
    }

    try {
      final client = TranslateApiClient(ApiConfig.baseUrl);
      final list = await client.listLanguages(token);
      if (!mounted) return;
      setState(() {
        _languages = list;
        _loadingLanguages = false;
        _languageLoadError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingLanguages = false;
        _languageLoadError =
            e is TranslateApiException ? e.message : 'Could not load languages.';
      });
    }
  }

  Future<void> _pickLanguage() async {
    if (_languages.isEmpty) return;
    final picked = await showModalBottomSheet<TranslateLanguage>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _LanguagePickerSheet(languages: _languages),
    );
    if (picked != null && mounted) {
      setState(() {
        _targetLanguage = picked;
        _showTranslated = false;
      });
    }
  }

  Future<void> _runTranslate() async {
    final lang = _targetLanguage;
    if (lang == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a target language first.')),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final token = await auth.readAccessToken();
    if (!mounted) return;
    if (token == null || token.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in to translate.')),
      );
      return;
    }

    setState(() => _translating = true);
    try {
      final client = TranslateApiClient(ApiConfig.baseUrl);
      final itemsIn =
          widget.note.items != null && widget.note.items!.isNotEmpty ? widget.note.items! : null;
      final result = await client.translate(
        token,
        target: lang.code,
        title: widget.note.title,
        description: widget.note.description,
        items: itemsIn,
      );
      if (!mounted) return;
      setState(() {
        _translatedTitle = result.title;
        _translatedDescription = result.description;
        _translatedItems = List<String>.from(result.items);
        _detectedSource = result.detectedSource;
        _showTranslated = true;
        _translating = false;
      });
      _rotationController.forward(from: 0);
    } catch (e) {
      if (!mounted) return;
      setState(() => _translating = false);
      final msg = e is TranslateApiException ? e.message : 'Translation failed.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  bool get _hasTranslation =>
      _translatedTitle.isNotEmpty ||
      _translatedDescription.isNotEmpty ||
      _translatedItems.isNotEmpty;

  /// Resolve Google language code to the label from our cached list (e.g. `en` → English).
  String? _lookupLanguageName(String? code) {
    if (code == null || code.isEmpty) return null;
    final normalized = code.toLowerCase();
    for (final lang in _languages) {
      if (lang.code.toLowerCase() == normalized) return lang.name;
      final base = lang.code.split(RegExp('[-_]')).first.toLowerCase();
      if (base == normalized.split(RegExp('[-_]')).first.toLowerCase()) {
        return lang.name;
      }
    }
    return null;
  }

  /// Keeps task status; translates titles into [target] (Google auto-detects source).
  Future<List<NoteTask>?> _translateTaskTitlesToTarget({
    required String token,
    required TranslateLanguage target,
    required List<NoteTask> tasks,
  }) async {
    final client = TranslateApiClient(ApiConfig.baseUrl);
    final result = await client.translate(
      token,
      target: target.code,
      title: '',
      description: '',
      items: tasks.map((t) => t.title).toList(),
    );
    if (result.items.length != tasks.length) return null;
    return List.generate(
      tasks.length,
      (i) => tasks[i].copyWith(title: result.items[i]),
    );
  }

  Future<void> _saveTranslated() async {
    if (!_hasTranslation) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Translate the note before saving.')),
      );
      return;
    }

    setState(() => _saving = true);
    final provider = context.read<NotesProvider>();
    final origItems = widget.note.items;
    List<String>? itemsToPersist;
    if (origItems != null && origItems.isNotEmpty) {
      itemsToPersist = _translatedItems.length == origItems.length
          ? List<String>.from(_translatedItems)
          : List<String>.from(origItems);
    }

    List<NoteTask>? tasksForSave = widget.note.tasks;
    final lang = _targetLanguage;
    final auth = context.read<AuthProvider>();
    final token = await auth.readAccessToken();
    if (tasksForSave != null &&
        tasksForSave.isNotEmpty &&
        lang != null &&
        token != null &&
        token.isNotEmpty) {
      try {
        final translatedTasks = await _translateTaskTitlesToTarget(
          token: token,
          target: lang,
          tasks: tasksForSave,
        );
        if (translatedTasks != null) {
          tasksForSave = translatedTasks;
        }
      } catch (e, st) {
        debugPrint('Could not translate extracted tasks on save: $e\n$st');
      }
    }

    final noteToSave = widget.note.copyWith(
      title: _translatedTitle,
      description: _translatedDescription,
      items: itemsToPersist,
      clearItems: origItems == null || origItems.isEmpty,
      tasks: tasksForSave,
    );
    final saved = await provider.saveNote(noteToSave);
    if (!mounted) return;
    setState(() => _saving = false);
    if (saved == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.lastError ?? 'Could not save note.')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Translated note saved.')),
    );
    Navigator.of(context).pop(saved);
  }

  void _onModeTap(bool wantTranslated) {
    if (wantTranslated &&
        _translatedTitle.isEmpty &&
        _translatedDescription.isEmpty &&
        _translatedItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Translate the note first.')),
      );
      return;
    }
    setState(() => _showTranslated = wantTranslated);
  }

  Widget _buildModeUnderlineTabs() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _modeUnderlineTab(
          label: 'Original',
          selected: !_showTranslated,
          onTap: () => _onModeTap(false),
        ),
        const SizedBox(width: 28),
        _modeUnderlineTab(
          label: 'Translated',
          selected: _showTranslated,
          onTap: () => _onModeTap(true),
        ),
      ],
    );
  }

  Widget _modeUnderlineTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 4, 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 15,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? _kPurpleDeep : Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 6),
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              height: 3,
              width: selected ? 76 : 0,
              decoration: BoxDecoration(
                color: _kPurple,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _translateFab() {
    final ready =
        !_translating && !_saving && _targetLanguage != null && _languages.isNotEmpty;
    return GestureDetector(
      onTap: () {
        if (_translating || _saving) return;
        _runTranslate();
      },
      child: Opacity(
        opacity: (_translating || _saving) ? 1.0 : (ready ? 1.0 : 0.45),
        child: Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: _kPurple,
            shape: BoxShape.circle,
          ),
          child: _translating
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : RotationTransition(
                  turns: CurvedAnimation(
                    parent: _rotationController,
                    curve: Curves.easeInOut,
                  ),
                  child: const Icon(
                    Icons.translate_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigation(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      color: Colors.transparent,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_translating || _saving)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: const LinearProgressIndicator(
                    minHeight: 2,
                    color: _kPurple,
                    backgroundColor: Color(0xFFE9E4F5),
                  ),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Center(
                    child: NoteFlowBottomBarItem(
                      icon: Icons.article_outlined,
                      label: 'Note',
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Center(child: _translateFab()),
                        const SizedBox(height: 2),
                        Text(
                          'Translate',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade700,
                            fontFamily: 'Roboto',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: NoteFlowBottomBarItem(
                      icon: Icons.language,
                      label: 'Language',
                      isActive: true,
                      enabled: _languages.isNotEmpty,
                      onTap: _pickLanguage,
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: NoteFlowBottomBarItem(
                      icon: Icons.save_outlined,
                      label: 'Save',
                      enabled: _hasTranslation && !_translating && !_saving,
                      loading: _saving,
                      onTap: _saveTranslated,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${_languages.length} languages · Google Translate',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
                fontFamily: 'Roboto',
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Language line under Original / Translated tabs (source vs target).
  Widget _buildLanguageContextRow() {
    if (_showTranslated) {
      if (_targetLanguage != null) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                Icons.translate_rounded,
                size: 18,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _targetLanguage!.name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade800,
                      fontFamily: 'Roboto',
                    ),
                  ),
                  if (_hasTranslation && _detectedSource != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'From ${_lookupLanguageName(_detectedSource) ?? _detectedSource}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontFamily: 'Roboto',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      }
      return Text(
        'Pick a target language using Language below.',
        style: TextStyle(
          fontSize: 13,
          color: Colors.grey.shade600,
          fontFamily: 'Roboto',
        ),
      );
    }

    final srcCode = _detectedSource;
    final srcName = _lookupLanguageName(srcCode);
    final srcLine = srcCode != null
        ? (srcName != null ? '$srcName ($srcCode)' : srcCode)
        : null;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            Icons.article_outlined,
            size: 18,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            srcLine ??
                'Original text · translate once to detect the language',
            style: TextStyle(
              fontSize: 13,
              fontWeight: srcLine != null ? FontWeight.w600 : FontWeight.w500,
              color: Colors.grey.shade800,
              fontFamily: 'Roboto',
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final dateTime = widget.note.dateTimeLabel;
    final split = NoteFormatting.splitDateTimeLabel(dateTime);
    final dateLine = split[0];
    final timeLine = split[1];

    final displayTitle =
        _showTranslated ? _translatedTitle : widget.note.title;
    final displayDescription =
        _showTranslated ? _translatedDescription : widget.note.description;

    final TextDirection textDirection;
    if (_showTranslated && _targetLanguage != null) {
      textDirection = _isRtlLanguage(_targetLanguage!.code)
          ? TextDirection.rtl
          : TextDirection.ltr;
    } else if (!_showTranslated && _detectedSource != null) {
      textDirection = _isRtlLanguage(_detectedSource!)
          ? TextDirection.rtl
          : TextDirection.ltr;
    } else {
      textDirection = TextDirection.ltr;
    }
    final textAlign =
        textDirection == TextDirection.rtl ? TextAlign.right : TextAlign.left;

    final descriptionStyle = TextStyle(
      fontSize: 14,
      color: _showTranslated ? Colors.black87 : Colors.black54,
      height: 1.5,
      fontFamily: 'Roboto',
    );

    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0),
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            elevation: 2,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black87),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ),
        leadingWidth: 56,
        centerTitle: true,
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              dateLine,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                fontFamily: 'Roboto',
              ),
            ),
            if (timeLine.isNotEmpty)
              Text(
                timeLine,
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Roboto',
                ),
              ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: _kPurpleDeep,
              backgroundImage: AssetImage('assets/images/profile_picture.png'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_loadingLanguages)
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(color: _kPurple),
                ),
              )
            else if (_languageLoadError != null)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Material(
                        color: const Color(0xFFFFF4F4),
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                          child: Row(
                            children: [
                              Icon(Icons.warning_amber_rounded,
                                  color: Colors.red.shade700, size: 26),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _languageLoadError!,
                                  style: TextStyle(
                                    color: Colors.red.shade900,
                                    fontSize: 14,
                                    height: 1.35,
                                    fontFamily: 'Roboto',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () {
                            setState(() {
                              _loadingLanguages = true;
                              _languageLoadError = null;
                            });
                            _loadLanguages();
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: _kPurple,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: const Text(
                            'Retry',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Roboto',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      NotePreviewCard(note: widget.note),
                      const SizedBox(height: 18),
                      _buildModeUnderlineTabs(),
                      const SizedBox(height: 12),
                      _buildLanguageContextRow(),
                      const SizedBox(height: 12),
                      Text(
                        displayTitle,
                        textDirection: textDirection,
                        textAlign: textAlign,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          height: 1.3,
                          fontFamily: 'Roboto',
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (!_showTranslated &&
                          widget.note.items != null &&
                          widget.note.items!.isNotEmpty)
                        ...widget.note.items!.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 6.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '• ',
                                  style: TextStyle(fontSize: 16, height: 1.4),
                                ),
                                Expanded(
                                  child: Text(
                                    item,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      color: Colors.black87,
                                      height: 1.4,
                                      fontFamily: 'Roboto',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else if (_showTranslated && _translatedItems.isNotEmpty)
                        ..._translatedItems.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 6.0),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '• ',
                                  style: TextStyle(fontSize: 16, height: 1.4),
                                ),
                                Expanded(
                                  child: Text(
                                    item,
                                    textDirection: textDirection,
                                    textAlign: textAlign,
                                    style: descriptionStyle,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        Text(
                          displayDescription,
                          textDirection: textDirection,
                          textAlign: textAlign,
                          style: descriptionStyle,
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: (!_loadingLanguages && _languageLoadError == null)
          ? _buildBottomNavigation(context)
          : null,
    );
  }
}

class _LanguagePickerSheet extends StatefulWidget {
  const _LanguagePickerSheet({required this.languages});

  final List<TranslateLanguage> languages;

  @override
  State<_LanguagePickerSheet> createState() => _LanguagePickerSheetState();
}

class _LanguagePickerSheetState extends State<_LanguagePickerSheet> {
  final TextEditingController _queryController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  String _filter = '';

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _queryController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _filter.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.languages
        : widget.languages.where((l) {
            return l.name.toLowerCase().contains(q) ||
                l.code.toLowerCase().contains(q);
          }).toList();

    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final searchFocused = _searchFocus.hasFocus;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.88,
        child: Container(
          decoration: const BoxDecoration(
            color: _kBg,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
                child: Row(
                  children: [
                    const Text(
                      'Choose language',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Roboto',
                        color: Colors.black87,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      color: Colors.black87,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: searchFocused ? _kPurpleDeep : Colors.grey.shade300,
                      width: searchFocused ? 2 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.centerLeft,
                  child: TextField(
                    controller: _queryController,
                    focusNode: _searchFocus,
                    onChanged: (v) => setState(() => _filter = v),
                    style: const TextStyle(
                      fontFamily: 'Roboto',
                      fontSize: 15,
                      color: Colors.black87,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Search languages',
                      hintStyle: TextStyle(
                        fontFamily: 'Roboto',
                        fontSize: 14,
                        color: Colors.grey.shade600,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 22,
                        color: Colors.grey.shade700,
                      ),
                      prefixIconConstraints:
                          const BoxConstraints(minWidth: 44, maxHeight: 48),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.fromLTRB(0, 14, 14, 14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    child: filtered.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                q.isEmpty
                                    ? 'No languages loaded.'
                                    : 'No languages match “$_filter”.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.grey.shade700,
                                  fontFamily: 'Roboto',
                                ),
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) => Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: Colors.grey.shade200,
                            ),
                            itemBuilder: (context, index) {
                              final lang = filtered[index];
                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                title: Text(
                                  lang.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'Roboto',
                                    color: Colors.black87,
                                  ),
                                ),
                                subtitle: Text(
                                  lang.code,
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 13,
                                    fontFamily: 'Roboto',
                                  ),
                                ),
                                trailing: Icon(
                                  Icons.chevron_right_rounded,
                                  color: Colors.grey.shade400,
                                ),
                                onTap: () => Navigator.pop(context, lang),
                              );
                            },
                          ),
                  ),
                ),
              ),
              SizedBox(height: MediaQuery.paddingOf(context).bottom + 8),
            ],
          ),
        ),
      ),
    );
  }
}
