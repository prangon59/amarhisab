import 'package:material_ui/material_ui.dart';

/// Owns a fixed list of [TextEditingController]s inside a [State] lifecycle
/// so modal dialogs and bottom sheets only dispose controllers *after* their
/// exit animation completes and Flutter actually unmounts the route.
class TextControllerScope extends StatefulWidget {
  const TextControllerScope({
    super.key,
    required this.initialTexts,
    required this.builder,
  });

  final List<String> initialTexts;
  final Widget Function(
    BuildContext context,
    List<TextEditingController> controllers,
  )
  builder;

  @override
  State<TextControllerScope> createState() => _TextControllerScopeState();
}

class _TextControllerScopeState extends State<TextControllerScope> {
  late final List<TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = [
      for (final text in widget.initialTexts) TextEditingController(text: text),
    ];
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _controllers);
  }
}
