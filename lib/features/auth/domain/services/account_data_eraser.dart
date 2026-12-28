/// Removes everything stored about one user in the cloud, so their account
/// can be deleted (Play's account-deletion requirement).
abstract class CloudAccountDataEraser {
  /// Deletes the data of [uid] that the app can reach. Throws if any part
  /// fails; it is safe to call again, since every step skips what's gone.
  Future<void> eraseUserData(String uid);
}

/// Removes the data kept on this phone: the local database and scheduled
/// notifications.
abstract class LocalAccountDataEraser {
  Future<void> eraseAll();
}
