// kepler_app: app for pupils, teachers and parents of pupils of the JKG
// Copyright (c) 2023-2026 Antonio Albert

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

// The contents of this file are derived from contents of the flutter_colorpicker
// package, which is licensed under the MIT License.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';

/// Wie der Kommentar unter der Lizenzinfo sagt, ist dieses Widget eine modifizierte Version
/// vom HueRingPicker aus flutter_colorpicker.
/// Alle Änderungen sind durch separate Kommentare hervorgehoben.
class CustomHueRingPicker extends StatefulWidget {
  const CustomHueRingPicker({
    super.key,
    required this.pickerColor,
    required this.onColorChanged,
    this.portraitOnly = false,
    this.colorPickerHeight = 250.0,
    this.hueRingStrokeWidth = 20.0,
    this.enableAlpha = false,
    this.displayThumbColor = true,
    this.pickerAreaBorderRadius = const BorderRadius.all(Radius.zero),
  });

  final Color pickerColor;
  final ValueChanged<Color> onColorChanged;
  final bool portraitOnly;
  final double colorPickerHeight;
  final double hueRingStrokeWidth;
  final bool enableAlpha;
  final bool displayThumbColor;
  final BorderRadius pickerAreaBorderRadius;

  @override
  State<CustomHueRingPicker> createState() => _CustomHueRingPickerState();
}

class _CustomHueRingPickerState extends State<CustomHueRingPicker> {
  HSVColor currentHsvColor = const HSVColor.fromAHSV(0.0, 0.0, 0.0, 0.0);

  @override
  void initState() {
    currentHsvColor = HSVColor.fromColor(widget.pickerColor);
    super.initState();
  }

  @override
  void didUpdateWidget(CustomHueRingPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    currentHsvColor = HSVColor.fromColor(widget.pickerColor);
  }

  void onColorChanging(HSVColor color) {
    setState(() => currentHsvColor = color);
    widget.onColorChanged(currentHsvColor.toColor());
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).orientation == Orientation.portrait || widget.portraitOnly) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ClipRRect(
            borderRadius: widget.pickerAreaBorderRadius,
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Stack(alignment: AlignmentDirectional.center, children: <Widget>[
                SizedBox(
                  width: widget.colorPickerHeight,
                  height: widget.colorPickerHeight,
                  child: ColorPickerHueRing(
                    currentHsvColor,
                    onColorChanging,
                    displayThumbColor: widget.displayThumbColor,
                    strokeWidth: widget.hueRingStrokeWidth,
                  ),
                ),
                SizedBox(
                  /// Faktoren von 0.625 zu 0.5 geändert (-> kleiner)
                  width: widget.colorPickerHeight * .5,
                  height: widget.colorPickerHeight * .5,
                  child: ColorPickerArea(currentHsvColor, onColorChanging, PaletteType.hsv),
                )
              ]),
            ),
          ),
          if (widget.enableAlpha)
            SizedBox(
              height: 40.0,
              width: widget.colorPickerHeight,
              child: ColorPickerSlider(
                TrackType.alpha,
                currentHsvColor,
                onColorChanging,
                displayThumbColor: widget.displayThumbColor,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(15.0, 5.0, 10.0, 5.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                /// SizedBox entfernt und Expanded zu Flexible geändert
                /// - wahrscheinlich damit das besser zentriert wird und überhaupt besser aussieht
                ColorIndicator(currentHsvColor),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 5, 0, 0),
                    /// ColorPickerInput durch eigene Anzeige ersetzt, da es noch Widgets aus
                    /// package:flutter/material.dart nutzt (direkte Eingabe war sowieso deaktiviert)
                    child: _HexColorDisplay(
                      color: currentHsvColor.toColor(),
                      enableAlpha: widget.enableAlpha,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    } else {
      return Row(
        children: <Widget>[
          Expanded(
            child: SizedBox(
              width: 300.0,
              height: widget.colorPickerHeight,
              child: ClipRRect(
                borderRadius: widget.pickerAreaBorderRadius,
                child: ColorPickerArea(currentHsvColor, onColorChanging, PaletteType.hsv),
              ),
            ),
          ),
          ClipRRect(
            borderRadius: widget.pickerAreaBorderRadius,
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Stack(
                alignment: AlignmentDirectional.topCenter,
                children: <Widget>[
                  SizedBox(
                    width: widget.colorPickerHeight - widget.hueRingStrokeWidth * 2,
                    height: widget.colorPickerHeight - widget.hueRingStrokeWidth * 2,
                    child: ColorPickerHueRing(currentHsvColor, onColorChanging, strokeWidth: widget.hueRingStrokeWidth),
                  ),
                  Column(
                    children: [
                      SizedBox(height: widget.colorPickerHeight / 8.5),
                      ColorIndicator(currentHsvColor),
                      const SizedBox(height: 10),
                      /// von deaktiviertem ColorPickerInput zu Text geändert, sieht so besser aus
                      /// - aber nur für Landscape Mode - warum hab ich das gemacht???
                      Text("#${currentHsvColor.toColor().toString().substring(9, 9 + 6)}"),
                      if (widget.enableAlpha) const SizedBox(height: 5),
                      if (widget.enableAlpha)
                        SizedBox(
                          height: 40.0,
                          width: (widget.colorPickerHeight - widget.hueRingStrokeWidth * 2) / 2,
                          child: ColorPickerSlider(
                            TrackType.alpha,
                            currentHsvColor,
                            onColorChanging,
                            displayThumbColor: true,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
  }
}

/// zeigt den Hex-Code einer Farbe in einem deaktivierten Textfeld an (wie ColorPickerInput mit `disable: true`)
class _HexColorDisplay extends StatefulWidget {
  final Color color;
  final bool enableAlpha;

  const _HexColorDisplay({required this.color, required this.enableAlpha});

  @override
  State<_HexColorDisplay> createState() => _HexColorDisplayState();
}

class _HexColorDisplayState extends State<_HexColorDisplay> {
  final _controller = TextEditingController();

  String _hex() {
    final argb = widget.color.toARGB32();
    String part(int shift) => ((argb >> shift) & 0xFF).toRadixString(16).toUpperCase().padLeft(2, "0");
    return "#${part(16)}${part(8)}${part(0)}${widget.enableAlpha ? part(24) : ""}";
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _controller.text = _hex();
    return Padding(
      padding: const EdgeInsets.only(top: 5.0),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        const SizedBox(width: 10),
        SizedBox(
          width: (Theme.of(context).textTheme.bodyMedium?.fontSize ?? 14) * 10,
          child: TextField(
            enabled: false,
            controller: _controller,
            decoration: const InputDecoration(
              isDense: true,
              label: Text("Hex"),
              contentPadding: EdgeInsets.symmetric(vertical: 5),
            ),
          ),
        ),
      ]),
    );
  }
}
