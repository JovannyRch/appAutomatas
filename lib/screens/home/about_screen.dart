import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/background/app_background.dart';

/// "Acerca de" — a real pushed route now, rather than a hand-rolled
/// `IndexedStack` "tab" behind the home screen's bottom nav bar.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const AppBackground(variant: AppBackgroundVariant.flat),
          SafeArea(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Container(
                      width: MediaQuery.sizeOf(context).width * 0.8,
                      padding: const EdgeInsets.all(24.0),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20.0),
                        color: AppColors.orange.withValues(alpha: 0.9),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Creado por',
                            style: TextStyle(
                              fontFamily: 'Source Sans Pro',
                              color: Colors.white,
                              fontSize: 20.0,
                            ),
                          ),
                          const SizedBox(height: 20.0),
                          const CircleAvatar(
                            backgroundColor: Colors.orange,
                            backgroundImage: AssetImage('images/jovas.jpg'),
                            radius: 50.0,
                          ),
                          const SizedBox(height: 12.0),
                          const Text(
                            'Jovanny Rch',
                            style: TextStyle(
                              fontFamily: 'Pacifico',
                              fontSize: 40.0,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'FLUTTER DEVELOPER',
                            style: TextStyle(
                              fontFamily: 'Source Sans Pro',
                              color: Colors.blueGrey.shade100,
                              fontSize: 16.0,
                              letterSpacing: 2.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(
                            height: 20.0,
                            width: 150.0,
                            child: Divider(color: Colors.teal.shade100),
                          ),
                          const Card(
                            margin: EdgeInsets.symmetric(vertical: 10.0),
                            child: ListTile(
                              leading: Icon(Icons.phone, color: AppColors.orange),
                              title: Text(
                                '+527226227577',
                                style: TextStyle(
                                  color: AppColors.orange,
                                  fontFamily: 'Source Sans Pro',
                                  fontSize: 17.0,
                                ),
                              ),
                            ),
                          ),
                          const Card(
                            margin: EdgeInsets.symmetric(vertical: 10.0),
                            child: ListTile(
                              leading: Icon(Icons.email, color: AppColors.orange),
                              title: Text(
                                'jovannyrch@gmail.com',
                                style: TextStyle(
                                  fontSize: 13.0,
                                  color: AppColors.orange,
                                  fontFamily: 'Source Sans Pro',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
