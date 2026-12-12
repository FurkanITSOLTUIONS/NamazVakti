import 'package:flutter/material.dart';

import 'package:namaz_vakti/data/ezanvakti_api.dart';
import 'package:namaz_vakti/data/location_resolver.dart';
import 'package:namaz_vakti/core/strings.dart';
import 'package:namaz_vakti/core/ui.dart';

class PlacePickerScreen extends StatefulWidget {
  const PlacePickerScreen({super.key, required this.source});
  final PlaceSource source;
  @override
  State<PlacePickerScreen> createState() => _PlacePickerScreenState();
}

class _PlacePickerScreenState extends State<PlacePickerScreen> {
  int _level = 0;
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
          _finish(
            ResolvedLocation(
              id: p.id,
              label: titleCase(p.name),
              city: titleCase(p.name),
              country: _country?.name ?? '',
            ),
          );
          return;
        }
        list.sort((a, b) => a.name.compareTo(b.name));
        _items = list;
        _level = 2;
      });
    } else {
      final prov = _province!;
      _finish(
        ResolvedLocation(
          id: p.id,
          label: p.name == prov.name
              ? titleCase(p.name)
              : '${titleCase(p.name)}, ${titleCase(prov.name)}',
          city: titleCase(prov.name),
          country: _country?.name ?? '',
        ),
      );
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
        .where(
          (p) =>
              _query.isEmpty ||
              normalizeName(p.name).contains(normalizeName(_query)),
        )
        .toList();
    return PopScope(
      canPop: _level == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: GradientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            centerTitle: true,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: _back,
            ),
            title: Text(title),
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  style: const TextStyle(color: textPrimary),
                  decoration: InputDecoration(
                    isDense: true,
                    prefixIcon: const Icon(Icons.search, color: teal),
                    hintText: t('search'),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              if (_loading)
                const LinearProgressIndicator(
                  color: gold,
                  backgroundColor: Colors.transparent,
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Color(0xFFFFCDD2)),
                  ),
                ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final p = filtered[i];
                    return ListTile(
                      title: Text(
                        titleCase(p.name),
                        style: const TextStyle(color: Colors.white),
                      ),
                      trailing: const Icon(Icons.chevron_right, color: gold),
                      onTap: _loading ? null : () => _select(p),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
