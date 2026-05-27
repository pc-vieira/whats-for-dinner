// ignore_for_file: subtype_of_sealed_class
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/receipt_scan_service.dart';

class MockAuthService extends Mock implements AuthService {}

class MockFirestoreService extends Mock implements FirestoreService {}

class MockBarcodeLookupService extends Mock implements BarcodeLookupService {}

class MockUser extends Mock implements User {}

class MockDocumentReference extends Mock
    implements DocumentReference<Map<String, dynamic>> {}

class MockUserCredential extends Mock implements UserCredential {}

class MockMobileScannerController extends Mock
    implements MobileScannerController {}

class MockSharedPreferences extends Mock implements SharedPreferences {}

class MockCollectionReference extends Mock
    implements CollectionReference<Map<String, dynamic>> {}

class MockQuerySnapshot extends Mock
    implements QuerySnapshot<Map<String, dynamic>> {}

class MockQueryDocumentSnapshot extends Mock
    implements QueryDocumentSnapshot<Map<String, dynamic>> {}

class MockDocumentSnapshot extends Mock
    implements DocumentSnapshot<Map<String, dynamic>> {}
