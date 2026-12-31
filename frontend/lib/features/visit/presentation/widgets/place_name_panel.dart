import 'package:context_app/shared/widgets/lorescape/lorescape_widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// 讓使用者自己打地名；取消時回 null。
Future<String?> askPlaceName(BuildContext context, {String initial = ''}) =>
    showPanel<String>(
      context: context,
      builder: (_) => _PlaceNameForm(initial: initial),
    );

class _PlaceNameForm extends StatefulWidget {
  const _PlaceNameForm({required this.initial});

  final String initial;

  @override
  State<_PlaceNameForm> createState() => _PlaceNameFormState();
}

class _PlaceNameFormState extends State<_PlaceNameForm> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionTitle('visit.own_name_title'.tr()),
      TextField(
        controller: _name,
        autofocus: true,
        maxLength: 60,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          hintText: 'visit.own_name_hint'.tr(),
          counterText: '',
        ),
      ),
      const SizedBox(height: 16),
      ListenableBuilder(
        listenable: _name,
        builder: (context, _) => BigButton(
          label: 'visit.here'.tr(),
          onPressed: _name.text.trim().isEmpty ? null : _submit,
        ),
      ),
    ],
  );
}
