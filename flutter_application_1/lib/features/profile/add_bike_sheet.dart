import 'package:flutter/material.dart';
import 'package:flutter_application_1/data/repositories/supabase_garage_repository.dart';
import 'package:flutter_application_1/shared/widgets/app_widgets.dart';
import 'package:flutter/services.dart';

/// Show the "Add Bike" bottom sheet.
Future<void> showAddBikeSheet(
  BuildContext context, {
  required VoidCallback onAdded,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _AddBikeSheet(onAdded: onAdded),
  );
}

class _AddBikeSheet extends StatefulWidget {
  const _AddBikeSheet({required this.onAdded});
  final VoidCallback onAdded;

  @override
  State<_AddBikeSheet> createState() => _AddBikeSheetState();
}

class _AddBikeSheetState extends State<_AddBikeSheet> {
  final _nameController = TextEditingController();
  final _yearController = TextEditingController();
  final _ccController = TextEditingController();
  final _modsController = TextEditingController();
  bool _loading = false;
  String? _error;

  final _repo = const SupabaseGarageRepository();

  @override
  void dispose() {
    _nameController.dispose();
    _yearController.dispose();
    _ccController.dispose();
    _modsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Bike name is required.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _repo.addBike(
        name: name,
        year: int.tryParse(_yearController.text.trim()),
        cc: int.tryParse(_ccController.text.trim()),
        mods: _modsController.text.trim(),
      );
      if (mounted) {
        Navigator.of(context).pop();
        widget.onAdded();
      }
    } catch (e) {
      setState(() => _error = 'Failed to add bike: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottom + 16),
      child: GlassCard(
        borderRadius: 24,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(title: 'Add to Garage'),
            const SizedBox(height: 14),
            TextField(
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Bike Name *',
                hintText: 'e.g. Royal Enfield Interceptor 650',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _yearController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Year',
                      hintText: '2022',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _ccController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'CC',
                      hintText: '650',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _modsController,
              decoration: const InputDecoration(
                labelText: 'Mods / Notes',
                hintText: 'e.g. Exhaust, handguards...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _loading ? null : _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF1F1F1F),
                  foregroundColor: const Color(0xFFF2EFE8),
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(_loading ? 'Saving...' : 'Add Bike'),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.red.shade700,
                  fontSize: 13,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
