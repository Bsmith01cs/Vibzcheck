// Other users' profiles are private, so they are shown by ID.
String userLabel(String id, String currentUid) => id == currentUid
    ? 'you'
    : 'user ${id.length > 8 ? id.substring(0, 8) : id}';
