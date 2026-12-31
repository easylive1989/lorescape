import 'dart:math' as math;

import 'package:context_app/app/config/lorescape_tokens.dart';
import 'package:context_app/app/config/theme_config.dart';
import 'package:context_app/features/trip/domain/models/trip.dart';
import 'package:context_app/features/visit/domain/models/trip_record.dart';
import 'package:context_app/features/visit/domain/models/visit_photo.dart';
import 'package:context_app/features/visit/presentation/widgets/visit_photo_image.dart';
import 'package:context_app/features/visit/providers.dart';
import 'package:context_app/shared/widgets/journal/lorescape_date_picker.dart';
import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// 改名字、日期、封面，或刪除。使用者把旅程刪掉時回傳 true。
Future<bool> showTripDetailsPanel(
  BuildContext context,
  TripRecord record,
) async =>
    await showPanel<Object>(
      context: context,
      builder: (_) => _TripForm(record: record),
    ) ==
    _deleted;

/// 開一趟新的旅程，回傳它的 id；取消時回 null。
Future<String?> showNewTripPanel(BuildContext context) => showPanel<String>(
  context: context,
  builder: (_) => const _TripForm(record: null),
);

const Object _deleted = Object();

class _TripForm extends ConsumerStatefulWidget {
  const _TripForm({required this.record});

  /// null 代表新的旅程。
  final TripRecord? record;

  @override
  ConsumerState<_TripForm> createState() => _TripFormState();
}

class _TripFormState extends ConsumerState<_TripForm> {
  late final Trip? _trip = widget.record?.trip;
  late final TextEditingController _name = TextEditingController(
    text: _trip?.name,
  );
  late DateTime _start = widget.record?.startDate ?? DateTime.now();

  /// 還沒填、旅程也還在進行時為 null。
  late DateTime? _end = switch (widget.record) {
    null => null,
    final record => _trip?.endDate ?? (record.isActive ? null : record.endDate),
  };
  late String? _coverId = widget.record?.cover?.id;
  bool _isEndChanged = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final picked = await showLorescapeDatePicker(
      context: context,
      initialDate: isStart ? _start : _end ?? DateTime.now(),
      firstDate: isStart ? DateTime(2000) : _start,
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _start = picked;
        final end = _end;
        if (end != null && end.isBefore(picked)) _end = picked;
      } else {
        _end = picked;
        _isEndChanged = true;
      }
    });
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    final name = _name.text.trim();
    final now = DateTime.now();
    final existing = _trip;
    final trip = existing == null
        ? Trip(
            id: const Uuid().v4(),
            name: name,
            startDate: DateUtils.dateOnly(_start),
            endDate: _end,
            createdAt: now,
            updatedAt: now,
          )
        : existing.copyWith(
            name: name,
            startDate: DateUtils.isSameDay(_start, widget.record!.startDate)
                ? null
                : DateUtils.dateOnly(_start),
            endDate: _isEndChanged ? _end : null,
            coverPhotoId: _coverId == widget.record!.cover?.id
                ? null
                : _coverId,
          );
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await ref.read(saveTripProvider)(trip);
      navigator.pop(trip.id);
    } catch (_) {
      if (mounted) setState(() => _isSaving = false);
      messenger.showSnackBar(SnackBar(content: Text('visit.save_failed'.tr())));
    }
  }

  Future<void> _delete() async {
    final confirmed = await confirmAction(
      context: context,
      title: 'visit.delete_title'.tr(args: [_trip!.name]),
      message: 'visit.delete_trip_message'.tr(),
      confirmLabel: 'visit.delete_confirm'.tr(),
      cancelLabel: 'visit.keep'.tr(),
    );
    if (!confirmed || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final deleteTrip = ref.read(deleteTripProvider);
    Navigator.of(context).pop(_deleted);
    try {
      await deleteTrip(_trip.id);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('visit.save_failed'.tr())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNew = _trip == null;
    final photos = widget.record?.keptPhotos ?? const <VisitPhoto>[];
    final end = _end;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          (isNew ? 'visit.new_trip' : 'visit.this_trip').tr(),
          bottom: 12,
        ),
        _FieldLabel('visit.trip_name'.tr()),
        TextField(
          controller: _name,
          autofocus: isNew,
          maxLength: 60,
          textInputAction: TextInputAction.done,
          style: TextStyle(fontSize: 17, color: context.tokens.ink),
          decoration: InputDecoration(
            hintText: 'visit.trip_name_hint'.tr(),
            counterText: '',
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: _DateField(
                label: 'visit.trip_start'.tr(),
                value: _formatDate(_start),
                onTap: () => _pickDate(isStart: true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DateField(
                label: 'visit.trip_end'.tr(),
                value: end == null
                    ? 'visit.trip_open_ended'.tr()
                    : _formatDate(end),
                onTap: () => _pickDate(isStart: false),
              ),
            ),
          ],
        ),
        if (photos.length > 1) ...[
          const SizedBox(height: 16),
          _FieldLabel('visit.trip_cover'.tr()),
          _CoverChoices(
            photos: photos,
            selectedId: _coverId,
            onSelect: (id) => setState(() => _coverId = id),
          ),
        ],
        const SizedBox(height: 12),
        if (!isNew)
          LineRow(
            icon: Icons.delete_outline,
            title: 'visit.delete_trip'.tr(),
            subtitle: 'visit.delete_trip_hint'.tr(),
            hasDivider: false,
            isDestructive: true,
            onTap: _delete,
          ),
        const SizedBox(height: 8),
        ListenableBuilder(
          listenable: _name,
          builder: (context, _) => BigButton(
            label: (isNew ? 'visit.create_trip' : 'visit.done').tr(),
            isBusy: _isSaving,
            onPressed: _name.text.trim().isEmpty ? null : _save,
          ),
        ),
      ],
    );
  }
}

