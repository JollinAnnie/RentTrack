import 'package:flutter/material.dart';

import '../../controllers/renttrack_controller.dart';
import '../../models/boarding_house.dart';
import '../widgets/blue_cards.dart';
import '../widgets/common_widgets.dart';

class BoardingHousePicker extends StatelessWidget {
  const BoardingHousePicker({
    super.key,
    required this.houses,
    required this.value,
    required this.onChanged,
    this.includeAll = false,
  });

  final List<BoardingHouse> houses;
  final String value;
  final ValueChanged<String> onChanged;
  final bool includeAll;

  Future<void> chooseHouse(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final options = [
      if (includeAll) const (id: '', name: 'All houses'),
      for (final house in houses) (id: house.id, name: house.name),
    ];
    final selection = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 560),
      backgroundColor: const Color(0xFFF7FBFF),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * .70,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: SectionTitle('Choose a boarding house'),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                  itemCount: options.length,
                  itemBuilder: (context, index) {
                    final option = options[index];
                    final active = value == option.id;
                    return ListTile(
                      title: Text(option.name),
                      selected: active,
                      selectedTileColor: paleBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      trailing: active ? const Icon(Icons.check_rounded) : null,
                      onTap: () => Navigator.pop(sheetContext, option.id),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (context.mounted && selection != null) onChanged(selection);
  }

  @override
  Widget build(BuildContext context) {
    final name = value.isEmpty && includeAll
        ? 'All houses'
        : houses.where((house) => house.id == value).firstOrNull?.name ??
              'Choose a boarding house';
    return Material(
      type: MaterialType.transparency,
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => chooseHouse(context),
          child: InputDecorator(
            decoration: const InputDecoration(
              labelText: 'Boarding house',
              prefixIcon: Icon(Icons.apartment_outlined),
              suffixIcon: Icon(Icons.expand_more_rounded),
            ),
            child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        ),
      ),
    );
  }
}

class BoardingHousesPage extends StatelessWidget {
  const BoardingHousesPage({super.key, required this.controller});
  final RentTrackController controller;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => FormPage(
      title: 'Boarding houses',
      children: [
        for (final house in controller.boardingHouses) ...[
          Panel(
            child: Row(
              children: [
                const CircleAvatar(
                  backgroundColor: paleBlue,
                  foregroundColor: blue,
                  child: Icon(Icons.apartment_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        house.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${controller.activeTenants.where((t) => t.houseId == house.id).length} active boarders',
                        style: const TextStyle(color: muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Rename ${house.name}',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => openPage(
                    context,
                    HouseForm(controller: controller, house: house),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        FilledButton.icon(
          onPressed: () => openPage(context, HouseForm(controller: controller)),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add boarding house'),
        ),
      ],
    ),
  );
}

class HouseForm extends StatefulWidget {
  const HouseForm({super.key, required this.controller, this.house});
  final RentTrackController controller;
  final BoardingHouse? house;

  @override
  State<HouseForm> createState() => _HouseFormState();
}

class _HouseFormState extends State<HouseForm> {
  late final name = TextEditingController(text: widget.house?.name);
  bool saving = false;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> save() async {
    setState(() => saving = true);
    try {
      await widget.controller.saveBoardingHouse(
        id: widget.house?.id,
        name: name.text,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() => saving = false);
      showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) => FormPage(
    title: widget.house == null
        ? 'Add boarding house'
        : 'Rename boarding house',
    children: [
      TextField(
        controller: name,
        maxLength: 60,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'House name'),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: saving ? null : save,
        child: const Text('Save house'),
      ),
    ],
  );
}
