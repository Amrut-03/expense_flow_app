import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/theme_cubit.dart';
import '../../../../core/widgets/neu_bottom_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/ai_answer_report.dart';

/// Asks why an answer is being reported. It says what will be sent before
/// anything leaves the phone; returns the chosen reason, or null if the user
/// cancels.
class ReportAnswerSheet extends StatefulWidget {
  const ReportAnswerSheet({super.key});

  static Future<AiReportReason?> show(BuildContext context) {
    return NeuBottomSheet.show<AiReportReason>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const ReportAnswerSheet(),
    );
  }

  @override
  State<ReportAnswerSheet> createState() => _ReportAnswerSheetState();
}

class _ReportAnswerSheetState extends State<ReportAnswerSheet> {
  AiReportReason? _reason;

  String _label(AppLocalizations l10n, AiReportReason reason) =>
      switch (reason) {
        AiReportReason.wrongFigures => l10n.chat_reportWrongFigures,
        AiReportReason.offensive => l10n.chat_reportOffensive,
        AiReportReason.givesAdvice => l10n.chat_reportAdvice,
        AiReportReason.other => l10n.chat_reportOther,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.watch<ThemeCubit>().state.palette;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 16.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SheetDragHandle(),
            SizedBox(height: 16.h),
            Text(
              l10n.chat_reportTitle,
              style: AppTextStyles.manrope(
                fontSize: 17.sp,
                fontWeight: FontWeight.w700,
                color: palette.textDark,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              l10n.chat_reportBody,
              key: const Key('chat_reportDisclosure'),
              style: AppTextStyles.manrope(
                fontSize: 13.sp,
                color: palette.textMuted,
              ),
            ),
            SizedBox(height: 8.h),
            RadioGroup<AiReportReason>(
              groupValue: _reason,
              onChanged: (value) => setState(() => _reason = value),
              child: Column(
                children: [
                  for (final reason in AiReportReason.values)
                    RadioListTile<AiReportReason>(
                      value: reason,
                      contentPadding: EdgeInsets.zero,
                      activeColor: palette.accent,
                      title: Text(
                        _label(l10n, reason),
                        style: AppTextStyles.manrope(
                          fontSize: 14.sp,
                          color: palette.textDark,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(height: 8.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.chat_reportCancel),
                ),
                SizedBox(width: 8.w),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accent,
                  ),
                  onPressed: _reason == null
                      ? null
                      : () => Navigator.of(context).pop(_reason),
                  child: Text(l10n.chat_reportSend),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
