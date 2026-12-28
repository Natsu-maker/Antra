import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'data.dart';
import 'theme.dart';

class BackupSection extends StatelessWidget {
  const BackupSection(this.store, {super.key});
  final Store store;

  Future<bool> confirm(BuildContext context) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Replace your current data?'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Replace')),
          ],
        ),
      ) ==
      true;

  Future<void> exportJson(BuildContext context) async {
    try {
      final saved = await FilePicker.saveFile(
        fileName: 'antra-backup-${today()}.json',
        bytes: utf8.encode(store.export()),
      );
      if (saved != null && context.mounted) toast(context, 'Backup saved');
    } catch (e) {
      if (context.mounted) toast(context, 'Could not save: $e');
    }
  }

  Future<void> shareJson(BuildContext context) async {
    try {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/antra-backup-${today()}.json');
      await f.writeAsString(store.export());
      await SharePlus.instance.share(
        ShareParams(files: [XFile(f.path, mimeType: 'application/json')], subject: 'Antra backup'),
      );
    } catch (e) {
      if (context.mounted) toast(context, 'Could not share: $e');
    }
  }

  Future<void> exportCsv(BuildContext context, {bool share = false}) async {
    try {
      final csv = store.exportCsv();
      final name = 'antra-history-${today()}.csv';
      if (share) {
        final dir = await getTemporaryDirectory();
        final f = File('${dir.path}/$name');
        await f.writeAsString(csv);
        await SharePlus.instance.share(
          ShareParams(files: [XFile(f.path, mimeType: 'text/csv')], subject: 'Antra workout history'),
        );
      } else {
        final saved = await FilePicker.saveFile(fileName: name, bytes: utf8.encode(csv));
        if (saved != null && context.mounted) toast(context, 'CSV exported');
      }
    } catch (e) {
      if (context.mounted) toast(context, 'Could not export CSV: $e');
    }
  }

  Future<void> import(BuildContext context) async {
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return;
      final text = utf8.decode(await file.readAsBytes());
      if (!context.mounted || !await confirm(context)) return;
      final ok = store.restore(text);
      if (context.mounted) toast(context, ok ? 'Backup restored' : 'That is not an Antra backup');
    } catch (e) {
      if (context.mounted) toast(context, 'Could not read that file');
    }
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 32),
        const Text('BACKUP & EXPORT', style: small),
        const SizedBox(height: 8),
        const Text('Export JSON to restore everything, or CSV for spreadsheets.', style: TextStyle(color: dim, fontSize: 12)),
        Wrap(spacing: 4, children: [
          TextButton(onPressed: () => exportJson(context), child: const Text('Save JSON')),
          TextButton(onPressed: () => shareJson(context), child: const Text('Share JSON')),
          TextButton(onPressed: () => import(context), child: const Text('Restore')),
          TextButton(onPressed: () => exportCsv(context), child: const Text('Save CSV')),
          TextButton(onPressed: () => exportCsv(context, share: true), child: const Text('Share CSV')),
          if (store.hasAutoBackup)
            TextButton(
              onPressed: () async {
                if (!await confirm(context)) return;
                final ok = store.restoreAuto();
                if (context.mounted) toast(context, ok ? 'Restored' : 'Automatic copy is damaged');
              },
              child: const Text('Restore last auto copy'),
            ),
        ]),
      ]);
}
