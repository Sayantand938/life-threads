import 'dart:async';

import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../domain/entities/entities.dart';
import '../theme/app_icons.dart';
import '../theme/palette.dart';

/// The list's header action: copies the day as JSON, ready to paste into a
/// model, and turns into a check for a moment so the tap is not silent.
class CopyJsonButton extends StatefulWidget {
  const CopyJsonButton({required this.list, super.key});

  final ReplyList list;

  @override
  State<CopyJsonButton> createState() => _CopyJsonButtonState();
}

class _CopyJsonButtonState extends State<CopyJsonButton> {
  Timer? _revert;
  var _copied = false;

  @override
  void dispose() {
    _revert?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.list.json));
    if (!mounted) return;
    setState(() => _copied = true);
    _revert?.cancel();
    _revert = Timer(AppConfig.copyFeedback, () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Tooltip(
      message: _copied ? AppConfig.copiedTooltip : AppConfig.copyTooltip,
      child: InkWell(
        onTap: _copy,
        borderRadius: BorderRadius.circular(AppConfig.listBadgeRadius),
        child: Padding(
          padding: const EdgeInsets.only(
            left: AppConfig.copyPadLeft,
            top: AppConfig.copyPadY,
            right: AppConfig.copyPadY,
            bottom: AppConfig.copyPadY,
          ),
          child: Icon(
            _copied ? AppIcons.copied : AppIcons.copy,
            size: AppConfig.copyIconSize,
            color: _copied ? palette.accent : palette.faint,
          ),
        ),
      ),
    );
  }
}
