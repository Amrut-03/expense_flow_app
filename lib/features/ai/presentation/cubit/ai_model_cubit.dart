import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/logging/app_log_buffer.dart';
import '../../domain/usecases/prepare_ai_model_usecase.dart';

enum AiModelPhase {
  /// Not checked yet, or checking.
  checking,

  /// Low-RAM phone: lite answers only, nothing to show.
  liteOnly,

  /// Supported but not downloaded: offer the download.
  notInstalled,

  /// The user asked to download while on mobile data: confirm first.
  confirmMobileData,

  downloading,

  /// Installed; loading into memory.
  loading,

  ready,

  /// Download or load failed: offer a retry.
  failed,
}

class AiModelState extends Equatable {
  const AiModelState({this.phase = AiModelPhase.checking, this.progress = 0});

  final AiModelPhase phase;

  /// Download progress, 0–100.
  final int progress;

  @override
  List<Object?> get props => [phase, progress];
}

/// Gets the chat model ready while the chat screen is open: loads an
/// installed model straight away, and downloads one only when the user
/// asks (it is ~550 MB). Questions asked meanwhile get lite answers.
class AiModelCubit extends Cubit<AiModelState> {
  AiModelCubit(this._prepare) : super(const AiModelState());

  final PrepareAiModelUseCase _prepare;

  bool _busy = false;

  /// Checks the model and warms it up if installed. Idempotent: cheap to
  /// call every time the chat screen opens.
  Future<void> prepare() async {
    if (_busy) return;
    switch (state.phase) {
      case AiModelPhase.ready:
      case AiModelPhase.liteOnly:
      case AiModelPhase.notInstalled:
      case AiModelPhase.confirmMobileData:
        return;
      case AiModelPhase.checking:
      case AiModelPhase.failed:
      case AiModelPhase.downloading:
      case AiModelPhase.loading:
        break;
    }

    _busy = true;
    try {
      final availability = await _prepare.availability();
      switch (availability) {
        case AiModelAvailability.liteOnly:
          emit(const AiModelState(phase: AiModelPhase.liteOnly));
        case AiModelAvailability.notInstalled:
          emit(const AiModelState(phase: AiModelPhase.notInstalled));
        case AiModelAvailability.installed:
          emit(const AiModelState(phase: AiModelPhase.loading));
          await _prepare.warmUp();
          emit(const AiModelState(phase: AiModelPhase.ready));
      }
    } catch (e, st) {
      AppLogBuffer.instance.captureError('ai.model.prepare', e, st);
      emit(const AiModelState(phase: AiModelPhase.failed));
    } finally {
      _busy = false;
    }
  }

  /// Size of the model download, for the banner.
  int get downloadSizeMb => _prepare.downloadSizeMb;

  /// The user tapped Download: on mobile data, ask first; otherwise start.
  Future<void> requestDownload() async {
    if (_busy) return;
    // Busy while checking, so a second tap can't start a download that this
    // check would then cover with the mobile-data question.
    _busy = true;
    final bool mobile;
    try {
      mobile = await _prepare.isOnMobileData();
    } finally {
      _busy = false;
    }
    if (isClosed) return;
    if (mobile) {
      emit(const AiModelState(phase: AiModelPhase.confirmMobileData));
      return;
    }
    await download();
  }

  /// The user declined the download on mobile data.
  void declineDownload() {
    if (state.phase == AiModelPhase.confirmMobileData) {
      emit(const AiModelState(phase: AiModelPhase.notInstalled));
    }
  }

  /// Downloads and loads the model. Called from the user's tap (directly, or
  /// after confirming on mobile data).
  Future<void> download() async {
    if (_busy) return;
    _busy = true;
    try {
      emit(const AiModelState(phase: AiModelPhase.downloading));
      await _prepare.download(
        onProgress: (p) {
          if (isClosed) return;
          final progress = p.clamp(0, 100);
          if (progress >= 100) {
            emit(const AiModelState(phase: AiModelPhase.loading));
          } else if (progress != state.progress) {
            emit(
              AiModelState(phase: AiModelPhase.downloading, progress: progress),
            );
          }
        },
      );
      emit(const AiModelState(phase: AiModelPhase.ready));
    } catch (e, st) {
      AppLogBuffer.instance.captureError('ai.model.download', e, st);
      emit(const AiModelState(phase: AiModelPhase.failed));
    } finally {
      _busy = false;
    }
  }
}