String _formatDate(DateTime date) => '${date.year}/${date.month}/${date.day}';

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: context.tokens.ink2,
      ),
    ),
  );
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FieldLabel(label),
            InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(tokens.rMd),
              child: Container(
                constraints: const BoxConstraints(minHeight: 52),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: tokens.paperRaised,
                  borderRadius: BorderRadius.circular(tokens.rMd),
                  border: Border.all(color: tokens.lineStrong),
                ),
                child: Text(
                  value,
                  style: numeralStyle(fontSize: 17, color: tokens.ink),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoverChoices extends StatefulWidget {
  const _CoverChoices({
    required this.photos,
    required this.selectedId,
    required this.onSelect,
  });

  final List<VisitPhoto> photos;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  @override
  State<_CoverChoices> createState() => _CoverChoicesState();
}

class _CoverChoicesState extends State<_CoverChoices> {
  static const double _width = 90;
  static const double _gap = 4;

  /// 一打開就停在目前的封面，不用自己滑著找。
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset:
        math.max(
          0,
          widget.photos.indexWhere((photo) => photo.id == widget.selectedId),
        ) *
        (_width + _gap),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return SizedBox(
      height: 110,
      child: ListView.separated(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        itemCount: widget.photos.length,
        separatorBuilder: (_, _) => const SizedBox(width: _gap),
        itemBuilder: (context, index) {
          final photo = widget.photos[index];
          final isSelected = photo.id == widget.selectedId;
          return Semantics(
            button: true,
            selected: isSelected,
            label: 'visit.cover_choice'.tr(args: ['${index + 1}']),
            child: GestureDetector(
              key: ValueKey('cover-${photo.id}'),
              onTap: () => widget.onSelect(photo.id),
              child: Container(
                width: _width,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(tokens.rLg),
                  border: Border.all(
                    color: isSelected ? tokens.clay : Colors.transparent,
                    width: 3,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(tokens.rImg),
                  child: VisitPhotoImage(photo),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
