import 'dart:async';

import 'package:flutter/foundation.dart';

import 'explain_request.dart';
import 'gemini_client.dart';

/// Asks the AI service; the answer arrives in pieces. Fails with [ExplainException].
typedef ExplainFn = Stream<String> Function(ExplainRequest request);

enum ExplainStatus { waiting, writing, done, failed }

/// The Explain panel's state: which line, the answer so far, and how it's going.
/// Pure Dart so it is testable without a video player or a network.
class ExplainSession extends ChangeNotifier {
  ExplainSession(this._ask);
  final ExplainFn _ask;
  StreamSubscription<String>? _sub;

  /// Finished answers for this video, with the model that wrote each (and why
  /// it wasn't the chosen one), so asking again costs nothing.
  final _done =
      <String, ({String text, String model, ExplainError? switchedFor})>{};

  /// Null while the panel is closed.
  ExplainRequest? request;
  String text = '';
  ExplainStatus status = ExplainStatus.done;
  ExplainException? error;

  /// The model answering: the request's, or one of its backups.
  String model = '';

  /// Why a backup is answering (limit or busy); null when none is.
  ExplainError? switchedFor;

  bool get isOpen => request != null;

  /// Opens the panel on [r]. A finished answer for the same lines and model is
  /// shown again unless [fresh].
  void start(ExplainRequest r, {bool fresh = false}) {
    _sub?.cancel();
    _sub = null;
    request = r;
    error = null;
    final saved = fresh ? null : _done[r.cacheKey];
    if (saved != null) {
      text = saved.text;
      model = saved.model;
      switchedFor = saved.switchedFor;
      status = ExplainStatus.done;
      notifyListeners();
      return;
    }
    switchedFor = null;
    _askModel(r, [r.model, ...r.backups]);
  }

  /// Asks the first of [models]; the rest take over if it can't answer now.
  void _askModel(ExplainRequest r, List<String> models) {
    model = models.first;
    text = '';
    status = ExplainStatus.waiting;
    notifyListeners();
    _sub = _ask(r.withModel(model)).listen(
      (piece) {
        text += piece;
        status = ExplainStatus.writing;
        notifyListeners();
      },
      onError: (Object e) {
        _sub = null;
        error = e is ExplainException
            ? e
            : ExplainException(ExplainError.other, '$e');
        final kind = error!.kind;
        if (text.isEmpty &&
            models.length > 1 &&
            (kind == ExplainError.limit || kind == ExplainError.busy)) {
          error = null;
          switchedFor ??= kind;
          return _askModel(r, models.sublist(1));
        }
        status = ExplainStatus.failed;
        notifyListeners();
      },
      onDone: () {
        _sub = null;
        if (text.trim().isEmpty) {
          error = const ExplainException(
            ExplainError.other,
            'Gemini sent an empty answer.',
          );
          status = ExplainStatus.failed;
        } else {
          _done[r.cacheKey] = (
            text: text,
            model: model,
            switchedFor: switchedFor,
          );
          status = ExplainStatus.done;
        }
        notifyListeners();
      },
      cancelOnError: true,
    );
  }

  /// Asks again for the open line, ignoring the saved answer.
  void regenerate() {
    if (request case final r?) start(r, fresh: true);
  }

  /// Closes the panel and stops an answer still being written.
  void close() {
    if (!isOpen) return;
    _sub?.cancel();
    _sub = null;
    request = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
