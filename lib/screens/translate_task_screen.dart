import 'package:flutter/material.dart';
import '../services/groq_service.dart';

class TranslateTaskScreen extends StatefulWidget {
  const TranslateTaskScreen({super.key, required this.note});

  final Map<String, dynamic> note;

  @override
  State<TranslateTaskScreen> createState() => _TranslateTaskScreenState();
}

class _TranslateTaskScreenState extends State<TranslateTaskScreen>
    with SingleTickerProviderStateMixin {
  static const _languages = ['Arabic', 'Urdu', 'French', 'Spanish', 'Chinese'];
  static const _rtlLanguages = {'Arabic', 'Urdu'};

  String _selectedLanguage = 'Arabic';
  bool _isTranslating = false;
  bool _showTranslated = false;
  String _translatedTitle = '';
  String _translatedDescription = '';
  String? _error;

  late final AnimationController _rotationController;

  bool get _isRtl => _rtlLanguages.contains(_selectedLanguage);

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
  }

  @override
  void dispose() {
    _rotationController.dispose();
    super.dispose();
  }

  List<String> _splitDateTime(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return ['', ''];
    final parts = trimmed.split(RegExp(r'\s+'));
    final timeIndex = parts.indexWhere((p) => p.contains(':'));
    if (timeIndex != -1) {
      return [
        parts.sublist(0, timeIndex).join(' '),
        parts.sublist(timeIndex).join(' '),
      ];
    }
    return [trimmed, ''];
  }

  Future<void> _translate() async {
    final titleEn = widget.note['title'] as String? ?? '';
    final descriptionEn = widget.note['description'] as String? ?? '';

    setState(() {
      _isTranslating = true;
      _error = null;
    });
    _rotationController.repeat();

    try {
      final result = await GroqService.instance.translateNote(
        title: titleEn,
        description: descriptionEn,
        targetLanguage: _selectedLanguage,
      );
      if (mounted) {
        setState(() {
          _translatedTitle = result.title;
          _translatedDescription = result.description;
          _showTranslated = true;
        });
      }
    } on GroqException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Translation failed. Please try again.');
    } finally {
      _rotationController.stop();
      _rotationController.reset();
      if (mounted) setState(() => _isTranslating = false);
    }
  }

  void _pickLanguage() {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _LanguagePicker(
        languages: _languages,
        selected: _selectedLanguage,
        onSelect: (lang) {
          Navigator.pop(context);
          setState(() {
            _selectedLanguage = lang;
            _showTranslated = false;
            _error = null;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleEn = widget.note['title'] as String? ?? '';
    final descriptionEn = widget.note['description'] as String? ?? '';
    final dateTime = widget.note['dateTime'] as String? ?? '';
    final split = _splitDateTime(dateTime);
    final dateLine = split[0];
    final timeLine = split[1];

    final displayTitle = _showTranslated ? _translatedTitle : titleEn;
    final displayDescription = _showTranslated ? _translatedDescription : descriptionEn;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F8FD),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF9F8FD),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: Column(
          children: [
            Text(
              dateLine,
              style: const TextStyle(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (timeLine.isNotEmpty)
              Text(
                timeLine,
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: Color(0xFF6B46C1),
              backgroundImage: AssetImage('assets/images/profile_picture.png'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),

              // Language badge
              if (_showTranslated)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6B46C1).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _selectedLanguage,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF6B46C1),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => setState(() => _showTranslated = false),
                        child: const Text(
                          'Show original',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.black45,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Error banner
              if (_error != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline,
                          color: Colors.red, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(
                              fontSize: 12, color: Colors.red),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _error = null),
                        child: const Icon(Icons.close,
                            size: 14, color: Colors.red),
                      ),
                    ],
                  ),
                ),

              // Title
              Text(
                displayTitle,
                textDirection: (_showTranslated && _isRtl)
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                textAlign: (_showTranslated && _isRtl)
                    ? TextAlign.right
                    : TextAlign.left,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),

              // Description
              Text(
                displayDescription,
                textDirection: (_showTranslated && _isRtl)
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                textAlign: (_showTranslated && _isRtl)
                    ? TextAlign.right
                    : TextAlign.left,
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.black54,
                  height: 1.6,
                ),
              ),

              const Spacer(),

              // Bottom action row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Translate / loading button
                  InkWell(
                    onTap: _isTranslating ? null : _translate,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2D2D2D),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_isTranslating)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    Color(0xFF3B82F6)),
                              ),
                            )
                          else
                            RotationTransition(
                              turns: CurvedAnimation(
                                parent: _rotationController,
                                curve: Curves.easeInOut,
                              ),
                              child: const Icon(Icons.language,
                                  color: Color(0xFF3B82F6), size: 16),
                            ),
                          const SizedBox(width: 6),
                          Text(
                            _isTranslating ? 'Translating…' : 'Translate',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Language picker
                  InkWell(
                    onTap: _pickLanguage,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2D2D2D),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.keyboard_arrow_down,
                              color: Colors.white, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            _selectedLanguage,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguagePicker extends StatelessWidget {
  const _LanguagePicker({
    required this.languages,
    required this.selected,
    required this.onSelect,
  });

  final List<String> languages;
  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Translate to',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          ...languages.map(
            (lang) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(lang,
                  style: const TextStyle(fontSize: 14, color: Colors.black87)),
              trailing: selected == lang
                  ? const Icon(Icons.check, color: Color(0xFF6B46C1), size: 18)
                  : null,
              onTap: () => onSelect(lang),
            ),
          ),
        ],
      ),
    );
  }
}
