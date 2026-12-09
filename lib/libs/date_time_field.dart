// kepler_app: app for pupils, teachers and parents of pupils of the JKG
// Copyright (c) 2026 Antonio Albert

// This file is part of kepler_app.

// kepler_app is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.

// kepler_app is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.

// You should have received a copy of the GNU General Public License
// along with kepler_app.  If not, see <http://www.gnu.org/licenses/>.

// Diese Datei ist Teil von kepler_app.

// kepler_app ist Freie Software: Sie können es unter den Bedingungen
// der GNU General Public License, wie von der Free Software Foundation,
// Version 3 der Lizenz oder (nach Ihrer Wahl) jeder neueren
// veröffentlichten Version, weiter verteilen und/oder modifizieren.

// kepler_app wird in der Hoffnung, dass es nützlich sein wird, aber
// OHNE JEDE GEWÄHRLEISTUNG, bereitgestellt; sogar ohne die implizite
// Gewährleistung der MARKTFÄHIGKEIT oder EIGNUNG FÜR EINEN BESTIMMTEN ZWECK.
// Siehe die GNU General Public License für weitere Details.

// Sie sollten eine Kopie der GNU General Public License zusammen mit
// kepler_app erhalten haben. Wenn nicht, siehe <https://www.gnu.org/licenses/>.

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Schreibgeschütztes Textfeld, das beim Antippen einen Datums-/Zeit-Auswahldialog öffnet und den
/// gewählten Wert mit [format] anzeigt.
/// Ersetzt `DateTimeField` aus datetime_picker_formfield_new, das noch package:flutter/material.dart nutzt.
class DateTimeField extends StatefulWidget {
  final DateTime? initialValue;
  final DateFormat format;
  /// öffnet den Auswahldialog; gibt `null` zurück, wenn abgebrochen wurde (Wert bleibt dann unverändert)
  final Future<DateTime?> Function(BuildContext context, DateTime? currentValue) onShowPicker;
  final ValueChanged<DateTime?>? onChanged;
  final InputDecoration? decoration;

  const DateTimeField({
    super.key,
    required this.format,
    required this.onShowPicker,
    this.initialValue,
    this.onChanged,
    this.decoration,
  });

  @override
  State<DateTimeField> createState() => _DateTimeFieldState();
}

class _DateTimeFieldState extends State<DateTimeField> {
  late final TextEditingController _controller;
  DateTime? _value;
  bool _showingPicker = false;

  String _format(DateTime? date) => date == null ? "" : widget.format.format(date);

  @override
  void initState() {
    super.initState();
    _value = widget.initialValue;
    _controller = TextEditingController(text: _format(_value));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    if (_showingPicker) return;
    _showingPicker = true;
    final picked = await widget.onShowPicker(context, _value);
    _showingPicker = false;
    if (picked == null || !mounted) return;
    _value = picked;
    _controller.text = _format(picked);
    widget.onChanged?.call(picked);
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      readOnly: true,
      decoration: widget.decoration ?? const InputDecoration(),
      onTap: _pick,
    );
  }
}
