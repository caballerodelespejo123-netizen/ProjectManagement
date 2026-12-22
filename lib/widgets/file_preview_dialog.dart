import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../services/platform_file_opener.dart';
import '../services/project_file_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Clean in-app previewer for images and text/markdown/code files, with
/// optional inline editing for text notes and OS external launcher.
class FilePreviewDialog extends StatefulWidget {
  final ProjectFsEntry entry;
  final bool readOnly;

  const FilePreviewDialog({
    super.key,
    required this.entry,
    this.readOnly = false,
  });

  @override
  State<FilePreviewDialog> createState() => _FilePreviewDialogState();
}

class _FilePreviewDialogState extends State<FilePreviewDialog> {
  String? _textContent;
  bool _loading = true;
  bool _editing = false;
  final _editCtrl = TextEditingController();
  String? _statusMsg;

  bool get _isImage =>
      ProjectFileService.isImageExtension(widget.entry.extension);
  bool get _isText =>
      ProjectFileService.isTextExtension(widget.entry.extension);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _editCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_isText) {
      try {
        final content =
            await ProjectFileService.readTextPreview(widget.entry.fullPath);
        if (mounted) {
          setState(() {
            _textContent = content;
            _editCtrl.text = content;
            _loading = false;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _textContent = '无法读取文件内容: $e';
            _loading = false;
          });
        }
      }
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveEdits() async {
    try {
      await File(widget.entry.fullPath).writeAsString(_editCtrl.text, flush: true);
      if (mounted) {
        setState(() {
          _textContent = _editCtrl.text;
          _editing = false;
          _statusMsg = '已保存修改';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _statusMsg = '保存失败: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.folio;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820, maxHeight: 680),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 10, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.entry.name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.entry.relativePath} · ${Formatters.fileSize(widget.entry.sizeBytes)} · 更新于 ${Formatters.dateTime(widget.entry.modifiedAt)}',
                          style: TextStyle(fontSize: 11.5, color: p.textMuted),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  if (_isText && !widget.readOnly && widget.entry.sizeBytes < 256 * 1024)
                    _editing
                        ? FilledButton(
                            onPressed: _saveEdits,
                            child: const Text('保存'),
                          )
                        : OutlinedButton.icon(
                            onPressed: () => setState(() => _editing = true),
                            icon: const Icon(Icons.edit_outlined, size: 15),
                            label: const Text('编辑'),
                          ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final err = await PlatformFileOpener.openFile(
                        widget.entry.fullPath,
                      );
                      if (err != null && mounted) {
                        setState(() => _statusMsg = err);
                      }
                    },
                    icon: const Icon(Icons.open_in_new, size: 15),
                    label: const Text('外部打开'),
                  ),
                  if (PlatformFileOpener.isDesktop) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: '在系统文件管理器中显示',
                      icon: const Icon(Icons.folder_open_outlined, size: 18),
                      onPressed: () => PlatformFileOpener.revealInFolder(
                        widget.entry.fullPath,
                      ),
                    ),
                  ],
                  IconButton(
                    icon: const Icon(Icons.close, size: 19),
                    onPressed: () => Navigator.of(context).pop(_statusMsg != null),
                  ),
                ],
              ),
            ),
            if (_statusMsg != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                color: p.surfaceSubtle,
                child: Text(
                  _statusMsg!,
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
              ),
            Divider(height: 1, color: p.border),
            Expanded(
              child: _buildBody(p),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(FolioPalette p) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2));
    }
    if (_isImage) {
      return Container(
        color: p.surface,
        alignment: Alignment.center,
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 5.0,
          child: Image.file(
            File(widget.entry.fullPath),
            fit: BoxFit.contain,
            errorBuilder: (_, e, _) => Text(
              '图片加载失败: $e',
              style: TextStyle(color: p.textMuted),
            ),
          ),
        ),
      );
    }
    if (_isText) {
      if (_editing) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _editCtrl,
            expands: true,
            maxLines: null,
            textAlignVertical: TextAlignVertical.top,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 13,
              height: 1.5,
            ),
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.all(12),
            ),
          ),
        );
      }
      return SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: SizedBox(
          width: double.infinity,
          child: SelectableText(
            _textContent ?? '',
            style: TextStyle(
              fontFamily: widget.entry.extension == '.md' ||
                      widget.entry.extension == '.txt'
                  ? null
                  : 'monospace',
              fontSize: 13.5,
              height: 1.6,
              color: p.textPrimary,
            ),
          ),
        ),
      );
    }

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.insert_drive_file_outlined, size: 42, color: p.textMuted),
          const SizedBox(height: 12),
          Text(
            '此格式 (${widget.entry.extension.isEmpty ? '无后缀' : widget.entry.extension}) 请使用专业软件打开',
            style: TextStyle(fontSize: 13.5, color: p.textSecondary),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => PlatformFileOpener.openFile(widget.entry.fullPath),
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('使用系统默认应用打开'),
          ),
        ],
      ),
    );
  }
}
