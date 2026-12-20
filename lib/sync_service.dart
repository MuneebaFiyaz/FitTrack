
import 'dart:convert';
import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'database_helper.dart';

class SyncService {
  static final SyncService instance = SyncService._init();

  SyncService._init();

  bool _isSyncing = false;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  void startListeningForConnectivity() {
    if (_connectivitySubscription != null) {
      return;
    }

    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen((results) {
          final hasConnection = results.any(
                (result) => result != ConnectivityResult.none,
          );

          if (hasConnection) {
            syncPendingChanges();
          }
        });
  }

  Future<void> syncPendingChanges() async {
    if (_isSyncing) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      debugPrint('Sync skipped: No authenticated user.');
      return;
    }

    _isSyncing = true;

    try {
      final pendingItems =
      await DatabaseHelper.instance.getPendingSyncItems();

      for (final item in pendingItems) {
        try {
          final collectionName = item['collectionName'] as String;
          final recordId = item['recordId'].toString();
          final operation = item['operation'] as String;

          if (!['activities', 'water', 'meals']
              .contains(collectionName)) {
            debugPrint('Unknown collection: $collectionName');
            break;
          }

          final document = FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .collection(collectionName)
              .doc(recordId);

          if (operation == 'set') {
            final payload = jsonDecode(item['payload'] as String);

            await document.set(
              Map<String, dynamic>.from(payload),
            );
          } else if (operation == 'delete') {
            await document.delete();
          } else {
            debugPrint('Unknown sync operation: $operation');
            break;
          }

          await DatabaseHelper.instance.removeSyncItem(
            item['id'] as int,
          );
        } catch (e) {
          debugPrint('Sync item failed: $e');
          break;
        }
      }
    } catch (e) {
      debugPrint('Sync failed: $e');
    } finally {
      _isSyncing = false;
    }
  }
}
