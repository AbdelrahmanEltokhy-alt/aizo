import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

/// Shortcuts used everywhere in the app.
final auth = FirebaseAuth.instance;

/// Our Firestore database is named "aizo" (not the default one).
final db = FirebaseFirestore.instanceFor(app: Firebase.app(), databaseId: 'aizo');
