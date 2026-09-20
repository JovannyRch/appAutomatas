import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/background/app_background.dart';
import '../automaton_builder/automaton_builder_screen.dart';
import '../regex/regex_input_screen.dart';
import 'about_screen.dart';

/// The landing screen: two feature entry points plus a link to
/// [AboutScreen]. The "about" page used to live behind a hand-rolled
/// `IndexedStack` + `BottomNavigationBar` "tab" with no real route, which
/// meant the system back button exited the app instead of returning home.
/// It's a proper pushed route now.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const AppBackground(variant: AppBackgroundVariant.hero),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Autómatas',
                        style: TextStyle(
                          fontSize: 44.0,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.info_outline, color: Colors.white),
                        tooltip: 'Acerca de',
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const AboutScreen()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8.0),
                  const Text(
                    'Genera tus autómatas desde una expresión regular o convierte entre autómatas.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16.0,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  const Spacer(),
                  _FeatureCard(
                    icon: Icons.border_color,
                    label: 'Expresiones regulares',
                    heroTag: 'er',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const RegexInputScreen()),
                    ),
                  ),
                  const SizedBox(height: 16.0),
                  _FeatureCard(
                    icon: Icons.autorenew,
                    label: 'Conversiones',
                    heroTag: 'automatas',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AutomatonBuilderScreen()),
                    ),
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.label,
    required this.heroTag,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String heroTag;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 110,
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        decoration: BoxDecoration(
          color: const Color.fromRGBO(62, 67, 107, 0.7),
          borderRadius: BorderRadius.circular(20.0),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30.0,
              backgroundColor: AppColors.orange,
              child: Icon(icon, size: 30.0, color: Colors.white),
            ),
            const SizedBox(width: 16.0),
            Expanded(
              child: Hero(
                tag: heroTag,
                child: Material(
                  type: MaterialType.transparency,
                  child: Text(
                    label,
                    style: const TextStyle(color: Colors.white, fontSize: 18.0),
                  ),
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white70),
          ],
        ),
      ),
    );
  }
}
