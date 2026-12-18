import 'package:flutter/widgets.dart';

/// Owns controllers/notifiers created for a dialog and disposes them
/// when the dialog route is finally removed - after its exit
/// animation - not when `showDialog`'s future resolves.
///
/// `showDialog` completes as soon as the pop starts. The dialog's
/// widgets stay mounted through the exit transition and still use
/// their controllers (rebuilds, focus changes, keyboard dismissal),
/// so disposing right after `await showDialog(...)` throws
/// "A TextEditingController was used after being disposed." and
/// cascades into framework assertions.
class DialogOwner<C> extends StatefulWidget {
  final C Function() create;
  final void Function(C owned) dispose;
  final Widget Function(BuildContext context, C owned) builder;

  const DialogOwner({
    super.key,
    required this.create,
    required this.dispose,
    required this.builder,
  });

  @override
  State<DialogOwner<C>> createState() => _DialogOwnerState<C>();
}

class _DialogOwnerState<C> extends State<DialogOwner<C>> {
  late final C _owned = widget.create();

  @override
  void dispose() {
    widget.dispose(_owned);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _owned);
}
