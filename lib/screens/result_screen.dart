import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../services/firestore_service.dart';
import '../services/location_service.dart';
import '../services/distance_service.dart';
import 'package:url_launcher/url_launcher.dart';

class ResultScreen extends StatefulWidget {
  final String barcode;

  const ResultScreen({super.key, required this.barcode});

  @override
  _ResultScreenState createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final LocationService _locationService = LocationService();
  final DistanceService _distanceService = DistanceService();
  final FlutterTts flutterTts = FlutterTts();

  String? nomProduit;
  String? nomMagasin;
  double? prix;
  double? distance;
  bool isLoading = true;
  double? magasinLat;
  double? magasinLng;


  @override
  void initState() {
    super.initState();
    chargerDonnees();
  }

  Future<void> chargerDonnees() async {
    try {
      print("Barcode envoyé: ${widget.barcode}");

      // 1️⃣ Récupérer produit
      var produitDoc = await _firestoreService.getProduit(widget.barcode);
      print("Produit trouvé: ${produitDoc != null}");
      if (produitDoc == null) {
        setState(() => isLoading = false);
        return;
      }


      nomProduit = produitDoc['brand'];

      // 2️⃣ Position utilisateur
      var position = await _locationService.getUserLocation();
      double userLat = position.latitude;
      double userLng = position.longitude;

      // 3️⃣ Récupérer stocks disponibles
      var stockSnapshot = await _firestoreService.getStock(widget.barcode);
      print("Nombre de stocks trouvés: ${stockSnapshot.docs.length}");
      if (stockSnapshot.docs.isEmpty) {
        setState(() => isLoading = false);
        return;
      }

      double minDistance = double.infinity;

      for (var stockDoc in stockSnapshot.docs) {
        var stockData = stockDoc.data() as Map<String, dynamic>;

        var storeRef = stockData['storeId'];
        if (storeRef == null) continue;

        var storeDoc = await storeRef.get();
        if (!storeDoc.exists) continue;

        double storeLat = storeDoc['latitude'];
        double storeLng = storeDoc['longitude'];

        double d = _distanceService.calculateDistance(
            userLat, userLng, storeLat, storeLng);

        // 🔥 On garde uniquement le PLUS PROCHE
        if (d < minDistance) {
          minDistance = d;
          nomMagasin = storeDoc.id;
          prix = (stockData['prix'] as num?)?.toDouble() ?? 0.0;
          distance = d;
          magasinLat = storeLat;
          magasinLng = storeLng;
        }
      }

      await parlerResultat();

    } catch (e) {
      print("Erreur: $e");
    } finally {
      setState(() => isLoading = false);
    }
  }


  Future<void> parlerResultat() async {
    if (nomProduit != null &&
        nomMagasin != null &&
        prix != null &&
        distance != null &&
        magasinLat != null &&
        magasinLng != null) {

      // Messages à lire dans l'ordre
      List<String> messages = [
        "Produit: $nomProduit. Magasin: $nomMagasin. Prix: $prix dinars. Distance: ${distance!.toStringAsFixed(0)} mètres.",
        "La navigation va commencer."
      ];

      // Boucle de lecture séquentielle
      for (var msg in messages) {
        await flutterTts.speak(msg);

        // Attendre que la lecture se termine
        bool speaking = true;
        flutterTts.setCompletionHandler(() {
          speaking = false;
        });

        while (speaking) {
          await Future.delayed(const Duration(milliseconds: 100));
        }
      }

      // ✅ Après lecture complète, ouvrir Google Maps
      await ouvrirNavigation(magasinLat!, magasinLng!);
    }
  }


  Future<void> ouvrirNavigation(double lat, double lng) async {
    final Uri url = Uri.parse(
        'google.navigation:q=$lat,$lng&mode=w'); // marche pour Android
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      throw 'Impossible d’ouvrir Google Maps';
    }
  }




  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Résultat")),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text("Produit: $nomProduit"),
            Text("Magasin: $nomMagasin"),
            Text("Prix: $prix DT"),
            Text("Distance: ${distance?.toStringAsFixed(0)} mètres"),
          ],
        ),
      ),
    );
  }
}
