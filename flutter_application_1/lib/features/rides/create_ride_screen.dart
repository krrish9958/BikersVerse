import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/data/repositories/supabase_rides_repository.dart';
import 'package:flutter_application_1/shared/widgets/app_widgets.dart';

class CreateRideScreen extends StatefulWidget {
  const CreateRideScreen({super.key, this.groupId});

  final String? groupId;

  @override
  State<CreateRideScreen> createState() => _CreateRideScreenState();
}

class _CreateRideScreenState extends State<CreateRideScreen> {
  final _titleController = TextEditingController();
  final _routeController = TextEditingController();
  final _meetingController = TextEditingController();
  final _maxRidersController = TextEditingController(text: '20');

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _loading = false;
  String? _error;

  final _repo = const SupabaseRidesRepository();

  @override
  void dispose() {
    _titleController.dispose();
    _routeController.dispose();
    _meetingController.dispose();
    _maxRidersController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 6, minute: 0),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final route = _routeController.text.trim();
    final meeting = _meetingController.text.trim();
    final maxRiders = int.tryParse(_maxRidersController.text.trim()) ?? 20;

    if (title.isEmpty || _selectedDate == null || _selectedTime == null) {
      setState(() => _error = 'Title, date, and time are required.');
      return;
    }

    final dateTime = DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      await _repo.createRide(
        title: title,
        route: route,
        meetingPoint: meeting,
        dateTime: dateTime,
        maxRiders: maxRiders,
        groupId: widget.groupId,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = 'Failed to create ride: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = _selectedDate == null
        ? 'Pick date'
        : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}';
    final timeLabel = _selectedTime == null
        ? 'Pick time'
        : _selectedTime!.format(context);

    return Scaffold(
      body: Stack(
        children: [
          const BackdropPattern(),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios_new_rounded),
                        onPressed: () => Navigator.of(context).pop(),
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Create Ride',
                        style: Theme.of(
                          context,
                        ).textTheme.headlineMedium?.copyWith(fontSize: 32),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Fill in the details and invite your crew.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 22),
                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SectionHeader(title: 'Ride Details'),
                        const SizedBox(height: 14),
                        _field(
                          controller: _titleController,
                          label: 'Ride Title',
                          hint: 'e.g. Sunrise Highway Sprint',
                        ),
                        const SizedBox(height: 10),
                        _field(
                          controller: _routeController,
                          label: 'Route / Description',
                          hint: 'e.g. Ring Road → NH48 → Back',
                          maxLines: 2,
                        ),
                        const SizedBox(height: 10),
                        _field(
                          controller: _meetingController,
                          label: 'Meeting Point',
                          hint: 'e.g. Connaught Place Gate 7',
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _PickerChip(
                                icon: Icons.calendar_today_rounded,
                                label: dateLabel,
                                onTap: _pickDate,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _PickerChip(
                                icon: Icons.access_time_rounded,
                                label: timeLabel,
                                onTap: _pickTime,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _maxRidersController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Max Riders',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: _loading ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF1F1F1F),
                              foregroundColor: const Color(0xFFF2EFE8),
                              minimumSize: const Size.fromHeight(46),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              _loading ? 'Creating...' : 'Create Ride',
                            ),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Colors.red.shade700,
                                  fontSize: 13,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    String? hint,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class _PickerChip extends StatelessWidget {
  const _PickerChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F4EE).withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black.withValues(alpha: 0.12)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: const Color(0xFF1F1F1F)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
