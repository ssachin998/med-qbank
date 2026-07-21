import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../data/question_repository.dart';
import '../domain/question.dart';

final questionSessionProvider = StateNotifierProvider.autoDispose.family<
    QuestionSessionController, QuestionSessionState, QuestionSessionConfig>(
  (ref, config) =>
      QuestionSessionController(ref.watch(questionRepositoryProvider), config),
);

class QuestionSessionConfig {
  const QuestionSessionConfig(
      {required this.topicId,
      required this.mode,
      this.questionIds,
      this.negativeMarking = 0});
  final String topicId;
  final SessionMode mode;
  final List<String>? questionIds;
  final double negativeMarking;

  @override
  bool operator ==(Object other) =>
      other is QuestionSessionConfig &&
      other.topicId == topicId &&
      other.mode == mode &&
      _sameIds(other.questionIds, questionIds) &&
      other.negativeMarking == negativeMarking;
  @override
  int get hashCode => Object.hash(
      topicId, mode, Object.hashAll(questionIds ?? const []), negativeMarking);
  static bool _sameIds(List<String>? a, List<String>? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

enum SessionMode { practice, test }

class QuestionSessionState {
  const QuestionSessionState({
    this.isLoading = true,
    this.error,
    this.questions = const [],
    this.index = 0,
    this.responses = const {},
    this.elapsedSeconds = 0,
    this.submittedCurrent = false,
    this.testSessionId,
    this.isFinishing = false,
  });
  final bool isLoading;
  final String? error;
  final List<QuestionDetail> questions;
  final int index;
  final Map<String, QuestionResponse> responses;
  final int elapsedSeconds;
  final bool submittedCurrent;
  final String? testSessionId;
  final bool isFinishing;
  QuestionDetail? get current => questions.isEmpty ? null : questions[index];

  QuestionSessionState copyWith(
          {bool? isLoading,
          String? error,
          List<QuestionDetail>? questions,
          int? index,
          Map<String, QuestionResponse>? responses,
          int? elapsedSeconds,
          bool? submittedCurrent,
          String? testSessionId,
          bool? isFinishing}) =>
      QuestionSessionState(
        isLoading: isLoading ?? this.isLoading,
        error: error,
        questions: questions ?? this.questions,
        index: index ?? this.index,
        responses: responses ?? this.responses,
        elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
        submittedCurrent: submittedCurrent ?? this.submittedCurrent,
        testSessionId: testSessionId ?? this.testSessionId,
        isFinishing: isFinishing ?? this.isFinishing,
      );
}

class SessionResult {
  const SessionResult(
      {required this.mode,
      required this.questions,
      required this.responses,
      required this.totalSeconds,
      required this.negativeMarking});
  final SessionMode mode;
  final List<QuestionDetail> questions;
  final Map<String, QuestionResponse> responses;
  final int totalSeconds;
  final double negativeMarking;
}

class QuestionSessionController extends StateNotifier<QuestionSessionState> {
  QuestionSessionController(this._repository, this.config)
      : super(const QuestionSessionState()) {
    _start();
  }
  final QuestionRepository _repository;
  final QuestionSessionConfig config;
  Timer? _timer;
  DateTime _enteredQuestionAt = DateTime.now();

  Future<void> _start() async {
    try {
      final questions = config.questionIds == null
          ? await _repository.questionsForTopic(config.topicId)
          : await _repository.questionsByIds(config.questionIds!);
      final testId = config.mode == SessionMode.test
          ? await _repository.createTestSession(
              negativeMarkingMilli: (config.negativeMarking * 1000).round())
          : null;
      if (!mounted) return;
      _enteredQuestionAt = DateTime.now();
      state = state.copyWith(
          isLoading: false, questions: questions, testSessionId: testId);
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          state = state.copyWith(elapsedSeconds: state.elapsedSeconds + 1);
        }
      });
    } catch (_) {
      if (mounted) {
        state = state.copyWith(
            isLoading: false, error: 'Could not load this question set.');
      }
    }
  }

  void choose(String optionId) {
    final question = state.current;
    if (question == null || state.submittedCurrent) return;
    final option =
        question.options.where((item) => item.id == optionId).firstOrNull;
    if (option == null) return;
    final responses = Map<String, QuestionResponse>.from(state.responses)
      ..[question.id] = QuestionResponse(
          questionId: question.id,
          selectedOptionId: optionId,
          isCorrect: option.isCorrect,
          elapsedSeconds: _currentQuestionSeconds());
    state = state.copyWith(responses: responses);
  }

  Future<void> submitCurrent() async {
    final question = state.current;
    if (question == null || state.submittedCurrent) return;
    final response = state.responses[question.id] ??
        QuestionResponse(
            questionId: question.id,
            selectedOptionId: null,
            isCorrect: null,
            elapsedSeconds: _currentQuestionSeconds());
    final responses = Map<String, QuestionResponse>.from(state.responses)
      ..[question.id] = response;
    state = state.copyWith(
        responses: responses,
        submittedCurrent: config.mode == SessionMode.practice);
    if (config.mode == SessionMode.practice) {
      await _repository.saveAttempts(responses: [response], mode: 'practice');
    }
  }

  void moveTo(int newIndex) {
    if (newIndex < 0 || newIndex >= state.questions.length) return;
    _enteredQuestionAt = DateTime.now();
    state = state.copyWith(index: newIndex, submittedCurrent: false);
  }

  void next() => moveTo(state.index + 1);
  void previous() => moveTo(state.index - 1);

  Future<SessionResult> finish() async {
    if (state.isFinishing) return _result();
    state = state.copyWith(isFinishing: true);
    final responses = <QuestionResponse>[];
    for (final question in state.questions) {
      responses.add(state.responses[question.id] ??
          QuestionResponse(
              questionId: question.id,
              selectedOptionId: null,
              isCorrect: null,
              elapsedSeconds: 0));
    }
    if (config.mode == SessionMode.test) {
      await _repository.saveAttempts(
          responses: responses,
          mode: 'test',
          testSessionId: state.testSessionId);
      if (state.testSessionId != null) {
        await _repository.finishTestSession(state.testSessionId!);
      }
    }
    return SessionResult(
        mode: config.mode,
        questions: state.questions,
        responses: {
          for (final response in responses) response.questionId: response
        },
        totalSeconds: state.elapsedSeconds,
        negativeMarking: config.negativeMarking);
  }

  SessionResult _result() => SessionResult(
      mode: config.mode,
      questions: state.questions,
      responses: state.responses,
      totalSeconds: state.elapsedSeconds,
      negativeMarking: config.negativeMarking);
  int _currentQuestionSeconds() =>
      DateTime.now().difference(_enteredQuestionAt).inSeconds;
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

extension FirstOrNull<E> on Iterable<E> {
  E? get firstOrNull => isEmpty ? null : first;
}
