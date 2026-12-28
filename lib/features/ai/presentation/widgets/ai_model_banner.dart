import 'package:expense_flow_app/core/theme/app_colors.dart';
import 'package:expense_flow_app/core/theme/app_text_styles.dart';
import 'package:expense_flow_app/core/theme/neumorphic_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../cubit/ai_model_cubit.dart';

/// Shows the on-device model's status above the chat input: a download
/// offer, download progress, loading, or a retry after a failure. Hidden
/// once the model is ready or on lite-only phones.
class AiModelBanner extends StatelessWidget {
  const AiModelBanner({super.key, required this.palette});

  final NeuPalette palette;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AiModelCubit, AiModelState>(
      builder: (context, state) {
        final cubit = context.read<AiModelCubit>();
        final size = '${cubit.downloadSizeMb} MB';
        final child = switch (state.phase) {
          AiModelPhase.checking ||
          AiModelPhase.liteOnly ||
          AiModelPhase.ready => null,
          AiModelPhase.notInstalled => _row(
            'Download the AI model ($size, Wi-Fi recommended) for '
            'written answers. Until then you get quick facts from your data.',
            action: _action('Download', cubit.requestDownload),
          ),
          AiModelPhase.confirmMobileData => _row(
            'You\'re on mobile data. The AI model is $size. Download it '
            'anyway, or wait for Wi-Fi?',
            action: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _action('Not now', cubit.declineDownload),
                SizedBox(width: 8.w),
                _action('Download', cubit.download),
              ],
            ),
          ),
          AiModelPhase.downloading => _progress(
            'Downloading AI model… ${state.progress}%',
            state.progress / 100,
          ),
          AiModelPhase.loading => _progress('Loading AI model…', null),
          AiModelPhase.failed => _row(
            'The AI model couldn\'t be set up. Check your connection and '
            'try again.',
            action: _action('Retry', cubit.prepare),
          ),
        };

        return AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          child: child == null
              ? const SizedBox(width: double.infinity)
              : Container(
                  width: double.infinity,
                  margin: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 0),
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 10.h,
                  ),
                  decoration: NeuBox.raised(palette, radius: 16.r),
                  child: child,
                ),
        );
      },
    );
  }

  Widget _row(String text, {required Widget action}) {
    return Row(
      children: [
        Expanded(child: _text(text)),
        SizedBox(width: 10.w),
        action,
      ],
    );
  }

  Widget _progress(String text, double? value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _text(text),
        SizedBox(height: 8.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(4.r),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 4.h,
            color: palette.accent,
            backgroundColor: palette.accent.withValues(alpha: 0.15),
          ),
        ),
      ],
    );
  }

  Widget _text(String text) => Text(
    text,
    style: AppTextStyles.manrope(
      fontSize: 12.sp,
      height: 1.4,
      color: palette.textMuted,
    ),
  );

  Widget _action(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: NeuBox.raised(
          palette,
          radius: 14.r,
          bgColor: palette.accent,
        ),
        child: Text(
          label,
          style: AppTextStyles.manrope(
            fontSize: 12.sp,
            fontWeight: FontWeight.w700,
            color: palette.onAccent,
          ),
        ),
      ),
    );
  }
}
