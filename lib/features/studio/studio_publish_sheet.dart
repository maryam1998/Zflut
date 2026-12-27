// 📁 مسیر: lib/features/studio/studio_publish_sheet.dart
//
// 👑 فقط مدیر: انتشارِ یک درسِ ساخته‌شده در یکی از کارت‌های موضوعیِ Education stage
// (رایگان یا Pro)، ویرایشِ آن یا برداشتن از انتشار.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/community/community_api.dart';
import '../../core/constants/topic_titles.dart';
import '../../core/models/conversation.dart';
import '../../core/providers/conversation_provider.dart';
import '../../core/storage/local_storage.dart' show localStorageProvider;
import 'edu_lessons.dart';
import 'studio_store.dart';

String _lessonId(ConversationTopic t, ConversationScenario s) {
  final lines = [...s.speakerA, ...s.speakerB];
  return '${t.id}:${lines.isEmpty ? '' : lines.first.level}';
}

class StudioPublishButton extends StatelessWidget {
  final ConversationTopic lesson;
  final ConversationScenario scenario;
  const StudioPublishButton({super.key, required this.lesson, required this.scenario});

  @override
  Widget build(BuildContext context) {
    final fa = Localizations.localeOf(context).languageCode == 'fa';
    final done = EduLessons.byId(_lessonId(lesson, scenario)) != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: OutlinedButton.icon(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => _PublishSheet(lesson: lesson, scenario: scenario),
        ),
        icon: Icon(done ? Icons.check_circle : Icons.publish, size: 18),
        label: Text(done
            ? (fa ? 'منتشر شده — ویرایش' : 'Published — edit')
            : (fa ? 'انتشار در Education stage' : 'Publish to Education stage')),
      ),
    );
  }
}

class _PublishSheet extends ConsumerStatefulWidget {
  final ConversationTopic lesson;
  final ConversationScenario scenario;
  const _PublishSheet({required this.lesson, required this.scenario});

  @override
  ConsumerState<_PublishSheet> createState() => _PublishSheetState();
}

class _PublishSheetState extends ConsumerState<_PublishSheet> {
  late final String _id = _lessonId(widget.lesson, widget.scenario);
  late final EduLesson? _old = EduLessons.byId(_id);
  late final TextEditingController _title =
      TextEditingController(text: _old?.title ?? widget.lesson.topic);
  late final TextEditingController _desc = TextEditingController(text: _old?.context ?? '');
  late bool _free = _old?.free ?? false;
  late String _stage;
  String? _topicId;
  bool _busy = false;
  String? _error;

  bool get _fa => Localizations.localeOf(context).languageCode == 'fa';
  String _t(String f, String e) => _fa ? f : e;

  @override
  void initState() {
    super.initState();
    _topicId = _old?.topicId;
    final from = _topicId?.split('-')[1].toUpperCase() ?? _id.split(':').last;
    _stage = kStudioLevels.contains(from) ? from : 'A1';
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  /// ترتیبِ جمله‌ها همان گفت‌وگو است: A، B، A، B …
  List<Map<String, String>> _lines() {
    final a = widget.scenario.speakerA, b = widget.scenario.speakerB;
    return [
      for (var i = 0; i < a.length || i < b.length; i++) ...[
        if (i < a.length) {'w': 'A', 't': a[i].en},
        if (i < b.length) {'w': 'B', 't': b[i].en},
      ],
    ];
  }

  Future<void> _send({bool remove = false}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final ls = ref.read(localStorageProvider);
    final r = remove
        ? await CommunityApi.eduDelete(_id)
        : await CommunityApi.eduPublish({
            'id': _id,
            'topic': _topicId,
            'title': _title.text.trim(),
            'context': _desc.text.trim(),
            'free': _free,
            'lines': _lines(),
          });
    if (r.ok) await EduLessons.refresh(ls);
    if (!mounted) return;
    if (r.ok) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _busy = false;
        _error = '${_t('انجام نشد', 'Failed')} (${r.error})';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui = Localizations.localeOf(context).languageCode;
    final prefix = 'p-${_stage.toLowerCase()}-';
    final topics = [
      for (final t in ref.watch(allTopicsProvider))
        if (t.kind == 'primary' && t.id.startsWith(prefix)) t,
    ];
    final selected = topics.any((t) => t.id == _topicId) ? _topicId : null;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _title,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(labelText: _t('عنوانِ درس', 'Lesson title')),
          ),
          TextField(
            controller: _desc,
            decoration: InputDecoration(labelText: _t('توضیحِ کوتاه (اختیاری)', 'Short description (optional)')),
          ),
          const SizedBox(height: 12),
          const Text('Education stage', style: TextStyle(fontWeight: FontWeight.w800)),
          Wrap(
            spacing: 8,
            children: [
              for (final lv in kStudioLevels)
                ChoiceChip(
                  label: Text(lv),
                  selected: _stage == lv,
                  onSelected: (_) => setState(() => _stage = lv),
                ),
            ],
          ),
          DropdownButton<String>(
            isExpanded: true,
            value: selected,
            hint: Text(_t('کارتِ موضوعی را انتخاب کن', 'Choose a topic card')),
            items: [
              for (final t in topics)
                DropdownMenuItem(
                  value: t.id,
                  child: Text(topicTitle(t.topic, ui), overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => _topicId = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_t('رایگان', 'Free')),
            subtitle: Text(_free
                ? _t('همه‌ی کاربران می‌بینند', 'Everyone can open it')
                : _t('فقط کاربرانِ Pro', 'Pro users only')),
            value: _free,
            onChanged: (v) => setState(() => _free = v),
          ),
          if (_error != null)
            Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_error!)),
          FilledButton(
            onPressed: _busy || selected == null || _title.text.trim().isEmpty ? null : () => _send(),
            child: Text(_old == null ? _t('انتشار', 'Publish') : _t('ذخیره‌ی تغییرات', 'Save changes')),
          ),
          if (_old != null)
            TextButton(
              onPressed: _busy ? null : () => _send(remove: true),
              child: Text(_t('برداشتن از انتشار', 'Unpublish')),
            ),
        ],
      ),
    );
  }
}
