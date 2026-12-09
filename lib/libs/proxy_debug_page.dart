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

import 'package:flutter_system_proxy/flutter_system_proxy.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

/// Debug-Seite zum Prüfen, ob der System-Proxy erkannt und von der App verwendet wird.
/// Nur mit kDebugFeatures erreichbar (Einstellungen -> Debug-Aufzeichnungen).
class ProxyDebugPage extends StatefulWidget {
  const ProxyDebugPage({super.key});

  @override
  State<ProxyDebugPage> createState() => _ProxyDebugPageState();
}

class _ProxyDebugPageState extends State<ProxyDebugPage> {
  final _urlController = TextEditingController(text: "https://www.kepler-chemnitz.de/");
  bool _running = false;
  final List<String> _results = [];

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _add(String line) => setState(() => _results.add(line));

  Future<void> _runTest() async {
    final url = _urlController.text.trim();
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme) {
      setState(() => _results..clear()..add("Ungültige URL."));
      return;
    }
    setState(() {
      _running = true;
      _results.clear();
    });

    /// 1. was das Betriebssystem für diese URL als Proxy meldet (Rohdaten vom Plugin)
    try {
      final raw = await FlutterSystemProxy.getEnvironmentProxy(url);
      _add("System meldet: $raw");
    } catch (e) {
      _add("Fehler beim Abfragen des System-Proxys: $e");
    }

    /// 2. was daraus für Darts HttpClient wird ("PROXY host:port" oder "DIRECT")
    try {
      final resolved = await FlutterSystemProxy.findProxyFromEnvironment(url);
      _add("Verwendete Einstellung: $resolved");
    } catch (e) {
      _add("Fehler beim Auflösen des Proxys: $e");
    }

    /// 3. echte Anfrage über den normalen HTTP-Client der App (geht durch ProxyHttpOverrides)
    final sw = Stopwatch()..start();
    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      _add("Anfrage: HTTP ${res.statusCode}, ${res.bodyBytes.length} Bytes, ${sw.elapsedMilliseconds} ms");
    } catch (e) {
      _add("Anfrage fehlgeschlagen nach ${sw.elapsedMilliseconds} ms: $e");
    }

    if (mounted) setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Proxy testen")),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Text(
            "So lässt sich prüfen, ob die App den Proxy nutzt: In den WLAN-Einstellungen des Geräts einen "
            "manuellen Proxy eintragen und hier testen. Mit einem nicht erreichbaren Proxy (z.B. 127.0.0.1, Port 1) "
            "muss die Anfrage fehlschlagen. Mit einem echten Proxy (z.B. mitmproxy auf dem PC) muss sie dort im "
            "Log auftauchen. Ohne Proxy sollte \"DIRECT\" angezeigt werden.",
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _urlController,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(labelText: "URL"),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _running ? null : _runTest,
            child: Text(_running ? "Teste..." : "Testen"),
          ),
          const SizedBox(height: 12),
          for (final line in _results) Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SelectableText(line),
          ),
        ],
      ),
    );
  }
}
