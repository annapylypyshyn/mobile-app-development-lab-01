import 'package:flutter/material.dart';

import '../domain/models/smart_device.dart';

class DeviceDialog extends StatefulWidget {
  final SmartDevice? device;

  const DeviceDialog({super.key, this.device});

  @override
  State<DeviceDialog> createState() => _DeviceDialogState();
}

class _DeviceDialogState extends State<DeviceDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _roomController;

  late String _selectedIcon;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(text: widget.device?.name ?? '');

    _roomController = TextEditingController(text: widget.device?.room ?? '');

    _selectedIcon = widget.device?.iconKey ?? 'lightbulb';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roomController.dispose();
    super.dispose();
  }

  void _saveDevice() {
    if (!_formKey.currentState!.validate()) return;

    final device = widget.device == null
        ? SmartDevice(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            name: _nameController.text.trim(),
            room: _roomController.text.trim(),
            status: 'OFF',
            iconKey: _selectedIcon,
            isActive: false,
          )
        : widget.device!.copyWith(
            name: _nameController.text.trim(),
            room: _roomController.text.trim(),
            iconKey: _selectedIcon,
          );

    Navigator.of(context).pop(device);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.device == null ? 'Add Device' : 'Edit Device'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Device name',
                  prefixIcon: Icon(Icons.devices),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter device name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _roomController,
                decoration: const InputDecoration(
                  labelText: 'Room',
                  prefixIcon: Icon(Icons.meeting_room_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter room name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedIcon,
                decoration: const InputDecoration(
                  labelText: 'Device type',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: const [
                  DropdownMenuItem(value: 'lightbulb', child: Text('Light')),
                  DropdownMenuItem(
                    value: 'thermostat',
                    child: Text('Thermostat'),
                  ),
                  DropdownMenuItem(
                    value: 'security',
                    child: Text('Security sensor'),
                  ),
                  DropdownMenuItem(value: 'power', child: Text('Other device')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedIcon = value;
                    });
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saveDevice,
          child: Text(widget.device == null ? 'Add' : 'Save'),
        ),
      ],
    );
  }
}
