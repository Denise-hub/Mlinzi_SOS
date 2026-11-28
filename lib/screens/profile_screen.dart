import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../state/mock_session.dart';
import '../theme/app_theme.dart';
import '../widgets/components.dart';
import '../widgets/glass_panel.dart';
import '../widgets/profile_avatar.dart';
import 'location_map_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  String? _error;

  @override
  void initState() {
    super.initState();
    final session = context.read<MockSession>();
    _name = TextEditingController(text: session.fullName);
    _email = TextEditingController(text: session.email);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 80,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      await context.read<MockSession>().setAvatar(bytes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.read<MockSession>().t.photoFailed)),
      );
    }
  }

  void _save() {
    final session = context.read<MockSession>();
    final error = session.updateProfile(
      name: _name.text,
      email: _email.text,
      place: session.placeName,
    );
    setState(() => _error = error);
    if (error != null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(session.t.profileSaved)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final session = context.watch<MockSession>();
    final t = session.t;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(AppSpace.page, 4, AppSpace.page, 28),
      children: [
        Center(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ProfileAvatar(
                name: session.fullName,
                bytes: session.avatarBytes,
                size: 108,
                onTap: _choosePhoto,
              ),
              Positioned(
                right: -2,
                bottom: 2,
                child: Material(
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: Ink(
                    decoration: const BoxDecoration(gradient: AppDecor.urgentGradient),
                    child: InkWell(
                      onTap: _choosePhoto,
                      child: const SizedBox.square(
                        dimension: 36,
                        child: Icon(Icons.photo_camera_rounded, color: Colors.white, size: 18),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          session.fullName,
          textAlign: TextAlign.center,
          style: TextStyle(color: p.onBg, fontSize: 22, fontWeight: FontWeight.w700),
        ),
        Text(
          session.email,
          textAlign: TextAlign.center,
          style: TextStyle(color: p.onBgMuted, fontSize: 13.5),
        ),
        if (session.avatarBytes != null)
          Center(
            child: TextButton(
              onPressed: () => session.setAvatar(null),
              child: Text(t.removePhoto),
            ),
          ),
        const SizedBox(height: 22),
        SectionHeader(label: t.yourDetails),
        const SizedBox(height: 10),
        GlassPanel(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppField(
                controller: _name,
                hint: t.name,
                prefixIcon: Icons.person_outline_rounded,
                errorText: _error,
              ),
              const SizedBox(height: 12),
              AppField(
                controller: _email,
                hint: t.email,
                prefixIcon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        SectionHeader(label: t.placeLabel),
        const SizedBox(height: 10),
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const IconBadge(icon: Icons.place_rounded, size: 42),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          session.savedHeadline(t),
                          style: TextStyle(
                            color: p.ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          session.savedKindLabel(t),
                          style: TextStyle(color: p.inkMuted, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              LocationIndicator(status: session.location, label: session.liveGpsLabel(t)),
              const SizedBox(height: 6),
              Text(
                !session.gpsChecked
                    ? t.mapArea
                    : session.location == LocationStatus.denied
                        ? t.gpsDeniedBody
                        : session.deviceLat == null
                            ? t.gpsUnavailableBody
                            : t.gpsFixBody,
                style: TextStyle(color: p.inkMuted, fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                onLight: true,
                icon: Icons.map_outlined,
                label: t.chooseOnMap,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const LocationMapScreen()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        PrimaryButton(label: t.saveProfile, icon: Icons.check_rounded, onPressed: _save),
        const SizedBox(height: 12),
        SecondaryButton(
          label: t.signOut,
          icon: Icons.logout_rounded,
          onPressed: () => session.signOut(),
        ),
      ],
    );
  }
}
