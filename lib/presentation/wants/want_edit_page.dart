import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../domain/models/cooling_period.dart';
import '../../domain/models/want_category.dart';
import '../../domain/models/want_item.dart';
import '../state/settings_view_model.dart';
import '../state/wants_view_model.dart';
import 'widgets/desire_bar.dart';

/// 登録と編集を兼ねるフォーム。[item] が null なら新規登録。
class WantEditPage extends StatefulWidget {
  const WantEditPage({super.key, this.item});

  final WantItem? item;

  @override
  State<WantEditPage> createState() => _WantEditPageState();
}

class _WantEditPageState extends State<WantEditPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _price;
  late final TextEditingController _url;
  late final TextEditingController _memo;

  late WantCategory _category;
  late int _desireLevel;
  int? _coolingHours;
  DateTime? _plannedPurchaseDate;
  bool _isSaving = false;

  bool get _isNew => widget.item == null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _title = TextEditingController(text: item?.title ?? '');
    _price = TextEditingController(text: item == null ? '' : '${item.price}');
    _url = TextEditingController(text: item?.url ?? '');
    _memo = TextEditingController(text: item?.memo ?? '');
    _category = item?.category ?? WantCategory.gadget;
    _desireLevel = item?.desireLevel ?? 70;
    _coolingHours = item?.coolingHours;
    _plannedPurchaseDate = item?.plannedPurchaseDate;

    if (_isNew) {
      // 新規は設定のデフォルト冷却期間を初期値にする。
      _coolingHours = context.read<SettingsViewModel>().defaultCoolingHours;
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _price.dispose();
    _url.dispose();
    _memo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isNew ? '欲しいものを登録' : '編集')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              controller: _title,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: '商品名',
                hintText: 'MacBook Air',
              ),
              validator: (value) =>
                  (value == null || value.trim().isEmpty) ? '商品名は必須です' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _price,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: '金額',
                prefixText: '¥ ',
                hintText: '168000',
              ),
              validator: (value) {
                final parsed = int.tryParse((value ?? '').trim());
                if (parsed == null) return '金額を数字で入力してください';
                if (parsed < 0) return '金額が不正です';
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _url,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'URL（任意）',
                hintText: 'https://',
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return null;
                final uri = Uri.tryParse(text);
                if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
                  return 'URL の形式が正しくありません';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            const _SectionLabel('カテゴリ'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in WantCategory.values)
                  ChoiceChip(
                    label: Text(category.label),
                    avatar: Icon(category.icon, size: 16),
                    selected: _category == category,
                    showCheckmark: false,
                    backgroundColor: AppTheme.surface,
                    selectedColor: AppTheme.accent.withOpacity(0.18),
                    side: BorderSide(
                      color: _category == category
                          ? AppTheme.accent
                          : AppTheme.border,
                    ),
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            const _SectionLabel('欲望度'),
            DesireBar(level: _desireLevel, height: 10),
            Slider(
              value: _desireLevel.toDouble(),
              max: 100,
              divisions: 100,
              label: '$_desireLevel',
              activeColor: AppTheme.desireColor(_desireLevel),
              onChanged: (value) =>
                  setState(() => _desireLevel = value.round()),
            ),
            Text(
              _desireComment(_desireLevel),
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 24),
            const _SectionLabel('冷却期間'),
            const Text(
              '「冷却する」を選んだときに使う待機の長さ。ここでは開始しません。',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 12),
            _CoolingSelector(
              hours: _coolingHours,
              onChanged: (hours) => setState(() => _coolingHours = hours),
            ),
            const SizedBox(height: 24),
            const _SectionLabel('購入予定日（任意）'),
            AppPanel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              onTap: _pickPlannedDate,
              child: Row(
                children: [
                  const Icon(Icons.event_outlined,
                      size: 18, color: AppTheme.textSecondary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _plannedPurchaseDate == null
                          ? '未設定'
                          : formatDate(_plannedPurchaseDate!),
                      style: TextStyle(
                        color: _plannedPurchaseDate == null
                            ? AppTheme.textSecondary
                            : AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  if (_plannedPurchaseDate != null)
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () =>
                          setState(() => _plannedPurchaseDate = null),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextFormField(
              controller: _memo,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'メモ（任意）',
                hintText: 'なぜ欲しいのか、いま書き残しておく',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: _isSaving ? null : _save,
              child: Text(_isNew ? '登録する' : '保存する'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickPlannedDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _plannedPurchaseDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) setState(() => _plannedPurchaseDate = picked);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
    final vm = context.read<WantsViewModel>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final item = widget.item;

    try {
      if (item == null) {
        await vm.create(
          title: _title.text.trim(),
          price: int.parse(_price.text.trim()),
          category: _category,
          desireLevel: _desireLevel,
          url: _url.text,
          memo: _memo.text,
          coolingHours: _coolingHours,
          plannedPurchaseDate: _plannedPurchaseDate,
        );
      } else {
        await vm.edit(
          item,
          title: _title.text.trim(),
          price: int.parse(_price.text.trim()),
          category: _category,
          desireLevel: _desireLevel,
          url: _url.text,
          memo: _memo.text,
          coolingHours: _coolingHours,
          plannedPurchaseDate: _plannedPurchaseDate,
        );
      }
      if (!mounted) return;
      navigator.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(SnackBar(content: Text('保存に失敗しました: $e')));
    }
  }

  static String _desireComment(int level) {
    if (level >= 90) return '完全に理性を失っている';
    if (level >= 70) return 'かなり欲しい。冷却期間の出番かもしれない';
    if (level >= 40) return '気になっている段階';
    if (level >= 10) return 'なんとなく気になる程度';
    return 'ほぼ興味なし';
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
          color: AppTheme.textSecondary,
        ),
      ),
    );
  }
}

/// プリセット + カスタム日数で冷却期間を選ぶ。
class _CoolingSelector extends StatelessWidget {
  const _CoolingSelector({required this.hours, required this.onChanged});

  final int? hours;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final current = hours;
    final isCustom = current != null && CoolingPreset.fromHours(current) == null;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _chip(
          label: 'なし',
          selected: current == null,
          onTap: () => onChanged(null),
        ),
        for (final preset in CoolingPreset.values)
          _chip(
            label: preset.label,
            selected: current == preset.hours,
            onTap: () => onChanged(preset.hours),
          ),
        _chip(
          label: isCustom ? 'カスタム ${formatCoolingHours(current!)}' : 'カスタム',
          selected: isCustom,
          onTap: () => _askCustomDays(context),
        ),
      ],
    );
  }

  Widget _chip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      backgroundColor: AppTheme.surface,
      selectedColor: AppTheme.cool.withOpacity(0.18),
      side: BorderSide(color: selected ? AppTheme.cool : AppTheme.border),
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: selected ? AppTheme.cool : AppTheme.textSecondary,
      ),
      onSelected: (_) => onTap(),
    );
  }

  Future<void> _askCustomDays(BuildContext context) async {
    final controller = TextEditingController(
      text: hours == null ? '' : '${(hours! / 24).round()}',
    );
    final days = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: const Text('冷却期間（日数）'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(suffixText: '日'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              Navigator.of(context).pop(value);
            },
            style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
            child: const Text('決定'),
          ),
        ],
      ),
    );

    if (days != null && days > 0) onChanged(days * 24);
  }
}
