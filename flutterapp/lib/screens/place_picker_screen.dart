import 'package:flutter/material.dart';

import '../main.dart';
import '../services/ezanvakti_api.dart';
import '../services/location_resolver.dart';
import '../services/strings.dart';

/// Manual picker: country -> province (il) -> district (ilçe).
/// Pops with a [ResolvedLocation] when the user finishes.
class PlacePickerScreen extends StatefulWidget {
  const PlacePickerScreen({super.key, required this.source});
  final PlaceSource source;
  @override
  State<PlacePickerScreen> createState() => _PlacePickerScreenState();
}

class _PlacePickerScreenState extends State<PlacePickerScreen> {
  int _level = 0; // 0 country, 1 province, 2 district
  List<Place> _items = [];
  String _query = '';
  bool _loading = true;
  String? _error;
  Place? _country;
  Place? _province;

  @override
  void initState() {
    super.initState();
    _loadCountries();
  }

  Future<void> _loadCountries() async {
    await _run(() async {
      final list = await widget.source.countries();
      list.sort((a, b) => a.name.compareTo(b.name));
      _items = list;
    });
  }

  Future<void> _run(Future<void> Function() fn) async {
    setState(() {
      _loading = true;
      _error = null;
      _query = '';
    });
    try {
      await fn();
    } catch (e) {
      _error = '$e';
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _select(Place p) async {
    if (_level == 0) {
      _country = p;
      await _run(() async {
        final list = await widget.source.cities(p.id);
        list.sort((a, b) => a.name.compareTo(b.name));
        _items = list;
        _level = 1;
      });
    } else if (_level == 1) {
      _province = p;
      await _run(() async {
        final list = await widget.source.districts(p.id);
        if (list.isEmpty) {
          _finish(ResolvedLocation(
            id: p.id,
            label: titleCase(p.name),
            city: titleCase(p.name),
            country: _country?.name ?? '',
          ));
          return;
        }
        list.sort((a, b) => a.name.compareTo(b.name));
        _items = list;
        _level = 2;
      });
    } else {
      final prov = _province!;
      _finish(ResolvedLocation(
        id: p.id,
        label: p.name == prov.name
            ? titleCase(p.name)
            : '${titleCase(p.name)}, ${titleCase(prov.name)}',
        city: titleCase(prov.name),
        country: _country?.name ?? '',
      ));
    }
  }

  void _finish(ResolvedLocation loc) {
    if (mounted) Navigator.of(context).pop(loc);
  }

  void _back() {
    if (_level == 0) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _level--;
        _query = '';
        if (_level == 0) _loadCountries();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = [t('pickCountry'), t('pickCity'), t('pickDistrict')][_level];
    final filtered = _items
        .where((p) => _query.isEmpty || normalizeName(p.name).contains(normalizeName(_query)))
        .toList();
    return PopScope(
      canPop: _level == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: teal,
          foregroundColor: Colors.white,
          leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _back),
          title: Text(title),
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: t('search'),
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final p = filtered[i];
                return ListTile(
                  title: Text(titleCase(p.name)),
                  onTap: _loading ? null : () => _select(p),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}
