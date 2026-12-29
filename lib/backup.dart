import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'sms.dart';
import 'store.dart';
import 'widgets.dart';

/// No real backup comes close to this. It stops the app from trying to read a
/// film that was picked by mistake.
const _maxBytes = 20 * 1024 * 1024;

void _say(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

/// Saves all the data to a file, in a place the user picks.
Future<void> saveBackup(BuildContext context, Store store) async {
  final day = DateFormat('yyyy-MM-dd').format(DateTime.now());
  final path = await FilePicker.saveFile(
    fileName: 'expense-tracker-$day.json',
    bytes: utf8.encode(store.toJson()),
  );
  if (path == null || !context.mounted) return; // Null means they cancelled.
  _say(context, 'Backup saved. Anyone who opens the file can read it.');
}

/// Replaces all the data with a backup the user picks, with a chance to undo.
Future<void> restoreBackup(BuildContext context, Store store) async {
  final sure = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Restore a backup?'),
      content: const Text(
        'This replaces everything in the app with what is in the backup.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Choose file'),
        ),
      ],
    ),
  );
  if (sure != true) return;

  final picked = await FilePicker.pickFiles();
  if (picked == null || !context.mounted) return;
  final before = store.toJson();
  final restored = store.restore(await _textOf(picked.files.single));
  if (!context.mounted) return;
  if (!restored) {
    return _say(context, "That file isn't an Expense Tracker backup.");
  }
  showUndo(
    context,
    'Backup restored, with ${store.transactions.length} transactions',
    () => store.restore(before),
  );
  // Finds bank messages that arrived after the backup was made.
  await scanMessages(store);
}

/// What's in the file, or nothing if it can't be read as text.
Future<String> _textOf(PlatformFile file) async {
  if (file.size > _maxBytes) return '';
  try {
    return await File(file.path!).readAsString();
  } on FileSystemException {
    return '';
  }
}
