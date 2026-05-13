import 'package:mocktail/mocktail.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:whats_for_dinner/services/auth_service.dart';
import 'package:whats_for_dinner/services/firestore_service.dart';
import 'package:whats_for_dinner/services/receipt_scan_service.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class MockAuthService extends Mock implements AuthServiceInterface {}

class MockFirestoreService extends Mock implements FirestoreService {}

class MockBarcodeLookupService extends Mock implements BarcodeLookupService {}

class MockUser extends Mock implements User {}

class MockUserCredential extends Mock implements UserCredential {}

class MockMobileScannerController extends Mock
    implements MobileScannerController {}
