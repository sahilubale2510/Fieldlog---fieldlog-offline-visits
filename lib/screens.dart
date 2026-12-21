import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'visits.dart';

const ink = Color(0xff152f2b);
const teal = Color(0xff006c58);
const muted = Color(0xff586d68);
const paper = Color(0xfffafbf8);
const border = Color(0xffdce5df);
const title = TextStyle(
  fontSize: 32,
  fontWeight: FontWeight.w700,
  letterSpacing: -1,
  color: ink,
);
const label = TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: ink);

final fieldTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: teal,
    primary: teal,
    surface: paper,
    onSurface: ink,
  ),
  scaffoldBackgroundColor: paper,
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    hintStyle: const TextStyle(color: Color(0xff74837f), fontSize: 16),
    contentPadding: const EdgeInsets.all(16),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xffbccdc6)),
    ),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  ),
);

class TodayScreen extends StatelessWidget {
  const TodayScreen({
    super.key,
    required this.log,
    required this.online,
    this.onToggle,
  });
  final VisitLog log;
  final bool online;
  final ValueChanged<bool>? onToggle;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final date = MaterialLocalizations.of(context).formatFullDate(now);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: teal,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.storefront_rounded,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'FieldLog',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                  if (onToggle == null)
                    Icon(
                      online ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                      size: 18,
                      color: muted,
                    ),
                  const SizedBox(width: 6),
                  Text(
                    online ? 'Online' : 'Offline',
                    style: label.copyWith(
                      fontSize: 14,
                      color: online ? teal : muted,
                    ),
                  ),
                  if (onToggle != null) ...[
                    const SizedBox(width: 6),
                    Tooltip(
                      message: 'Simulate a lost connection',
                      child: Switch(value: online, onChanged: onToggle),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 28),
              const Text('Today’s visits', style: title),
              const SizedBox(height: 4),
              Text(date, style: const TextStyle(fontSize: 15, color: muted)),
              const SizedBox(height: 18),
              Expanded(
                child: ListenableBuilder(
                  listenable: log,
                  builder: (_, _) {
                    final visits = log.forDay(now);
                    if (visits.isEmpty) return const _EmptyDay();
                    return ListView.separated(
                      itemCount: visits.length,
                      itemBuilder: (_, i) => _VisitRow(visits[i]),
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute<void>(builder: (_) => LogForm(log))),
                icon: const Icon(Icons.add_rounded, size: 24),
                label: const Text('Log a visit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SingleChildScrollView(
        child: Column(
          children: [
            Image(
              image: AssetImage('assets/shop.png'),
              width: 206,
              height: 144,
            ),
            SizedBox(height: 18),
            Text(
              'No visits yet',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                letterSpacing: -0.4,
              ),
            ),
            SizedBox(height: 7),
            Text(
              'Log your first visit, even without a signal.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 15),
            ),
            SizedBox(height: 36),
          ],
        ),
      ),
    );
  }
}

class _VisitRow extends StatelessWidget {
  const _VisitRow(this.visit);
  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final synced = visit.synced;
    final statusColor = synced ? teal : const Color(0xff86500a);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (visit.photo case final photo?) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    photo,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    semanticLabel: 'Shop front',
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.broken_image_outlined, color: muted),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            visit.shop,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          TimeOfDay.fromDateTime(visit.time).format(context),
                          style: const TextStyle(
                            color: muted,
                            fontSize: 13,
                            height: 1.8,
                          ),
                        ),
                      ],
                    ),
                    if (visit.note.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        visit.note,
                        style: const TextStyle(color: muted, fontSize: 15),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(visit.outcome, style: label.copyWith(fontSize: 14)),
              ),
              const SizedBox(width: 6),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: synced
                      ? const Color(0xffe2f5ec)
                      : const Color(0xfffff0d3),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        synced
                            ? Icons.cloud_done_outlined
                            : Icons.schedule_rounded,
                        color: statusColor,
                        size: 16,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        synced ? 'Synced' : 'Pending',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShopPhoto extends StatelessWidget {
  const _ShopPhoto(this.bytes);
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.memory(
        bytes,
        width: double.infinity,
        height: 160,
        fit: BoxFit.contain,
        semanticLabel: 'Shop front',
        errorBuilder: (_, _, _) => const Text('Photo unavailable'),
      ),
    );
  }
}

class LogForm extends StatefulWidget {
  const LogForm(this.log, {super.key});
  final VisitLog log;
  @override
  State<LogForm> createState() => _LogFormState();
}

class _LogFormState extends State<LogForm> {
  final form = GlobalKey<FormState>();
  final shop = TextEditingController();
  final note = TextEditingController();
  String? outcome;
  bool saving = false;
  Uint8List? photo;
  bool picking = false;

  Future<void> pickPhoto(ImageSource source) async {
    setState(() => picking = true);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 75,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (mounted) setState(() => photo = bytes);
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not add the photo. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  @override
  void dispose() {
    shop.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      await widget.log.save(
        Visit(
          shop.text.trim(),
          outcome!,
          note.text.trim(),
          DateTime.now(),
          photo: photo,
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } on Exception {
      if (!mounted) return;
      setState(() => saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save on this device. Please try again.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 20),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: BackButton(onPressed: () => Navigator.of(context).pop()),
              ),
              const SizedBox(height: 14),
              const Text('Log a visit', style: title),
              const SizedBox(height: 28),
              const Text('Shop name', style: label),
              const SizedBox(height: 8),
              TextFormField(
                controller: shop,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(hintText: 'Enter shop name'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter a shop name' : null,
              ),
              const SizedBox(height: 22),
              const Text('Outcome', style: label),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  hintText: 'Select an outcome',
                ),
                items: [
                  for (final option in [
                    'Order placed',
                    'Follow-up needed',
                    'Not interested',
                    'Shop closed',
                  ])
                    DropdownMenuItem(value: option, child: Text(option)),
                ],
                onChanged: (value) => outcome = value,
                validator: (v) => v == null ? 'Select an outcome' : null,
              ),
              const SizedBox(height: 22),
              const Text('Note (optional)', style: label),
              const SizedBox(height: 8),
              TextFormField(
                controller: note,
                minLines: 4,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(hintText: 'Add a note'),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Expanded(
                    child: Text('Shop photo (optional)', style: label),
                  ),
                  if (photo == null) ...[
                    IconButton(
                      tooltip: 'Take photo',
                      icon: const Icon(
                        Icons.photo_camera_outlined,
                        color: teal,
                      ),
                      onPressed: saving || picking
                          ? null
                          : () => pickPhoto(ImageSource.camera),
                    ),
                    IconButton(
                      tooltip: 'Choose photo',
                      icon: const Icon(
                        Icons.photo_library_outlined,
                        color: teal,
                      ),
                      onPressed: saving || picking
                          ? null
                          : () => pickPhoto(ImageSource.gallery),
                    ),
                  ] else
                    IconButton(
                      tooltip: 'Remove photo',
                      icon: const Icon(Icons.close),
                      onPressed: saving
                          ? null
                          : () => setState(() => photo = null),
                    ),
                ],
              ),
              if (photo != null) _ShopPhoto(photo!),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: saving || picking ? null : save,
                child: Text(saving ? 'Saving…' : 'Save visit'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
