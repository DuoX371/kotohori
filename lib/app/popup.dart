import 'dart:async';

import 'package:flutter/material.dart';

/// The app's pop-up messages. Use these instead of `showSnackBar`.
extension Popup on ScaffoldMessengerState {
  /// Shows [text]; a message already on screen makes room for it.
  void say(
    String text, {
    SnackBarAction? action,
    bool? persist,
    Duration duration = const Duration(seconds: 4),
  }) => _show(
    _SlidingSnackBar(
      content: Text(text),
      action: action,
      persist: persist,
      duration: duration,
    ),
  );

  /// Shows [text] until [PopupProgress.done].
  PopupProgress progress(String text) => PopupProgress._(this, text);

  ScaffoldFeatureController<SnackBar, SnackBarClosedReason> _show(
    _SlidingSnackBar popup,
  ) {
    clearSnackBars();
    return showSnackBar(
      popup,
      snackBarAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 350),
        reverseDuration: Duration(milliseconds: 300),
      ),
    );
  }
}

/// A message for work under way: its text changes in place, so quick steps
/// don't make the popup bounce.
class PopupProgress {
  PopupProgress._(this._messenger, String text) : _text = ValueNotifier(text) {
    _popup = _messenger._show(
      _SlidingSnackBar(
        content: ValueListenableBuilder(
          valueListenable: _text,
          builder: (_, text, _) => Text(text),
        ),
        persist: true,
      ),
    );
    _popup.closed.then((_) {
      _closed = true;
      _leave?.cancel();
    });
  }

  final ScaffoldMessengerState _messenger;
  final ValueNotifier<String> _text;
  late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason> _popup;
  Timer? _leave;
  var _closed = false;

  void update(String text) => _text.value = text;

  /// The result, which goes away by itself.
  void done(String text) {
    if (_closed) return _messenger.say(text); // swiped away meanwhile
    update(text);
    _leave = Timer(const Duration(seconds: 4), _popup.close);
  }
}

/// Slides up and fades in, and leaves the same way. Flutter's own popup is
/// gone within three frames.
class _SlidingSnackBar extends SnackBar {
  const _SlidingSnackBar({
    super.key,
    required super.content,
    super.action,
    super.persist,
    super.duration,
    super.animation,
  });

  @override
  SnackBar withAnimation(Animation<double> newAnimation, {Key? fallbackKey}) =>
      _SlidingSnackBar(
        key: key ?? fallbackKey,
        content: content,
        action: action,
        persist: persist,
        duration: duration,
        animation: newAnimation,
      );

  @override
  State<SnackBar> createState() => _SlidingSnackBarState();
}

class _SlidingSnackBarState extends State<SnackBar> {
  late final _shown = CurvedAnimation(
    parent: widget.animation!,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInOut,
  );

  @override
  void dispose() {
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SlideTransition(
    position: _shown.drive(Tween(begin: const Offset(0, 1), end: Offset.zero)),
    child: FadeTransition(
      opacity: _shown,
      // Flutter would fly it between pages, skipping the motion above.
      child: HeroMode(
        enabled: false,
        child: SnackBar(
          content: widget.content,
          action: widget.action,
          persist: widget.persist,
          duration: widget.duration,
          animation: kAlwaysCompleteAnimation,
        ),
      ),
    ),
  );
}
